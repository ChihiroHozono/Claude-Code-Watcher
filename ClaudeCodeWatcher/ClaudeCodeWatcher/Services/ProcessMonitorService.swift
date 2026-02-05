import Foundation
import Combine

/// プロセス監視サービス
/// Claude Codeプロセスを定期的に監視し、セッション情報を管理
@MainActor
final class ProcessMonitorService: ObservableObject {

    // MARK: - Published Properties

    /// 検出されたセッション一覧
    @Published private(set) var sessions: [Session] = []

    /// 監視中かどうか
    @Published private(set) var isMonitoring = false

    /// 最終更新時刻
    @Published private(set) var lastUpdated: Date?

    // MARK: - Private Properties

    /// タイマーのキャンセル用
    private var timerCancellable: AnyCancellable?

    /// 監視間隔（秒）
    private var monitoringInterval: TimeInterval = TimeInterval(Constants.DefaultValues.refreshInterval)

    /// ストレージサービス
    private let storageService = StorageService()

    // MARK: - Initialization

    init() {}

    // MARK: - Public Methods

    /// 監視を開始
    /// - Parameter interval: 監視間隔（秒）
    func startMonitoring(interval: TimeInterval? = nil) {
        if let interval = interval {
            monitoringInterval = interval
        }

        guard !isMonitoring else { return }

        isMonitoring = true

        // 初回スキャン
        Task {
            await scanProcesses()
        }

        // 定期スキャン開始
        timerCancellable = Timer.publish(
            every: monitoringInterval,
            on: .main,
            in: .common
        )
        .autoconnect()
        .sink { [weak self] _ in
            Task { [weak self] in
                await self?.scanProcesses()
            }
        }
    }

    /// 監視を停止
    func stopMonitoring() {
        timerCancellable?.cancel()
        timerCancellable = nil
        isMonitoring = false
    }

    /// 手動でリフレッシュ
    func refresh() async {
        await scanProcesses()
    }

    /// 監視間隔を更新
    /// - Parameter interval: 新しい監視間隔（秒）
    func updateInterval(_ interval: TimeInterval) {
        monitoringInterval = interval

        // 監視中の場合は再起動
        if isMonitoring {
            stopMonitoring()
            startMonitoring()
        }
    }

    // MARK: - Private Methods

    /// プロセスをスキャンしてセッション一覧を更新
    private func scanProcesses() async {
        do {
            // Claude Codeプロセスを取得
            let processInfoList = try await ProcessCommand.getClaudeProcesses()

            // 埋め込みターミナルで起動したプロセスを除外
            var filteredProcessList: [ProcessInfo] = []
            for processInfo in processInfoList {
                let isEmbedded = await ProcessCommand.isChildOfCurrentApp(pid: processInfo.pid)
                if !isEmbedded {
                    filteredProcessList.append(processInfo)
                } else {
                    print("[ProcessMonitorService] 埋め込みターミナルのプロセスを除外: PID \(processInfo.pid)")
                }
            }

            // 既存セッションとマージ
            var updatedSessions: [Session] = []
            var existingPids = Set(sessions.map { $0.processInfo.pid })

            for processInfo in filteredProcessList {
                if let existingSession = sessions.first(where: { $0.processInfo.pid == processInfo.pid }) {
                    // 既存セッションを更新
                    existingSession.processInfo = processInfo
                    existingSession.state = StateDetectorService.detectState(
                        cpuUsage: processInfo.cpuUsage,
                        ioWaiting: false // TODO: I/O状態の検出を実装
                    )
                    updatedSessions.append(existingSession)
                    existingPids.remove(processInfo.pid)
                } else {
                    // 新規セッションを作成
                    let workingDir = try? await ProcessCommand.getWorkingDirectory(pid: processInfo.pid)

                    // 実際の起動時刻を取得（同一ディレクトリの複数セッションを区別するために重要）
                    let launchTime = (try? await ProcessCommand.getLaunchTime(pid: processInfo.pid)) ?? processInfo.launchTime
                    let updatedProcessInfo = ProcessInfo(
                        pid: processInfo.pid,
                        processName: processInfo.processName,
                        parentPid: processInfo.parentPid,
                        launchTime: launchTime,
                        cpuUsage: processInfo.cpuUsage,
                        memoryUsage: processInfo.memoryUsage
                    )

                    let session = Session(
                        processInfo: updatedProcessInfo,
                        workingDirectory: workingDir ?? "Unknown",
                        state: StateDetectorService.detectState(
                            cpuUsage: processInfo.cpuUsage,
                            ioWaiting: false
                        )
                    )

                    // 保存済みのピン留め・メモを復元
                    let pinnedPaths = storageService.loadPinnedSessions()
                    if pinnedPaths.contains(session.workingDirectory) {
                        session.isPinned = true
                    }

                    if let memo = storageService.loadMemo(path: session.workingDirectory) {
                        session.memo = memo.memoText
                    }

                    // ウィンドウIDを取得（同一ディレクトリの複数セッションを区別するため）
                    TerminalIntegrationService.shared.updateWindowId(for: session)

                    updatedSessions.append(session)

                    // 新規セッション検出通知
                    NotificationCenter.default.post(
                        name: .newSessionDetected,
                        object: session
                    )
                }
            }

            // 終了したセッションを処理
            for pid in existingPids {
                if let session = sessions.first(where: { $0.processInfo.pid == pid }) {
                    session.state = .terminated

                    // 終了通知
                    NotificationCenter.default.post(
                        name: .sessionTerminated,
                        object: session
                    )
                }
            }

            // 終了していないセッションのみ保持
            sessions = updatedSessions.filter { $0.state != .terminated }
            lastUpdated = Date()

        } catch {
            print("プロセススキャンエラー: \(error.localizedDescription)")
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    /// 新規セッション検出
    static let newSessionDetected = Notification.Name("newSessionDetected")

    /// セッション終了
    static let sessionTerminated = Notification.Name("sessionTerminated")

    /// セッション状態変更
    static let sessionStateChanged = Notification.Name("sessionStateChanged")
}
