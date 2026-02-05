import Foundation
import AppKit
import CoreGraphics

/// ターミナル連携サービス
/// ターミナルアプリケーションとの連携機能を提供
@MainActor
final class TerminalIntegrationService {

    // MARK: - Singleton

    static let shared = TerminalIntegrationService()

    private init() {}

    // MARK: - Public Methods

    /// セッションのターミナルをアクティブにする
    /// - Parameter session: 対象セッション
    func activateTerminal(for session: Session) {
        // 常にターミナルアプリを再検出（プロセスツリーから正確に判定）
        let detectedApp = detectTerminalApp(for: session)
        session.terminalApp = detectedApp

        guard let app = session.terminalApp else {
            return
        }

        // AppleScript対応アプリと非対応アプリで処理を分ける
        if app.supportsAppleScript {
            // 1. まずアプリをアクティブにする
            activateApp(app)

            // 2. AppleScript対応アプリの場合、特定のウィンドウ/タブを探す
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self.focusSpecificWindow(app: app, session: session)
            }
        } else {
            // AppleScript非対応アプリ（Cursor, Warp）
            // 2段階アプローチ + ポーリングでSpace切り替えに対応
            activateNonAppleScriptApp(app: app, session: session)
        }
    }

    /// セッションのウィンドウIDを取得・更新する
    /// - Parameter session: 対象セッション
    /// - Returns: 取得したウィンドウID（取得できない場合はnil）
    @discardableResult
    func updateWindowId(for session: Session) -> CGWindowID? {
        // ターミナルアプリを検出
        let app = session.terminalApp ?? detectTerminalApp(for: session)
        session.terminalApp = app

        guard let terminalApp = app else {
            return nil
        }

        // CGWindowIDを取得（作業ディレクトリでマッチング）
        let windowId = AppleScriptBridge.getWindowId(
            forClaudePid: session.processInfo.pid,
            terminalApp: terminalApp,
            workingDirectory: session.workingDirectory
        )

        // セッションに保存
        session.windowId = windowId

        if let windowId = windowId {
            print("[TerminalIntegration] ウィンドウID取得成功: \(windowId) (PID: \(session.processInfo.pid))")
        } else {
            print("[TerminalIntegration] ウィンドウID取得失敗 (PID: \(session.processInfo.pid))")
        }

        return windowId
    }

    /// ターミナルにテキストを送信
    /// - Parameters:
    ///   - text: 送信するテキスト
    ///   - session: 対象セッション
    ///   - pressReturn: Returnキーも送信するか（デフォルト: true）
    func sendText(_ text: String, to session: Session, pressReturn: Bool = true) {
        // ターミナルアプリが未検出の場合は検出
        if session.terminalApp == nil {
            session.terminalApp = detectTerminalApp(for: session)
        }

        // 1. まずターミナルをアクティブ化
        activateTerminal(for: session)

        // 2. 少し待機してからキー入力を送信（アクティベーション完了を待つ）
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let success = AppleScriptBridge.sendKeystroke(text, pressReturn: pressReturn)
            if success {
                print("[TerminalIntegration] テキスト送信成功: \(text)")
            } else {
                print("[TerminalIntegration] テキスト送信失敗: \(text)")
            }
        }
    }

    /// 指定したパスをFinderで開く
    /// - Parameter path: 開くパス
    func openInFinder(path: String) {
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: url.path)
    }

    /// パスをクリップボードにコピー
    /// - Parameter path: コピーするパス
    func copyPathToClipboard(path: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(path, forType: .string)
    }

    /// ターミナルで新規タブを開く
    /// - Parameters:
    ///   - app: ターミナルアプリケーション
    ///   - path: 作業ディレクトリ
    func openNewTerminalTab(app: TerminalApp, path: String) {
        // AppleScript非対応アプリ（Warp, Cursor）はopenコマンドで開く
        if !app.supportsAppleScript {
            openWithOpenCommand(app: app, path: path)
            return
        }

        // AppleScript対応アプリ（Terminal.app, iTerm2）
        do {
            try AppleScriptBridge.activateTerminal(app, workingDirectory: path)
        } catch {
            print("[TerminalIntegration] ターミナル起動エラー: \(error.localizedDescription)")
            // フォールバック: openコマンドで開く
            openWithOpenCommand(app: app, path: path)
        }
    }

    /// openコマンドでターミナルアプリを開く
    /// - Parameters:
    ///   - app: ターミナルアプリケーション
    ///   - path: 作業ディレクトリ
    private func openWithOpenCommand(app: TerminalApp, path: String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["-a", app.displayName, path]

        do {
            try task.run()
            print("[TerminalIntegration] open -a \(app.displayName) \(path)")
        } catch {
            print("[TerminalIntegration] openコマンド失敗: \(error)")
            activateApp(app)
        }
    }

    /// プロジェクトをエディタで開く
    /// - Parameters:
    ///   - path: プロジェクトパス
    ///   - editor: エディタのバンドルID
    func openInEditor(path: String, editor: String = "com.microsoft.VSCode") {
        let url = URL(fileURLWithPath: path)

        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: editor) {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true

            NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: configuration)
        } else {
            // エディタが見つからない場合はFinderで開く
            openInFinder(path: path)
        }
    }

    // MARK: - Private Methods

    /// アプリをアクティブにする
    private func activateApp(_ app: TerminalApp) {
        // 実行中のアプリを探してアクティブ化
        if let runningApp = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleIdentifier).first {
            runningApp.activate(options: [.activateIgnoringOtherApps])
        } else {
            // アプリを起動
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) {
                let config = NSWorkspace.OpenConfiguration()
                config.activates = true
                NSWorkspace.shared.openApplication(at: url, configuration: config)
            }
        }
    }

    /// 特定のウィンドウ/タブにフォーカス（AppleScript対応アプリのみ）
    private func focusSpecificWindow(app: TerminalApp, session: Session) {
        do {
            // まずPIDベースで試行
            try AppleScriptBridge.activateTerminalWindow(app, pid: session.processInfo.pid)
        } catch {
            do {
                // ディレクトリベースで試行
                try AppleScriptBridge.activateTerminalByDirectory(app, workingDirectory: session.workingDirectory)
            } catch {
                // 特定できなくてもアプリは既にアクティブなので問題なし
            }
        }
    }

    /// AppleScript非対応アプリのウィンドウアクティベーション
    /// openコマンドで作業ディレクトリを開くことで正しいウィンドウにフォーカス
    private func activateNonAppleScriptApp(app: TerminalApp, session: Session) {
        print("[TerminalIntegration] AppleScript非対応アプリ: \(app.displayName)")

        let workingDirectory = session.workingDirectory

        // openコマンドで作業ディレクトリを開く（既存のウィンドウがあればそれをフォーカス）
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["-a", app.displayName, workingDirectory]

        do {
            try task.run()
            print("[TerminalIntegration] open -a \(app.displayName) \(workingDirectory)")
        } catch {
            print("[TerminalIntegration] openコマンド失敗: \(error)")
            // フォールバック: アプリをアクティブにするだけ
            activateApp(app)
        }
    }

    /// ウィンドウタイトルでマッチングしてウィンドウを前面に持ってくる
    /// - Parameters:
    ///   - app: ターミナルアプリケーション
    ///   - titleContains: タイトルに含まれる文字列
    /// - Returns: 成功した場合はtrue
    private func raiseWindowByTitle(app: TerminalApp, titleContains: String) -> Bool {
        // アプリのPIDを取得
        guard let runningApp = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleIdentifier).first else {
            return false
        }

        let pid = runningApp.processIdentifier

        // アプリのAXUIElementを取得
        let appElement = AXUIElementCreateApplication(pid)

        // ウィンドウ一覧を取得
        var windowsRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)

        guard result == .success, let windows = windowsRef as? [AXUIElement] else {
            print("[TerminalIntegration] ウィンドウ一覧の取得に失敗")
            return false
        }

        print("[TerminalIntegration] ウィンドウ数: \(windows.count), 検索: \(titleContains)")

        // タイトルでマッチするウィンドウを探す
        for window in windows {
            var titleRef: CFTypeRef?
            let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleRef)

            if titleResult == .success, let title = titleRef as? String {
                print("[TerminalIntegration] ウィンドウタイトル: \(title)")

                if title.contains(titleContains) {
                    // ウィンドウを前面に持ってくる
                    AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, true as CFTypeRef)
                    AXUIElementPerformAction(window, kAXRaiseAction as CFString)

                    // アプリをアクティブにする
                    runningApp.activate(options: [.activateIgnoringOtherApps])

                    print("[TerminalIntegration] マッチしたウィンドウを前面に移動: \(title)")
                    return true
                }
            }
        }

        print("[TerminalIntegration] マッチするウィンドウが見つかりません: \(titleContains)")
        return false
    }

    /// セッションのターミナルアプリを検出
    private func detectTerminalApp(for session: Session) -> TerminalApp? {
        let pid = session.processInfo.pid

        // 現在のプロセスの親PIDをシステムから直接取得
        guard let currentParentPid = getParentPid(pid: pid) else {
            return detectByRunningTerminals()
        }

        // 方法1: 祖先プロセスをたどる
        if let app = detectByAncestorProcess(startPid: currentParentPid) {
            return app
        }

        // 方法2: 実行中のターミナルアプリを確認
        if let app = detectByRunningTerminals() {
            return app
        }

        // デフォルト: Terminal.app
        return .terminal
    }

    /// 祖先プロセスからターミナルを検出
    private func detectByAncestorProcess(startPid: Int) -> TerminalApp? {
        var currentPid = startPid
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

        return nil
    }

    /// 実行中のターミナルアプリから検出
    private func detectByRunningTerminals() -> TerminalApp? {
        // 優先順位: Cursor > Warp > iTerm2 > Terminal
        let priorities: [TerminalApp] = [.cursor, .warp, .iterm2, .terminal]

        for app in priorities {
            if NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleIdentifier).first != nil {
                return app
            }
        }

        return nil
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
}
