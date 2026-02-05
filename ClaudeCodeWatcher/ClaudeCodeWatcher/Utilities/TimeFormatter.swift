import Foundation

/// 時間のフォーマットユーティリティ
/// 経過時間をHH:MM:SS形式に変換
enum TimeFormatter {

    // MARK: - Public Methods

    /// 経過時間をHH:MM:SS形式にフォーマット
    /// - Parameter seconds: 経過時間（秒）
    /// - Returns: フォーマットされた文字列（例: "01:23:45"）
    static func formatElapsedTime(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(max(seconds, 0))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60

        return String(format: "%02d:%02d:%02d", hours, minutes, secs)
    }

    /// 経過時間を短い形式にフォーマット
    /// - Parameter seconds: 経過時間（秒）
    /// - Returns: フォーマットされた文字列（例: "1h 23m" または "45m 30s"）
    static func formatElapsedTimeShort(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(max(seconds, 0))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else if minutes > 0 {
            return "\(minutes)m \(secs)s"
        } else {
            return "\(secs)s"
        }
    }

    /// 経過時間を人間が読みやすい形式にフォーマット
    /// - Parameter seconds: 経過時間（秒）
    /// - Returns: フォーマットされた文字列（例: "1時間23分" または "45分30秒"）
    static func formatElapsedTimeHuman(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(max(seconds, 0))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60

        if hours > 0 {
            return "\(hours)時間\(minutes)分"
        } else if minutes > 0 {
            return "\(minutes)分\(secs)秒"
        } else {
            return "\(secs)秒"
        }
    }

    /// 日時を時刻のみの形式にフォーマット
    /// - Parameter date: 日時
    /// - Returns: フォーマットされた文字列（例: "12:34:56"）
    static func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    /// 日時を日付と時刻の形式にフォーマット
    /// - Parameter date: 日時
    /// - Returns: フォーマットされた文字列（例: "2025/02/02 12:34:56"）
    static func formatDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd HH:mm:ss"
        return formatter.string(from: date)
    }

    /// 現在時刻からの経過時間を計算してフォーマット
    /// - Parameter since: 開始時刻
    /// - Returns: フォーマットされた経過時間
    static func elapsedSince(_ since: Date) -> String {
        let elapsed = Date().timeIntervalSince(since)
        return formatElapsedTime(elapsed)
    }
}
