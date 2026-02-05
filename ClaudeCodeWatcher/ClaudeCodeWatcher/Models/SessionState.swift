import SwiftUI

/// セッションの状態を表すenum
/// running, waiting, idle, terminatedの4状態を定義
enum SessionState: String, Codable, CaseIterable {

    /// 実行中（Claude Codeがアクティブに処理中）
    case running

    /// 入力待ち（ユーザーの入力を待っている状態）
    case waiting

    /// 待機中（アイドル状態）
    case idle

    /// 終了済み
    case terminated

    // MARK: - Display Properties

    /// 状態に対応する表示色
    var color: Color {
        switch self {
        case .running:
            return Constants.StatusColors.running
        case .waiting:
            return Constants.StatusColors.waiting
        case .idle:
            return Constants.StatusColors.idle
        case .terminated:
            return Constants.StatusColors.terminated
        }
    }

    /// 状態に対応するSFシンボルアイコン名
    var iconName: String {
        switch self {
        case .running:
            return "circle.fill"
        case .waiting:
            return "circle.fill"
        case .idle:
            return "circle.fill"
        case .terminated:
            return "circle"
        }
    }

    /// 状態に対応する表示テキスト（日本語）
    var displayText: String {
        switch self {
        case .running:
            return "実行中"
        case .waiting:
            return "入力待ち"
        case .idle:
            return "待機中"
        case .terminated:
            return "終了"
        }
    }

    /// 状態に対応する表示テキスト（英語）
    var displayTextEnglish: String {
        switch self {
        case .running:
            return "Running"
        case .waiting:
            return "Waiting"
        case .idle:
            return "Idle"
        case .terminated:
            return "Terminated"
        }
    }

    /// 点滅アニメーションが必要かどうか
    var shouldBlink: Bool {
        self == .waiting
    }
}
