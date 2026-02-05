import SwiftUI

/// TerminalContainerViewControllerをSwiftUIで使用するためのラッパー
/// NSViewControllerRepresentableを使用してSwiftUIのビューライフサイクルから独立させる
struct TerminalContainerView: NSViewControllerRepresentable {

    // MARK: - Properties

    /// 表示するセッション
    let session: Session

    // MARK: - NSViewControllerRepresentable

    func makeNSViewController(context: Context) -> TerminalContainerViewController {
        // シングルトンを返す（毎回同じインスタンス）
        return TerminalContainerViewController.shared
    }

    func updateNSViewController(_ controller: TerminalContainerViewController, context: Context) {
        // セッションが変更されたらターミナルを切り替え
        controller.showTerminal(for: session)
    }
}
