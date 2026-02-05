import Foundation
import SwiftUI
import Combine

/// 埋め込みターミナルセッションを管理するViewModel
/// 複数のClaude Codeセッションを切り替えて使用できる
@MainActor
final class TerminalSessionManager: ObservableObject {

    // MARK: - Published Properties

    /// 管理中のセッション一覧
    @Published private(set) var sessions: [EmbeddedTerminalSession] = []

    /// 現在アクティブなセッション
    @Published var activeSession: EmbeddedTerminalSession?

    /// エラーメッセージ
    @Published var errorMessage: String?

    // MARK: - Private Properties

    /// UserDefaultsのセッション保存キー
    private let sessionsKey = Constants.UserDefaultsKeys.embeddedTerminalSessions

    /// DistributedNotificationCenterのオブザーバートークン
    private var notificationObserver: NSObjectProtocol?

    /// セッション完了通知の名前
    private static let sessionCompletedNotificationName = NSNotification.Name("com.claudecodewatcher.sessionCompleted")

    /// 通知用一時ファイルのディレクトリ（hooksスクリプトがworkingDirectoryを書き込む）
    private static let notificationDirectory = URL(fileURLWithPath: "/tmp/claude-code-watcher-notifications")

    /// 通知用一時ファイルのパス（レガシー: 単一ファイル形式との互換性）
    private static let legacyNotificationFilePath = URL(fileURLWithPath: "/tmp/claude-code-watcher-notification.txt")

    // MARK: - Computed Properties

    /// セッションが存在するかどうか
    var hasSessions: Bool {
        !sessions.isEmpty
    }

    /// 新しいセッションを作成可能かどうか
    var canCreateNewSession: Bool {
        sessions.count < Constants.EmbeddedTerminal.maxSessions
    }

    /// アクティブセッションのインデックス
    var activeSessionIndex: Int? {
        guard let activeSession = activeSession else { return nil }
        return sessions.firstIndex(of: activeSession)
    }

    // MARK: - Initialization

    init() {
        loadSessions()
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
    /// - Parameter notification: 受信した通知（userInfoはプロセス間で送信されないため使用しない）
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
            // 読み取り後に削除（他のViewModelが読み取る時間を確保するため遅延削除）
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
        if let session = sessions.first(where: {
            $0.workingDirectory.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")) == normalizedWorkingDir
        }) {
            // 既にcompletedまたはterminatedの場合は更新しない
            guard session.state == .running || session.state == .waiting else {
                return
            }
            session.state = .completed
            session.markAsCompleted()
            objectWillChange.send()
        }
    }

    // MARK: - Terminal Output State Detection

    /// ターミナル出力から状態を検出してセッションを更新
    /// - Parameters:
    ///   - session: 対象セッション
    ///   - lastLine: ターミナルの最終行テキスト
    func handleTerminalOutput(for session: EmbeddedTerminalSession, lastLine: String) {
        guard session.state != .terminated && session.state != .completed else { return }

        if let newState = detectStateFromOutput(lastLine) {
            // 状態が変化した場合のみ更新
            guard newState != session.state else { return }

            // waiting → running への遷移を許可（ユーザーが入力して処理開始）
            // running → waiting への遷移を許可（処理完了してプロンプト表示）
            // starting → running への遷移を許可（Claude Code起動完了）
            // starting → waiting への遷移を許可（シェルプロンプト表示）
            session.state = newState
            objectWillChange.send()
        }
    }

    /// ターミナル出力から状態を検出
    /// - Parameter output: ターミナルの最終行テキスト
    /// - Returns: 検出された状態（nilの場合は変更なし）
    private func detectStateFromOutput(_ output: String) -> EmbeddedTerminalSessionState? {
        // Claude Codeの入力プロンプト `>` を検出（入力待ち状態）
        // Claude Codeは `>` のみ、または `> ` で入力を待つ
        if output == ">" || output == "> " || output.hasSuffix("> ") && output.count <= 3 {
            return .waiting
        }

        // Claude Codeの「?」プロンプト（Yes/No確認待ち）
        if output.hasSuffix("?") || output.hasSuffix("? ") {
            return .waiting
        }

        // シェルプロンプト（% や $）を検出 → シェルに戻った（Claude Code未起動またはexit済み）
        if output.hasSuffix("%") || output.hasSuffix("% ") ||
           output.hasSuffix("$") || output.hasSuffix("$ ") {
            return .waiting
        }

        // Claude Codeが処理中のパターン（ツール使用中、思考中など）
        // 出力が変化している場合はrunningとみなす
        if output.contains("⏳") || output.contains("●") || output.contains("◐") ||
           output.contains("⠋") || output.contains("⠙") || output.contains("⠹") ||
           output.contains("⠸") || output.contains("⠼") || output.contains("⠴") ||
           output.contains("⠦") || output.contains("⠧") || output.contains("⠇") ||
           output.contains("⠏") {
            return .running
        }

        return nil
    }

    // MARK: - Session Management

    /// 新しいセッションを作成
    /// - Parameters:
    ///   - directory: 作業ディレクトリ
    ///   - name: セッション名（オプション）
    ///   - autoStartClaude: Claude Codeを自動起動するかどうか（デフォルト: false）
    /// - Returns: 作成されたセッション
    @discardableResult
    func createSession(
        directory: URL,
        name: String? = nil,
        autoStartClaude: Bool = false
    ) -> EmbeddedTerminalSession? {
        guard canCreateNewSession else {
            errorMessage = "最大セッション数（\(Constants.EmbeddedTerminal.maxSessions)）に達しています"
            return nil
        }

        // ディレクトリの存在確認
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            errorMessage = "指定されたディレクトリが存在しません: \(directory.path)"
            return nil
        }

        let session = EmbeddedTerminalSession(workingDirectory: directory, name: name)

        // セッション作成直後は「起動中」状態
        // ターミナル出力監視で実際の状態（running/waiting）を検出する
        session.state = .starting

        sessions.append(session)
        activeSession = session
        saveSessions()

        return session
    }

    /// セッションを閉じる
    /// - Parameter session: 閉じるセッション
    func closeSession(_ session: EmbeddedTerminalSession) {
        session.terminate()

        if let index = sessions.firstIndex(of: session) {
            sessions.remove(at: index)

            // アクティブセッションを更新
            if activeSession == session {
                if sessions.isEmpty {
                    activeSession = nil
                } else {
                    // 可能であれば同じ位置のセッションをアクティブに
                    let newIndex = min(index, sessions.count - 1)
                    activeSession = sessions[newIndex]
                }
            }
            saveSessions()
        }
    }

    /// すべてのセッションを閉じる
    func closeAllSessions() {
        for session in sessions {
            session.terminate()
        }
        sessions.removeAll()
        activeSession = nil
        saveSessions()
    }

    /// セッションをアクティブにする
    /// - Parameter session: アクティブにするセッション
    func activateSession(_ session: EmbeddedTerminalSession) {
        guard sessions.contains(session) else { return }
        activeSession = session
    }

    /// インデックスでセッションをアクティブにする
    /// - Parameter index: セッションのインデックス
    func activateSession(at index: Int) {
        guard index >= 0 && index < sessions.count else { return }
        activeSession = sessions[index]
    }

    /// 次のセッションに切り替え
    func activateNextSession() {
        guard sessions.count > 1,
              let current = activeSession,
              let currentIndex = sessions.firstIndex(of: current) else { return }

        let nextIndex = (currentIndex + 1) % sessions.count
        activeSession = sessions[nextIndex]
    }

    /// 前のセッションに切り替え
    func activatePreviousSession() {
        guard sessions.count > 1,
              let current = activeSession,
              let currentIndex = sessions.firstIndex(of: current) else { return }

        let previousIndex = (currentIndex - 1 + sessions.count) % sessions.count
        activeSession = sessions[previousIndex]
    }

    // MARK: - Utility

    /// エラーメッセージをクリア
    func clearError() {
        errorMessage = nil
    }

    /// 全セッションのサマリーを更新
    func refreshSummaries() {
        for session in sessions {
            ClaudeSessionDataService.shared.refreshOutput(for: session)
        }
    }

    /// セッションの名前を更新
    /// - Parameters:
    ///   - session: 対象セッション
    ///   - name: 新しい名前
    func renameSession(_ session: EmbeddedTerminalSession, to name: String) {
        session.name = name
        objectWillChange.send()
        saveSessions()
    }

    // MARK: - Persistence

    /// セッション情報をUserDefaultsに保存
    private func saveSessions() {
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(sessions) {
            UserDefaults.standard.set(data, forKey: sessionsKey)
        }
    }

    /// UserDefaultsからセッション情報を復元
    private func loadSessions() {
        guard let data = UserDefaults.standard.data(forKey: sessionsKey) else { return }

        let decoder = JSONDecoder()
        if let restored = try? decoder.decode([EmbeddedTerminalSession].self, from: data) {
            // ディレクトリが存在するセッションのみ復元
            sessions = restored.filter { session in
                FileManager.default.fileExists(atPath: session.workingDirectory.path)
            }

            // 復元されたセッションの状態を.waitingに設定
            // （Claude Codeが実際に起動しているかは不明なため、入力待ち状態とする）
            for session in sessions {
                session.state = .waiting
            }

            activeSession = sessions.first
        }
    }
}
