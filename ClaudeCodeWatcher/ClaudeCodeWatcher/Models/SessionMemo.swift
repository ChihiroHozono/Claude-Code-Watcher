import Foundation

/// セッションのラベル種別
enum SessionLabel: String, Codable, CaseIterable, Identifiable {

    /// バグ修正
    case bugFix

    /// 新機能
    case newFeature

    /// リファクタリング
    case refactoring

    /// ドキュメント
    case documentation

    /// テスト
    case testing

    /// その他
    case other

    // MARK: - Identifiable

    var id: String { rawValue }

    // MARK: - Display

    /// 表示名（日本語）
    var displayName: String {
        switch self {
        case .bugFix:
            return "バグ修正"
        case .newFeature:
            return "新機能"
        case .refactoring:
            return "リファクタリング"
        case .documentation:
            return "ドキュメント"
        case .testing:
            return "テスト"
        case .other:
            return "その他"
        }
    }

    /// 表示名（英語）
    var displayNameEnglish: String {
        switch self {
        case .bugFix:
            return "Bug Fix"
        case .newFeature:
            return "New Feature"
        case .refactoring:
            return "Refactoring"
        case .documentation:
            return "Documentation"
        case .testing:
            return "Testing"
        case .other:
            return "Other"
        }
    }

    /// アイコン（SFシンボル名）
    var iconName: String {
        switch self {
        case .bugFix:
            return "ladybug"
        case .newFeature:
            return "sparkles"
        case .refactoring:
            return "arrow.triangle.2.circlepath"
        case .documentation:
            return "doc.text"
        case .testing:
            return "checkmark.circle"
        case .other:
            return "tag"
        }
    }
}

/// セッションに付加するメモ/ラベルを表す構造体
/// パスをキーとしてメモテキストとラベル種別を保持
struct SessionMemo: Codable, Equatable {

    // MARK: - Properties

    /// 作業ディレクトリのパス（キーとして使用）
    let path: String

    /// メモテキスト
    var memoText: String

    /// ラベル種別（オプション）
    var label: SessionLabel?

    /// 作成日時
    let createdAt: Date

    /// 更新日時
    var updatedAt: Date

    // MARK: - Initialization

    /// イニシャライザ
    /// - Parameters:
    ///   - path: 作業ディレクトリのパス
    ///   - memoText: メモテキスト
    ///   - label: ラベル種別
    init(
        path: String,
        memoText: String = "",
        label: SessionLabel? = nil
    ) {
        self.path = path
        self.memoText = memoText
        self.label = label
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    // MARK: - Methods

    /// メモテキストを更新
    /// - Parameter newText: 新しいメモテキスト
    /// - Returns: 更新されたSessionMemo
    func withUpdatedText(_ newText: String) -> SessionMemo {
        var updated = self
        updated.memoText = newText
        updated.updatedAt = Date()
        return updated
    }

    /// ラベルを更新
    /// - Parameter newLabel: 新しいラベル
    /// - Returns: 更新されたSessionMemo
    func withUpdatedLabel(_ newLabel: SessionLabel?) -> SessionMemo {
        var updated = self
        updated.label = newLabel
        updated.updatedAt = Date()
        return updated
    }

    /// メモが空かどうか
    var isEmpty: Bool {
        memoText.isEmpty && label == nil
    }
}
