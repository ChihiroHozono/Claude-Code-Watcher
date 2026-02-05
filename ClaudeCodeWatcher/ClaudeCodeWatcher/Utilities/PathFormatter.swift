import Foundation

/// パス文字列のフォーマットユーティリティ
/// ホームディレクトリ置換、パス短縮、プロジェクト名抽出を提供
enum PathFormatter {

    // MARK: - Public Methods

    /// ホームディレクトリを「~」に置換
    /// - Parameter path: 元のパス
    /// - Returns: ホームディレクトリが置換されたパス
    static func replaceHomeDirectory(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }

    /// パスを短縮表示
    /// - Parameters:
    ///   - path: 元のパス
    ///   - maxLength: 最大文字数
    /// - Returns: 短縮されたパス
    static func shortenPath(_ path: String, maxLength: Int = 40) -> String {
        // まずホームディレクトリを置換
        let shortPath = replaceHomeDirectory(path)

        // 最大文字数以下ならそのまま返す
        guard shortPath.count > maxLength else {
            return shortPath
        }

        // パスを分割
        let components = shortPath.components(separatedBy: "/")

        // コンポーネントが少ない場合は末尾を省略
        guard components.count > 2 else {
            return String(shortPath.prefix(maxLength - 3)) + "..."
        }

        // 最初と最後のコンポーネントを保持し、中間を省略
        let first = components.first ?? ""
        let last = components.last ?? ""

        // 最初と最後を結合して長さを確認
        let minPath = first + "/.../" + last
        if minPath.count <= maxLength {
            return minPath
        }

        // それでも長い場合は最後のコンポーネントを短縮
        let availableLength = maxLength - first.count - 5 // "/.../" の分
        if availableLength > 3 {
            return first + "/.../" + String(last.prefix(availableLength - 3)) + "..."
        }

        // 最終手段として単純に切り詰め
        return String(shortPath.prefix(maxLength - 3)) + "..."
    }

    /// パスからプロジェクト名を抽出
    /// - Parameter path: パス
    /// - Returns: プロジェクト名（最後のディレクトリ名）
    static func extractProjectName(_ path: String) -> String {
        let url = URL(fileURLWithPath: path)
        return url.lastPathComponent
    }

    /// パスを整形（ホームディレクトリ置換 + 短縮）
    /// - Parameters:
    ///   - path: 元のパス
    ///   - maxLength: 最大文字数
    /// - Returns: 整形されたパス
    static func formatPath(_ path: String, maxLength: Int = 40) -> String {
        shortenPath(path, maxLength: maxLength)
    }

    /// パスが有効かどうかを確認
    /// - Parameter path: パス
    /// - Returns: ディレクトリが存在する場合はtrue
    static func isValidDirectory(_ path: String) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    /// パスを展開（~をホームディレクトリに展開）
    /// - Parameter path: 元のパス
    /// - Returns: 展開されたパス
    static func expandPath(_ path: String) -> String {
        if path.hasPrefix("~") {
            return NSHomeDirectory() + path.dropFirst()
        }
        return path
    }

    // MARK: - Claude Code Path Utilities

    /// パスをClaude Codeのエスケープ形式に変換
    /// 例: /Users/foo → -Users-foo
    /// - Parameter path: 元のパス
    /// - Returns: エスケープされたパス
    static func toClaudeEscapedPath(_ path: String) -> String {
        // 先頭の/を-に置換し、残りの/も-に置換
        path.replacingOccurrences(of: "/", with: "-")
    }

    /// 作業ディレクトリからClaude Codeのセッションインデックスパスを取得
    /// - Parameter workingDirectory: 作業ディレクトリのパス
    /// - Returns: sessions-index.jsonの絶対パス
    static func claudeSessionIndexPath(for workingDirectory: String) -> String {
        let escapedPath = toClaudeEscapedPath(workingDirectory)
        let baseDir = expandPath("~/.claude/projects")
        return "\(baseDir)/\(escapedPath)/sessions-index.json"
    }

    /// 作業ディレクトリからClaude Codeのプロジェクトディレクトリパスを取得
    /// - Parameter workingDirectory: 作業ディレクトリのパス
    /// - Returns: プロジェクトディレクトリの絶対パス
    static func claudeProjectDirectory(for workingDirectory: String) -> String {
        let escapedPath = toClaudeEscapedPath(workingDirectory)
        let baseDir = expandPath("~/.claude/projects")
        return "\(baseDir)/\(escapedPath)"
    }
}
