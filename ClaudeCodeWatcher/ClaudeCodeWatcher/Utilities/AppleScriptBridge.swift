import Foundation
import AppKit
import ApplicationServices
import CoreGraphics

/// AppleScript実行ブリッジ
/// ターミナルアプリケーションとの連携に使用
enum AppleScriptBridge {

    // MARK: - Errors

    /// AppleScript実行エラー
    enum AppleScriptError: Error, LocalizedError {
        case executionFailed(String)
        case compilationFailed(String)
        case unsupportedTerminal(TerminalApp)

        var errorDescription: String? {
            switch self {
            case .executionFailed(let message):
                return "AppleScript実行エラー: \(message)"
            case .compilationFailed(let message):
                return "AppleScriptコンパイルエラー: \(message)"
            case .unsupportedTerminal(let app):
                return "\(app.displayName)はAppleScriptに対応していません"
            }
        }
    }

    // MARK: - Public Methods

    /// AppleScriptを実行
    /// - Parameter script: 実行するスクリプト
    /// - Returns: 実行結果の文字列
    /// - Throws: AppleScriptError
    static func execute(_ script: String) throws -> String {
        var errorDict: NSDictionary?
        let appleScript = NSAppleScript(source: script)

        guard let scriptObject = appleScript else {
            throw AppleScriptError.compilationFailed("スクリプトの初期化に失敗しました")
        }

        let result = scriptObject.executeAndReturnError(&errorDict)

        if let error = errorDict {
            let message = error[NSAppleScript.errorMessage] as? String ?? "不明なエラー"
            throw AppleScriptError.executionFailed(message)
        }

        return result.stringValue ?? ""
    }

    /// 指定したターミナルをアクティブにする
    /// - Parameters:
    ///   - app: ターミナルアプリケーション
    ///   - workingDirectory: 作業ディレクトリ（オプション）
    /// - Throws: AppleScriptError
    static func activateTerminal(_ app: TerminalApp, workingDirectory: String? = nil) throws {
        // AppleScript対応確認
        guard app.supportsAppleScript else {
            // AppleScript非対応の場合はNSWorkspaceで起動
            try activateWithNSWorkspace(app)
            return
        }

        let script: String
        switch app {
        case .terminal:
            script = buildTerminalAppScript(workingDirectory: workingDirectory)
        case .iterm2:
            script = buildITerm2Script(workingDirectory: workingDirectory)
        case .warp, .cursor:
            // WarpとCursorはAppleScript非対応なのでNSWorkspaceを使用
            try activateWithNSWorkspace(app)
            return
        }

        _ = try execute(script)
    }

    /// ターミナルの特定のウィンドウをアクティブにする（PIDベース）
    /// - Parameters:
    ///   - app: ターミナルアプリケーション
    ///   - pid: プロセスID
    /// - Throws: AppleScriptError
    static func activateTerminalWindow(_ app: TerminalApp, pid: Int) throws {
        guard app.supportsAppleScript else {
            try activateWithNSWorkspace(app)
            return
        }

        // Terminal.appの場合、特定のウィンドウを探す
        if app == .terminal {
            let script = """
            tell application "Terminal"
                activate
                set windowList to every window
                repeat with w in windowList
                    try
                        set tabList to every tab of w
                        repeat with t in tabList
                            set processList to processes of t
                            repeat with p in processList
                                if unix id of p is \(pid) then
                                    set selected of t to true
                                    set frontmost of w to true
                                    return "found"
                                end if
                            end repeat
                        end repeat
                    end try
                end repeat
            end tell
            return "not found"
            """
            _ = try execute(script)
        } else if app == .iterm2 {
            let script = """
            tell application "iTerm"
                activate
                repeat with w in windows
                    repeat with t in tabs of w
                        repeat with s in sessions of t
                            if tty of s contains "\(pid)" then
                                select t
                                return "found"
                            end if
                        end repeat
                    end repeat
                end repeat
            end tell
            return "not found"
            """
            _ = try execute(script)
        } else {
            try activateTerminal(app)
        }
    }

    /// 作業ディレクトリでターミナルウィンドウを特定してアクティブにする
    /// - Parameters:
    ///   - app: ターミナルアプリケーション
    ///   - workingDirectory: 作業ディレクトリ
    /// - Throws: AppleScriptError
    static func activateTerminalByDirectory(_ app: TerminalApp, workingDirectory: String) throws {
        guard app.supportsAppleScript else {
            try activateWithNSWorkspace(app)
            return
        }

        if app == .terminal {
            // Terminal.appで作業ディレクトリに一致するタブを探す
            let script = """
            tell application "Terminal"
                activate
                set windowList to every window
                repeat with w in windowList
                    try
                        set tabList to every tab of w
                        repeat with t in tabList
                            -- カスタムタイトルまたはデフォルトタイトルをチェック
                            set tabHistory to history of t
                            if tabHistory contains "\(workingDirectory)" then
                                set selected of t to true
                                set frontmost of w to true
                                return "found"
                            end if
                        end repeat
                    end try
                end repeat
            end tell
            return "not found"
            """
            _ = try execute(script)
        } else if app == .iterm2 {
            let script = """
            tell application "iTerm"
                activate
                repeat with w in windows
                    repeat with t in tabs of w
                        repeat with s in sessions of t
                            if name of s contains "\(workingDirectory)" then
                                select t
                                return "found"
                            end if
                        end repeat
                    end repeat
                end repeat
            end tell
            return "not found"
            """
            _ = try execute(script)
        } else {
            try activateTerminal(app)
        }
    }

    // MARK: - Private Methods

    /// NSWorkspaceでアプリケーションをアクティブにする
    private static func activateWithNSWorkspace(_ app: TerminalApp) throws {
        let workspace = NSWorkspace.shared
        guard let url = workspace.urlForApplication(withBundleIdentifier: app.bundleIdentifier) else {
            throw AppleScriptError.executionFailed("\(app.displayName)が見つかりません")
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true

        // 同期的に実行するためにセマフォを使用
        let semaphore = DispatchSemaphore(value: 0)
        var openError: Error?

        workspace.openApplication(at: url, configuration: configuration) { _, error in
            openError = error
            semaphore.signal()
        }

        semaphore.wait()

        if let error = openError {
            throw AppleScriptError.executionFailed(error.localizedDescription)
        }
    }

    /// Terminal.app用のAppleScriptを生成
    private static func buildTerminalAppScript(workingDirectory: String?) -> String {
        if let directory = workingDirectory {
            return """
            tell application "Terminal"
                activate
                if (count of windows) is 0 then
                    do script "cd '\(directory)'"
                else
                    do script "cd '\(directory)'" in front window
                end if
            end tell
            """
        } else {
            return """
            tell application "Terminal"
                activate
            end tell
            """
        }
    }

    /// iTerm2用のAppleScriptを生成
    private static func buildITerm2Script(workingDirectory: String?) -> String {
        if let directory = workingDirectory {
            return """
            tell application "iTerm"
                activate
                if (count of windows) is 0 then
                    create window with default profile
                end if
                tell current session of current window
                    write text "cd '\(directory)'"
                end tell
            end tell
            """
        } else {
            return """
            tell application "iTerm"
                activate
            end tell
            """
        }
    }

    // MARK: - Keystroke Methods

    /// System Events経由でキー入力を送信
    /// - Parameters:
    ///   - text: 送信するテキスト
    ///   - pressReturn: Returnキーも送信するか
    /// - Returns: 成功した場合はtrue
    /// - Note: Accessibility権限が必要（System Settings > Privacy & Security > Accessibility）
    static func sendKeystroke(_ text: String, pressReturn: Bool = true) -> Bool {
        // 特殊文字をエスケープ
        let escapedText = text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")

        let returnScript = pressReturn ? "\nkeystroke return" : ""
        let script = """
        tell application "System Events"
            keystroke "\(escapedText)"\(returnScript)
        end tell
        """

        do {
            _ = try execute(script)
            return true
        } catch {
            print("[AppleScriptBridge] keystroke送信エラー: \(error.localizedDescription)")
            return false
        }
    }

    // MARK: - CGWindowID Methods

    /// Claude CodeプロセスのPIDから対応するウィンドウのCGWindowIDを取得
    /// セッション検出時に呼び出し、取得したIDをセッションに保存する
    /// - Parameters:
    ///   - claudePid: Claude CodeのプロセスID
    ///   - terminalApp: ターミナルアプリケーション
    ///   - workingDirectory: 作業ディレクトリ（ウィンドウタイトルでのマッチングに使用）
    /// - Returns: ウィンドウID（取得できない場合はnil）
    static func getWindowId(forClaudePid claudePid: Int, terminalApp: TerminalApp, workingDirectory: String? = nil) -> CGWindowID? {
        // ターミナルアプリのプロセスを取得
        guard let runningApp = NSRunningApplication.runningApplications(withBundleIdentifier: terminalApp.bundleIdentifier).first else {
            print("[AppleScriptBridge] ターミナルアプリが見つかりません: \(terminalApp.bundleIdentifier)")
            return nil
        }

        let terminalPid = runningApp.processIdentifier

        // CGWindowListCopyWindowInfoで全ウィンドウ情報を取得（オフスクリーンも含む）
        guard let windowList = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            print("[AppleScriptBridge] ウィンドウリストの取得に失敗")
            return nil
        }

        // ターミナルアプリのウィンドウをフィルタリング（通常のウィンドウのみ）
        let terminalWindows = windowList.filter { windowInfo in
            guard let ownerPid = windowInfo[kCGWindowOwnerPID as String] as? Int32,
                  let layer = windowInfo[kCGWindowLayer as String] as? Int32 else {
                return false
            }
            // layer == 0 は通常のウィンドウ（メニュー、ダイアログ等を除外）
            return ownerPid == terminalPid && layer == 0
        }

        print("[AppleScriptBridge] ターミナルウィンドウ数: \(terminalWindows.count)")

        // ウィンドウが1つしかない場合はそれを返す
        if terminalWindows.count == 1 {
            if let windowId = terminalWindows.first?[kCGWindowNumber as String] as? CGWindowID {
                print("[AppleScriptBridge] 唯一のウィンドウID: \(windowId)")
                return windowId
            }
        }

        // 複数ウィンドウがある場合、作業ディレクトリ名でマッチングを試みる
        if let workingDir = workingDirectory {
            let projectName = URL(fileURLWithPath: workingDir).lastPathComponent
            let parentDirName = URL(fileURLWithPath: workingDir).deletingLastPathComponent().lastPathComponent

            print("[AppleScriptBridge] ウィンドウタイトルで検索: projectName=\(projectName), parentDir=\(parentDirName)")

            // プロジェクト名でマッチング
            for window in terminalWindows {
                if let windowName = window[kCGWindowName as String] as? String,
                   let windowId = window[kCGWindowNumber as String] as? CGWindowID {
                    print("[AppleScriptBridge] ウィンドウ: ID=\(windowId), タイトル=\(windowName)")

                    if windowName.contains(projectName) {
                        print("[AppleScriptBridge] プロジェクト名でマッチ: \(projectName) -> ウィンドウID: \(windowId)")
                        return windowId
                    }
                }
            }

            // 親ディレクトリ名でマッチング（プロジェクト名でマッチしなかった場合）
            if !parentDirName.isEmpty && parentDirName != "/" {
                for window in terminalWindows {
                    if let windowName = window[kCGWindowName as String] as? String,
                       let windowId = window[kCGWindowNumber as String] as? CGWindowID,
                       windowName.contains(parentDirName) {
                        print("[AppleScriptBridge] 親ディレクトリ名でマッチ: \(parentDirName) -> ウィンドウID: \(windowId)")
                        return windowId
                    }
                }
            }
        }

        print("[AppleScriptBridge] マッチするウィンドウが見つかりません")
        return nil
    }
}
