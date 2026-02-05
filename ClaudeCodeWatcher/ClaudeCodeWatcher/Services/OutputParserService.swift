import Foundation

/// 出力解析サービス
/// Claude Codeの出力を解析してエラーやステータスを検出
enum OutputParserService {

    // MARK: - Error Patterns

    /// エラーパターン
    private static let errorPatterns: [String] = [
        "error:",
        "Error:",
        "ERROR:",
        "failed:",
        "Failed:",
        "FAILED:",
        "exception:",
        "Exception:",
        "EXCEPTION:",
        "fatal:",
        "Fatal:",
        "FATAL:",
        "panic:",
        "Panic:",
        "PANIC:"
    ]

    /// 警告パターン
    private static let warningPatterns: [String] = [
        "warning:",
        "Warning:",
        "WARNING:",
        "warn:",
        "Warn:",
        "WARN:"
    ]

    /// 成功パターン
    private static let successPatterns: [String] = [
        "success",
        "Success",
        "SUCCESS",
        "completed",
        "Completed",
        "COMPLETED",
        "done",
        "Done",
        "DONE",
        "finished",
        "Finished",
        "FINISHED"
    ]

    // MARK: - Public Methods

    /// 出力をパースして指定行数に制限
    /// - Parameters:
    ///   - output: 元の出力
    ///   - maxLines: 最大行数
    /// - Returns: 制限された出力
    static func parseOutput(_ output: String, maxLines: Int) -> String {
        let lines = output.components(separatedBy: .newlines)

        // 最後のmaxLines行を取得
        let lastLines = lines.suffix(maxLines)

        return lastLines.joined(separator: "\n")
    }

    /// 出力からエラーを検出
    /// - Parameter output: 解析する出力
    /// - Returns: 検出されたエラーメッセージ（なければnil）
    static func detectError(_ output: String) -> String? {
        let lines = output.components(separatedBy: .newlines)

        for line in lines.reversed() {
            for pattern in errorPatterns {
                if line.contains(pattern) {
                    return extractErrorMessage(from: line, pattern: pattern)
                }
            }
        }

        return nil
    }

    /// 出力から警告を検出
    /// - Parameter output: 解析する出力
    /// - Returns: 検出された警告メッセージの配列
    static func detectWarnings(_ output: String) -> [String] {
        var warnings: [String] = []
        let lines = output.components(separatedBy: .newlines)

        for line in lines {
            for pattern in warningPatterns {
                if line.contains(pattern) {
                    if let message = extractErrorMessage(from: line, pattern: pattern) {
                        warnings.append(message)
                    }
                }
            }
        }

        return warnings
    }

    /// 出力が成功を示しているかを判定
    /// - Parameter output: 解析する出力
    /// - Returns: 成功を示しているかどうか
    static func isSuccess(_ output: String) -> Bool {
        let lastLines = output.components(separatedBy: .newlines).suffix(5)
        let recentOutput = lastLines.joined(separator: " ").lowercased()

        return successPatterns.contains { pattern in
            recentOutput.contains(pattern.lowercased())
        }
    }

    /// 出力から進捗を抽出（パーセンテージ）
    /// - Parameter output: 解析する出力
    /// - Returns: 進捗率（0-100）、検出できなければnil
    static func extractProgress(_ output: String) -> Int? {
        let lines = output.components(separatedBy: .newlines)

        // 最後の数行から進捗を探す
        for line in lines.suffix(5).reversed() {
            // パターン: "50%", "50 %", "(50%)", "[50%]"
            let pattern = #"(\d{1,3})\s*%"#
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(
                in: line,
                range: NSRange(line.startIndex..., in: line)
               ) {
                if let range = Range(match.range(at: 1), in: line),
                   let progress = Int(line[range]) {
                    return min(100, max(0, progress))
                }
            }
        }

        return nil
    }

    /// 出力をクリーンアップ（ANSIエスケープシーケンスを除去）
    /// - Parameter output: 元の出力
    /// - Returns: クリーンアップされた出力
    static func cleanOutput(_ output: String) -> String {
        // ANSIエスケープシーケンスを除去
        let ansiPattern = #"\x1B\[[0-9;]*[A-Za-z]"#
        var cleaned = output

        if let regex = try? NSRegularExpression(pattern: ansiPattern) {
            cleaned = regex.stringByReplacingMatches(
                in: cleaned,
                range: NSRange(cleaned.startIndex..., in: cleaned),
                withTemplate: ""
            )
        }

        // 制御文字を除去
        cleaned = cleaned.components(separatedBy: .controlCharacters).joined()

        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 出力から最新のステータスメッセージを抽出
    /// - Parameter output: 解析する出力
    /// - Returns: 最新のステータスメッセージ
    static func extractLatestStatus(_ output: String) -> String? {
        let lines = output.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        return lines.last
    }

    // MARK: - Private Methods

    /// エラーメッセージを抽出
    private static func extractErrorMessage(from line: String, pattern: String) -> String? {
        guard let range = line.range(of: pattern) else { return nil }

        let message = String(line[range.upperBound...])
            .trimmingCharacters(in: .whitespaces)

        return message.isEmpty ? line : message
    }
}
