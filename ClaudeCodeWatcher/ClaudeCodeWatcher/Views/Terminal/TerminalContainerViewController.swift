import AppKit
import SwiftTerm

/// 複数セッションのターミナルビューを一元管理するViewController（シングルトン）
/// SwiftUIのビューライフサイクルから独立してターミナルを保持
/// セッション切り替え時にターミナルの状態（履歴、出力）を維持する
class TerminalContainerViewController: NSViewController {

    // MARK: - Singleton

    /// 共有インスタンス（アプリ全体で1つ）
    static let shared = TerminalContainerViewController()

    // MARK: - Properties

    /// セッションIDをキーとしたターミナルビューのキャッシュ
    private var terminalViews: [UUID: DroppableTerminalView] = [:]

    /// 現在表示中のセッションID
    private var currentSessionId: UUID?

    // MARK: - Initialization

    /// シングルトン用のprivate初期化
    private override init(nibName nibNameOrNil: NSNib.Name?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)

        // フォントスケール変更の通知を監視
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(fontScaleDidChange),
            name: .fontScaleDidChange,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func loadView() {
        self.view = NSView()
        self.view.wantsLayer = true
    }

    // MARK: - Public Methods

    /// 指定されたセッションのターミナルを表示
    /// - Parameter session: 表示するセッション
    func showTerminal(for session: Session) {
        // 現在のセッションと同じ場合は何もしない
        if currentSessionId == session.id {
            return
        }

        // 現在のターミナルを非表示
        if let currentId = currentSessionId, let currentView = terminalViews[currentId] {
            currentView.isHidden = true
        }

        // 既存のターミナルがあれば再利用、なければ新規作成
        let terminalView: DroppableTerminalView
        if let existing = terminalViews[session.id] {
            terminalView = existing
        } else {
            terminalView = createTerminalView(for: session)
            terminalViews[session.id] = terminalView
            view.addSubview(terminalView)
            setupConstraints(for: terminalView)
        }

        terminalView.isHidden = false
        currentSessionId = session.id
    }

    /// セッションが削除された時のクリーンアップ
    /// - Parameter sessionId: 削除するセッションのID
    func removeTerminal(for sessionId: UUID) {
        if let terminalView = terminalViews.removeValue(forKey: sessionId) {
            terminalView.removeFromSuperview()
        }
        if currentSessionId == sessionId {
            currentSessionId = nil
        }
    }

    /// すべてのターミナルをクリーンアップ
    func removeAllTerminals() {
        for (_, terminalView) in terminalViews {
            terminalView.removeFromSuperview()
        }
        terminalViews.removeAll()
        currentSessionId = nil
    }

    // MARK: - Font Scale

    /// フォントスケール変更時に全ターミナルのフォントを更新
    @objc private func fontScaleDidChange() {
        updateAllTerminalFonts()
    }

    /// 全ターミナルのフォントを更新
    func updateAllTerminalFonts() {
        let fontScale = UserDefaults.standard.double(forKey: Constants.UserDefaultsKeys.fontScale)
        let scale = fontScale > 0 ? fontScale : Constants.DefaultValues.fontScale
        let font = ScaledFontHelper.terminalFont(scale: scale)

        for (_, terminalView) in terminalViews {
            terminalView.font = font
        }
    }

    // MARK: - Private Methods

    /// 新しいターミナルビューを作成
    /// - Parameter session: 対象のセッション
    /// - Returns: 作成されたターミナルビュー
    private func createTerminalView(for session: Session) -> DroppableTerminalView {
        let terminal = DroppableTerminalView(frame: .zero)

        // フォント設定（スケール適用）
        let fontScale = UserDefaults.standard.double(forKey: Constants.UserDefaultsKeys.fontScale)
        let scale = fontScale > 0 ? fontScale : Constants.DefaultValues.fontScale
        let font = ScaledFontHelper.terminalFont(scale: scale)
        terminal.font = font

        // ターミナルのサイズ設定
        terminal.getTerminal().resize(
            cols: Constants.EmbeddedTerminal.terminalColumns,
            rows: Constants.EmbeddedTerminal.terminalRows
        )

        // シェルを起動
        startShell(terminal: terminal, workingDirectory: session.workingDirectory)

        return terminal
    }

    /// シェルプロセスを起動
    /// - Parameters:
    ///   - terminal: ターミナルビュー
    ///   - workingDirectory: 作業ディレクトリ
    private func startShell(terminal: LocalProcessTerminalView, workingDirectory: String) {
        var environment = Foundation.ProcessInfo.processInfo.environment
        environment["TERM"] = "xterm-256color"
        environment["LANG"] = "ja_JP.UTF-8"

        terminal.startProcess(
            executable: Constants.EmbeddedTerminal.shellPath,
            args: ["-l"], // ログインシェルとして起動
            environment: environment.map { "\($0.key)=\($0.value)" },
            execName: "zsh"
        )

        // 作業ディレクトリに移動
        terminal.send(txt: "cd \"\(workingDirectory)\"\n")
    }

    /// Auto Layout制約を設定
    /// - Parameter terminalView: 制約を設定するターミナルビュー
    private func setupConstraints(for terminalView: DroppableTerminalView) {
        terminalView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            terminalView.topAnchor.constraint(equalTo: view.topAnchor),
            terminalView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            terminalView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            terminalView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
}
