import Foundation
import AppKit

/// 対応ターミナルアプリケーションを表すenum
/// Terminal.app, Warp, Cursor, iTerm2の4種類を定義
enum TerminalApp: String, Codable, CaseIterable, Identifiable {

    /// macOS標準のTerminal.app
    case terminal

    /// Warpターミナル
    case warp

    /// Cursor（内蔵ターミナル）
    case cursor

    /// iTerm2
    case iterm2

    // MARK: - Identifiable

    var id: String { rawValue }

    // MARK: - Properties

    /// Bundle Identifier
    var bundleIdentifier: String {
        switch self {
        case .terminal:
            return "com.apple.Terminal"
        case .warp:
            return "dev.warp.Warp-Stable"
        case .cursor:
            return "com.todesktop.230313mzl4w4u92"
        case .iterm2:
            return "com.googlecode.iterm2"
        }
    }

    /// 表示名
    var displayName: String {
        switch self {
        case .terminal:
            return "Terminal.app"
        case .warp:
            return "Warp"
        case .cursor:
            return "Cursor"
        case .iterm2:
            return "iTerm2"
        }
    }

    /// 起動コマンド
    var launchCommand: String {
        switch self {
        case .terminal:
            return "open -a Terminal"
        case .warp:
            return "open -a Warp"
        case .cursor:
            return "cursor"
        case .iterm2:
            return "open -a iTerm"
        }
    }

    /// AppleScriptをサポートしているかどうか
    var supportsAppleScript: Bool {
        switch self {
        case .terminal:
            return true
        case .warp:
            return false
        case .cursor:
            return false
        case .iterm2:
            return true
        }
    }

    /// AppleScript用のアプリケーション名
    /// tell application "xxx" で使用する名前
    var appleScriptAppName: String {
        switch self {
        case .terminal:
            return "Terminal"
        case .warp:
            return "Warp"
        case .cursor:
            return "Cursor"
        case .iterm2:
            return "iTerm"
        }
    }

    /// アプリケーションがインストールされているかどうか
    var isInstalled: Bool {
        let workspace = NSWorkspace.shared
        return workspace.urlForApplication(withBundleIdentifier: bundleIdentifier) != nil
    }

    // MARK: - Static Methods

    /// Bundle Identifierからターミナルアプリを特定
    /// - Parameter bundleIdentifier: Bundle Identifier
    /// - Returns: 対応するTerminalApp、見つからない場合はnil
    static func from(bundleIdentifier: String) -> TerminalApp? {
        allCases.first { $0.bundleIdentifier == bundleIdentifier }
    }

    /// プロセス名からターミナルアプリを特定
    /// - Parameter processName: プロセス名
    /// - Returns: 対応するTerminalApp、見つからない場合はnil
    static func from(processName: String) -> TerminalApp? {
        let lowercased = processName.lowercased()

        // Terminal.app（"watcher"を除外して誤検出を防ぐ）
        if lowercased.contains("terminal") && !lowercased.contains("watcher") {
            return .terminal
        }

        // Warp
        if lowercased.contains("warp") {
            return .warp
        }

        // Cursor（"Cursor"または"cursor"を含む、ただし"cursor-"のようなプレフィックスも考慮）
        if lowercased.contains("cursor") {
            return .cursor
        }

        // iTerm2
        if lowercased.contains("iterm") {
            return .iterm2
        }

        // Electron系アプリの追加パターン（Cursor用）
        if lowercased.contains("electron") || lowercased.contains("code helper") {
            // 実行中のCursorがあればCursorと判定
            if NSRunningApplication.runningApplications(withBundleIdentifier: TerminalApp.cursor.bundleIdentifier).first != nil {
                return .cursor
            }
        }

        return nil
    }

    /// インストールされているターミナルアプリの一覧を取得
    /// - Returns: インストールされているターミナルアプリの配列
    static var installedApps: [TerminalApp] {
        allCases.filter { $0.isInstalled }
    }
}
