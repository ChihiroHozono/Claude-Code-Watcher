import SwiftUI
import AppKit

/// SwiftUI Color拡張
/// アプリのテーマカラーを定義
extension Color {

    // MARK: - Status Colors

    /// Running状態の色（緑）
    static var statusRunning: Color {
        Constants.StatusColors.running
    }

    /// Waiting状態の色（黄）
    static var statusWaiting: Color {
        Constants.StatusColors.waiting
    }

    /// Idle状態の色（グレー）
    static var statusIdle: Color {
        Constants.StatusColors.idle
    }

    /// Terminated状態の色（グレー）
    static var statusTerminated: Color {
        Constants.StatusColors.terminated
    }

    // MARK: - Brand Colors

    /// Claudeブランドカラー
    static var claudeBrand: Color {
        Color(red: 0.851, green: 0.467, blue: 0.341)
    }

    /// Claudeブランドカラー（暗め）
    static var claudeBrandDark: Color {
        Color(red: 0.722, green: 0.353, blue: 0.239)
    }

    /// Claudeブランドカラー（明るめ）
    static var claudeBrandLight: Color {
        Color(red: 0.910, green: 0.584, blue: 0.459)
    }

    // MARK: - UI Colors

    /// カードの背景色
    static var cardBackground: Color {
        Color(NSColor.controlBackgroundColor.usingColorSpace(.deviceRGB) ?? .gray)
    }

    /// カードのホバー背景色
    static var cardHoverBackground: Color {
        Color.gray.opacity(0.1)
    }

    /// セパレーターの色
    static var separator: Color {
        Color(NSColor.separatorColor.usingColorSpace(.deviceRGB) ?? .gray)
    }

    /// セカンダリテキストの色
    static var secondaryText: Color {
        Color.secondary
    }

    /// ターシャリテキストの色
    static var tertiaryText: Color {
        Color.gray
    }

    /// HEXカラーコードから Color を初期化
    /// - Parameter hex: HEXカラーコード（#RRGGBB または RRGGBB）
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let r, g, b: UInt64
        switch hex.count {
        case 6: // RGB (24-bit)
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: 1
        )
    }
}
