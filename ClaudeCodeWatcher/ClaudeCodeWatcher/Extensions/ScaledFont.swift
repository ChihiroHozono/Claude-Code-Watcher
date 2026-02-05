import SwiftUI

// MARK: - Font Scale Environment Key

/// フォントスケールの環境キー
private struct FontScaleKey: EnvironmentKey {
    static let defaultValue: Double = Constants.DefaultValues.fontScale
}

extension EnvironmentValues {
    /// フォントスケール値（0.7〜1.5）
    var fontScale: Double {
        get { self[FontScaleKey.self] }
        set { self[FontScaleKey.self] = newValue }
    }
}

// MARK: - Scaled Font View Modifier

/// スケール適用済みフォントを設定するViewModifier
struct ScaledFontModifier: ViewModifier {
    @Environment(\.fontScale) private var fontScale

    let baseSize: CGFloat
    let weight: Font.Weight
    let design: Font.Design

    func body(content: Content) -> some View {
        content
            .font(.system(size: baseSize * fontScale, weight: weight, design: design))
    }
}

// MARK: - View Extension

extension View {
    /// スケール適用済みシステムフォントを設定
    /// - Parameters:
    ///   - size: ベースフォントサイズ
    ///   - weight: フォントウェイト（デフォルト: .regular）
    ///   - design: フォントデザイン（デフォルト: .default）
    /// - Returns: スケール適用済みフォントが設定されたView
    func scaledFont(
        size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default
    ) -> some View {
        modifier(ScaledFontModifier(baseSize: size, weight: weight, design: design))
    }
}

// MARK: - Scaled Font Helper

/// フォントスケールを適用したフォントサイズを計算するヘルパー
enum ScaledFontHelper {
    /// スケール適用後のフォントサイズを計算
    /// - Parameters:
    ///   - baseSize: ベースフォントサイズ
    ///   - scale: フォントスケール
    /// - Returns: スケール適用後のフォントサイズ
    static func scaledSize(_ baseSize: CGFloat, scale: Double) -> CGFloat {
        baseSize * scale
    }

    /// ターミナル用のスケール適用済みNSFontを作成
    /// - Parameter scale: フォントスケール
    /// - Returns: スケール適用済みのNSFont
    static func terminalFont(scale: Double) -> NSFont {
        let scaledSize = scaledSize(Constants.EmbeddedTerminal.fontSize, scale: scale)
        return NSFont(name: Constants.EmbeddedTerminal.fontName, size: scaledSize)
            ?? NSFont.monospacedSystemFont(ofSize: scaledSize, weight: .regular)
    }
}
