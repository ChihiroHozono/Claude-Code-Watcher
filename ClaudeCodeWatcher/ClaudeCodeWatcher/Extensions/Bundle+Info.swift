import Foundation

/// Bundle拡張
/// アプリ情報へのアクセスを提供
extension Bundle {

    // MARK: - App Information

    /// アプリ名
    var appName: String {
        infoDictionary?["CFBundleDisplayName"] as? String
            ?? infoDictionary?["CFBundleName"] as? String
            ?? "Claude Code Watcher"
    }

    /// アプリバージョン
    var appVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    /// ビルド番号
    var buildNumber: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    /// バージョン文字列（バージョン + ビルド番号）
    var versionString: String {
        "\(appVersion) (\(buildNumber))"
    }

    /// バンドルID
    var appBundleIdentifier: String {
        bundleIdentifier ?? "com.example.ClaudeCodeWatcher"
    }

    // MARK: - Copyright

    /// 著作権表示
    var copyright: String {
        infoDictionary?["NSHumanReadableCopyright"] as? String ?? ""
    }

    // MARK: - Minimum System Version

    /// 最小システムバージョン
    var minimumOSVersion: String {
        infoDictionary?["LSMinimumSystemVersion"] as? String ?? "13.0"
    }
}
