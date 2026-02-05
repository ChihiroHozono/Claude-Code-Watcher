import Foundation
import SwiftUI
import Combine
import AppKit

/// フィルターの種類
enum FilterType: String, CaseIterable, Identifiable {
    case all
    case active
    case waiting
    case idle

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all:
            return "All"
        case .active:
            return "Active"
        case .waiting:
            return "Waiting"
        case .idle:
            return "Idle"
        }
    }
}

/// セッションリストを管理するViewModel
/// プロセス監視、フィルタリング、ソート、ピン留めを統合管理
@MainActor
class SessionListViewModel: ObservableObject {

    // MARK: - Published Properties

    /// 全セッションリスト
    @Published private(set) var allSessions: [Session] = []

    /// フィルター適用後のセッションリスト
    @Published private(set) var filteredSessions: [Session] = []

    /// 現在のフィルター
    @Published var filter: FilterType = .all {
        didSet {
            applyFilter()
        }
    }

    /// 最終更新時刻
    @Published private(set) var lastUpdated: Date = Date()

    /// 監視中かどうか
    @Published private(set) var isMonitoring: Bool = false

    /// システム全体のCPU使用率（%）
    @Published private(set) var systemCpuUsage: Double = 0.0

    /// システム全体のメモリ使用率（%）
    @Published private(set) var systemMemoryUsage: Double = 0.0

    // MARK: - Private Properties

    /// キャンセル可能な購読
    private var cancellables = Set<AnyCancellable>()

    /// 監視タイマー
    private var monitoringTimer: Timer?

    /// ユーザー設定
    private let settings = UserSettings()

    /// ストレージサービス
    private let storageService = StorageService()

    /// Claude Codeセッションデータサービス
    private let claudeSessionDataService = ClaudeSessionDataService.shared

    /// DistributedNotificationCenterのオブザーバートークン
    private var notificationObserver: NSObjectProtocol?

    /// セッション完了通知の名前
    private static let sessionCompletedNotificationName = NSNotification.Name("com.claudecodewatcher.sessionCompleted")

    /// 通知用一時ファイルのディレクトリ（hooksスクリプトがworkingDirectoryを書き込む）
    private static let notificationDirectory = URL(fileURLWithPath: "/tmp/claude-code-watcher-notifications")

    /// 通知用一時ファイルのパス（レガシー: 単一ファイル形式との互換性）
    private static let legacyNotificationFilePath = URL(fileURLWithPath: "/tmp/claude-code-watcher-notification.txt")

    // MARK: - Computed Properties

    /// アクティブなセッション数
    var activeSessionCount: Int {
        allSessions.filter { $0.state == .running }.count
    }

    /// Waiting状態のセッションがあるかどうか
    var hasWaitingSessions: Bool {
        allSessions.contains { $0.state == .waiting }
    }

    /// セッション総数
    var totalSessionCount: Int {
        allSessions.count
    }

    // MARK: - Initialization

    init() {
        loadPinnedSessions()
        setupDistributedNotificationObserver()
    }

    deinit {
        if let observer = notificationObserver {
            DistributedNotificationCenter.default().removeObserver(observer)
        }
    }

    // MARK: - Notification Handling

    /// DistributedNotificationCenterのオブザーバーをセットアップ
    /// Claude Code hooksからの完了通知を受信する
    private func setupDistributedNotificationObserver() {
        notificationObserver = DistributedNotificationCenter.default().addObserver(
            forName: Self.sessionCompletedNotificationName,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                self?.handleSessionCompletedNotification(notification)
            }
        }
    }

    /// セッション完了通知を処理
    /// - Parameter notification: 受信した通知
    private func handleSessionCompletedNotification(_ notification: Notification) {
        // 通知ディレクトリ内のファイルを全て読み取る
        let workingDirs = readNotificationFiles()

        // レガシー形式（単一ファイル）も読み取る
        if let legacyDir = try? String(contentsOf: Self.legacyNotificationFilePath, encoding: .utf8) {
            processCompletedNotification(workingDir: legacyDir)
        }

        // ディレクトリ形式の通知を処理
        for workingDir in workingDirs {
            processCompletedNotification(workingDir: workingDir)
        }

        // レガシー一時ファイルの削除は遅延実行（他のViewModelが読み取る時間を確保）
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            try? FileManager.default.removeItem(at: Self.legacyNotificationFilePath)
        }
    }

    /// 通知ディレクトリ内のファイルを読み取り、workingDirectoryのリストを返す
    /// - Returns: workingDirectoryパスの配列
    private func readNotificationFiles() -> [String] {
        let fm = FileManager.default
        let dirPath = Self.notificationDirectory.path

        guard fm.fileExists(atPath: dirPath) else { return [] }

        var workingDirs: [String] = []
        guard let files = try? fm.contentsOfDirectory(atPath: dirPath) else { return [] }

        for file in files where file.hasPrefix("notification-") {
            let filePath = Self.notificationDirectory.appendingPathComponent(file)
            if let content = try? String(contentsOf: filePath, encoding: .utf8) {
                workingDirs.append(content)
            }
            // 読み取り後に削除（TerminalSessionManagerも読み取るため遅延削除）
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                try? fm.removeItem(at: filePath)
            }
        }

        return workingDirs
    }

    /// 完了通知を処理してセッション状態を更新
    /// - Parameter workingDir: 完了したセッションのworkingDirectory
    private func processCompletedNotification(workingDir: String) {
        let normalizedWorkingDir = workingDir.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if let session = allSessions.first(where: {
            $0.workingDirectory.trimmingCharacters(in: CharacterSet(charactersIn: "/")) == normalizedWorkingDir
        }) {
            // 既にwaiting/idle/terminatedの場合は更新しない
            guard session.state == .running else {
                return
            }
            session.forceUpdateState(.waiting)
            session.markAsCompleted()
            playCompletionSound()
            applyFilter()
        }
    }

    // MARK: - Public Methods

    /// 監視を開始
    func startMonitoring() {
        guard !isMonitoring else { return }

        isMonitoring = true
        let interval = TimeInterval(settings.refreshInterval)

        monitoringTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.scanProcesses()
            }
        }

        // 初回スキャンを即座に実行
        Task {
            await scanProcesses()
        }
    }

    /// 監視を停止
    func stopMonitoring() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
        isMonitoring = false
    }

    /// 手動でリフレッシュ
    func refresh() {
        Task {
            await scanProcesses()
        }
    }

    /// フィルターを適用
    func applyFilter() {
        switch filter {
        case .all:
            filteredSessions = sortedSessions(allSessions)
        case .active:
            filteredSessions = sortedSessions(allSessions.filter { $0.state == .running })
        case .waiting:
            filteredSessions = sortedSessions(allSessions.filter { $0.state == .waiting })
        case .idle:
            filteredSessions = sortedSessions(allSessions.filter { $0.state == .idle })
        }
    }

    /// セッションのピン留めを切り替え
    /// - Parameter session: 対象のセッション
    func togglePin(session: Session) {
        session.togglePin()
        savePinnedSessions()
        applyFilter()
    }

    /// セッションのメモを更新
    /// - Parameters:
    ///   - session: 対象のセッション
    ///   - memo: 新しいメモテキスト
    func updateMemo(session: Session, memo: String) {
        session.updateMemo(memo)
        if let memoText = session.memo {
            let sessionMemo = SessionMemo(path: session.workingDirectory, memoText: memoText)
            storageService.saveMemo(path: session.workingDirectory, memo: sessionMemo)
        }
    }

    // MARK: - Private Methods

    /// プロセスをスキャン
    private func scanProcesses() async {
        do {
            let processes = try await ProcessCommand.getClaudeProcesses()

            // 埋め込みターミナルで起動したプロセスを除外
            var filteredProcesses: [ProcessInfo] = []
            for process in processes {
                let isEmbedded = await ProcessCommand.isChildOfCurrentApp(pid: process.pid)
                if !isEmbedded {
                    filteredProcesses.append(process)
                } else {
                    print("[SessionListViewModel] 埋め込みターミナルのプロセスを除外: PID \(process.pid)")
                }
            }

            updateSessions(from: filteredProcesses)
            lastUpdated = Date()

            // Claude Codeの出力を更新
            refreshClaudeOutputs()

            // システムリソースを更新
            await updateSystemResources()
        } catch {
            print("Error scanning processes: \(error)")
        }
    }

    /// システムリソース使用率を更新
    private func updateSystemResources() async {
        do {
            let cpuUsage = try await ProcessCommand.getSystemCpuUsage()
            let memoryInfo = try await ProcessCommand.getSystemMemoryUsage()

            systemCpuUsage = cpuUsage
            systemMemoryUsage = memoryInfo.percentage
        } catch {
            print("Error updating system resources: \(error)")
        }
    }

    /// Claude Codeの出力を更新
    private func refreshClaudeOutputs() {
        claudeSessionDataService.refreshOutputs(for: allSessions)
    }

    /// プロセス情報からセッションを更新
    private func updateSessions(from processes: [ProcessInfo]) {
        // 既存のセッションのPIDセット
        let existingPids = Set(allSessions.map { $0.processInfo.pid })

        // 新しいプロセスのPIDセット
        let newPids = Set(processes.map { $0.pid })

        // 終了したセッションを削除または状態を更新
        for session in allSessions {
            if !newPids.contains(session.processInfo.pid) {
                session.updateState(.terminated)
            }
        }

        // 終了したセッションを除外
        allSessions.removeAll { $0.state == .terminated }

        // 新しいセッションを追加
        for process in processes where !existingPids.contains(process.pid) {
            Task {
                let workingDir = try? await ProcessCommand.getWorkingDirectory(pid: process.pid)

                // 無効な作業ディレクトリをフィルタリング
                guard let validDir = workingDir,
                      isValidWorkingDirectory(validDir) else {
                    return
                }

                // ターミナルアプリを検出
                let terminalApp = await detectTerminalAppForProcess(process)

                let session = Session(
                    processInfo: process,
                    workingDirectory: validDir,
                    state: detectState(from: process),
                    terminalApp: terminalApp
                )

                // ピン留め状態を復元
                let pinnedPaths = storageService.loadPinnedSessions()
                session.isPinned = pinnedPaths.contains(session.workingDirectory)

                // メモを復元
                if let memo = storageService.loadMemo(path: session.workingDirectory) {
                    session.updateMemo(memo.memoText)
                }

                await MainActor.run {
                    // 重複チェック（非同期Taskによる競合を防ぐ）
                    guard !self.allSessions.contains(where: { $0.processInfo.pid == process.pid }) else {
                        return
                    }
                    self.allSessions.append(session)
                    // 新しいセッションのClaude出力を即座に取得
                    self.claudeSessionDataService.refreshOutput(for: session)
                    self.applyFilter()
                }
            }
        }

        // 既存のセッションの状態を更新
        for session in allSessions {
            if let process = processes.first(where: { $0.pid == session.processInfo.pid }) {
                let previousState = session.state
                let newState = detectState(from: process)

                session.updateProcessInfo(process)
                let stateChanged = session.updateState(newState)

                // Running → Waiting/Idle に変化した場合、完了としてマーク＆音を再生
                if stateChanged && previousState == .running && (session.state == .waiting || session.state == .idle) {
                    session.markAsCompleted()
                    playCompletionSound()
                }
            }
        }

        applyFilter()
    }

    /// 完了音を再生
    private func playCompletionSound() {
        // UserDefaultsから直接読み込み（@AppStorageの遅延反映問題を回避）
        // キーが存在しない場合はデフォルト値true
        let soundEnabled: Bool
        if UserDefaults.standard.object(forKey: Constants.UserDefaultsKeys.soundEnabled) == nil {
            soundEnabled = true
        } else {
            soundEnabled = UserDefaults.standard.bool(forKey: Constants.UserDefaultsKeys.soundEnabled)
        }
        guard soundEnabled else { return }
        // システムサウンドを再生（Glass音）
        NSSound(named: "Glass")?.play()
    }

    /// プロセス情報から状態を判定
    private func detectState(from process: ProcessInfo) -> SessionState {
        if process.cpuUsage > Constants.ProcessDetection.runningCpuThreshold {
            return .running
        } else if process.cpuUsage < Constants.ProcessDetection.idleCpuThreshold {
            // TODO: I/O状態を確認してwaitingかidleを判定
            return .idle
        }
        return .idle
    }

    /// セッションをソート（完了 → ピン留め → 実行中 → その他）
    private func sortedSessions(_ sessions: [Session]) -> [Session] {
        sessions.sorted { lhs, rhs in
            // 1. 最近完了したセッションを最優先
            if lhs.recentlyCompleted != rhs.recentlyCompleted {
                return lhs.recentlyCompleted
            }
            // 2. ピン留め優先
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned
            }
            // 3. 実行中を優先
            let lhsRunning = lhs.state == .running
            let rhsRunning = rhs.state == .running
            if lhsRunning != rhsRunning {
                return lhsRunning
            }
            // 4. PIDで安定ソート（小さい順 = 古いプロセス順）
            return lhs.processInfo.pid < rhs.processInfo.pid
        }
    }

    /// プロセスに対応するターミナルアプリを検出
    private func detectTerminalAppForProcess(_ process: ProcessInfo) async -> TerminalApp? {
        // 方法1: 親プロセス階層をたどって検出
        if let currentParentPid = getParentPid(pid: process.pid) {
            var currentPid = currentParentPid
            var depth = 0
            let maxDepth = 15

            while currentPid > 1 && depth < maxDepth {
                if let processName = getProcessName(pid: currentPid) {
                    let lowercased = processName.lowercased()

                    // ターミナルアプリを検出
                    if lowercased.contains("warp") {
                        return .warp
                    } else if lowercased.contains("cursor") {
                        return .cursor
                    } else if lowercased.contains("iterm") {
                        return .iterm2
                    } else if lowercased.contains("terminal") && !lowercased.contains("watcher") && !lowercased.contains("pty") {
                        return .terminal
                    }
                }

                if let parentPid = getParentPid(pid: currentPid), parentPid != currentPid {
                    currentPid = parentPid
                } else {
                    break
                }
                depth += 1
            }
        }

        // 方法2: TTYベースで検出（親プロセス階層で見つからなかった場合）
        if let ttyBasedApp = detectTerminalAppByTty(pid: process.pid) {
            return ttyBasedApp
        }

        // 方法3: 最終フォールバック（実行中のアプリから推測）
        // 誤判定を避けるためnilを返す
        return detectByRunningTerminals()
    }

    /// TTYベースでターミナルアプリを検出
    private func detectTerminalAppByTty(pid: Int) -> TerminalApp? {
        // 1. プロセスのTTYを取得
        guard let tty = getProcessTty(pid: pid), !tty.isEmpty, tty != "??" else {
            return nil
        }

        // 2. TTYデバイスを開いているプロセスを取得（lsofを使用）
        let ttyDevice = tty.hasPrefix("/dev/") ? tty : "/dev/\(tty)"
        guard let lsofPids = getProcessesUsingTty(ttyDevice: ttyDevice) else {
            return nil
        }

        // 3. 各プロセスの親をたどってターミナルアプリを特定
        for lsofPid in lsofPids {
            var currentPid = lsofPid
            var depth = 0
            let maxDepth = 20

            while currentPid > 1 && depth < maxDepth {
                if let processName = getProcessName(pid: currentPid) {
                    let lowercased = processName.lowercased()

                    // ターミナルアプリを検出
                    if lowercased.contains("warp") {
                        return .warp
                    } else if lowercased.contains("cursor") {
                        return .cursor
                    } else if lowercased.contains("iterm") {
                        return .iterm2
                    } else if lowercased.contains("terminal") && !lowercased.contains("watcher") && !lowercased.contains("pty") {
                        return .terminal
                    }
                }

                if let parentPid = getParentPid(pid: currentPid), parentPid != currentPid {
                    currentPid = parentPid
                } else {
                    break
                }
                depth += 1
            }
        }

        return nil
    }

    /// プロセスのTTYを取得
    private func getProcessTty(pid: Int) -> String? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["-p", String(pid), "-o", "tty="]

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice

        do {
            try task.run()
            task.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }

    /// TTYデバイスを使用しているプロセスのPIDリストを取得
    private func getProcessesUsingTty(ttyDevice: String) -> [Int]? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
        task.arguments = ["-t", ttyDevice]

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice

        do {
            try task.run()
            task.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            guard let output = String(data: data, encoding: .utf8) else {
                return nil
            }

            let pids = output
                .components(separatedBy: .newlines)
                .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }

            return pids.isEmpty ? nil : pids
        } catch {
            return nil
        }
    }

    /// 実行中のターミナルアプリから検出（最終フォールバック）
    /// 注意: この方法は不正確なため、nilを返すことを推奨
    private func detectByRunningTerminals() -> TerminalApp? {
        // フォールバックでは誤判定を避けるためnilを返す
        // 本当に判定できない場合は、UIで「不明」と表示する
        return nil
    }

    /// プロセス名を取得
    private func getProcessName(pid: Int) -> String? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["-p", String(pid), "-o", "comm="]

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice

        do {
            try task.run()
            task.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }

    /// 親プロセスIDを取得
    private func getParentPid(pid: Int) -> Int? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["-p", String(pid), "-o", "ppid="]

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice

        do {
            try task.run()
            task.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
               let ppid = Int(output) {
                return ppid
            }
        } catch {
            // エラー時はnil
        }
        return nil
    }

    /// 作業ディレクトリが有効かどうかを判定
    private func isValidWorkingDirectory(_ path: String) -> Bool {
        // 無効なパスをフィルタリング
        let invalidPaths = [
            "/",
            "/tmp",
            "/private/tmp",
            "/var",
            "/usr"
        ]

        // 完全一致で無効なパス
        if invalidPaths.contains(path) {
            return false
        }

        // scratchpad, tmp, temp を含むパスは除外
        let lowercasePath = path.lowercased()
        if lowercasePath.contains("scratchpad") ||
           lowercasePath.contains("/tmp/") ||
           lowercasePath.contains("/temp/") {
            return false
        }

        // ユーザーのホームディレクトリ配下、または有効なプロジェクトパスのみを許可
        let homeDir = NSHomeDirectory()
        if path.hasPrefix(homeDir) {
            return true
        }

        // /Users/ 配下のパスは許可
        if path.hasPrefix("/Users/") {
            return true
        }

        return false
    }

    /// ピン留めされたセッションを保存
    private func savePinnedSessions() {
        let pinnedPaths = allSessions.filter { $0.isPinned }.map { $0.workingDirectory }
        storageService.savePinnedSessions(pinnedPaths)
    }

    /// ピン留めされたセッションを読み込み
    private func loadPinnedSessions() {
        // 起動時に読み込み、セッション作成時に適用
    }
}
