import SwiftUI
import SwiftTerm

/// SwiftTermのLocalProcessTerminalViewをSwiftUIで使用するためのNSViewRepresentableラッパー
struct SwiftTermWrapperView: NSViewRepresentable {

    // MARK: - Properties

    /// 作業ディレクトリ
    let workingDirectory: URL

    /// 起動時に実行するコマンド（オプション）
    let initialCommand: String?

    /// ターミナルビューへの参照を保持するためのBinding
    @Binding var terminalView: DroppableTerminalView?

    /// プロセス終了時のコールバック
    var onProcessExit: ((Int32) -> Void)?

    /// 埋め込みセッション（オプション）
    private weak var embeddedSession: EmbeddedTerminalSession?

    /// 既存のターミナルビュー（再利用用）
    var existingTerminalView: DroppableTerminalView?

    /// ターミナルビュー作成時のコールバック
    var onTerminalViewCreated: ((DroppableTerminalView) -> Void)?

    /// フォントスケール（環境値から取得）
    @Environment(\.fontScale) private var fontScale

    // MARK: - Initialization

    /// 標準イニシャライザ
    init(
        workingDirectory: URL,
        initialCommand: String? = nil,
        terminalView: Binding<DroppableTerminalView?>,
        onProcessExit: ((Int32) -> Void)? = nil
    ) {
        self.workingDirectory = workingDirectory
        self.initialCommand = initialCommand
        self._terminalView = terminalView
        self.onProcessExit = onProcessExit
        self.embeddedSession = nil
        self.existingTerminalView = nil
        self.onTerminalViewCreated = nil
    }

    /// ターミナル出力変更時のコールバック（最終行のテキストを通知）
    var onTerminalOutputChanged: ((String) -> Void)?

    /// EmbeddedTerminalSession用イニシャライザ
    /// - Parameters:
    ///   - session: 埋め込みターミナルセッション
    ///   - onTerminalOutputChanged: ターミナル出力変更時のコールバック（最終行テキスト）
    init(
        session: EmbeddedTerminalSession,
        onTerminalOutputChanged: ((String) -> Void)? = nil
    ) {
        self.workingDirectory = session.workingDirectory
        self.initialCommand = nil
        self._terminalView = .constant(nil)
        self.onProcessExit = nil
        self.embeddedSession = session
        // 既存のターミナルビューがあれば再利用（セッション切り替え時の状態維持）
        self.existingTerminalView = session.terminalView
        self.onTerminalViewCreated = nil
        self.onTerminalOutputChanged = onTerminalOutputChanged
    }

    /// 監視セッション用イニシャライザ（既存ビュー再利用対応）
    /// - Parameters:
    ///   - workingDirectory: 作業ディレクトリ
    ///   - initialCommand: 初期コマンド（オプション）
    ///   - existingTerminalView: 既存のターミナルビュー（再利用する場合）
    ///   - onTerminalViewCreated: ターミナルビュー作成時のコールバック
    ///   - onProcessExit: プロセス終了時のコールバック
    init(
        workingDirectory: URL,
        initialCommand: String? = nil,
        existingTerminalView: DroppableTerminalView?,
        onTerminalViewCreated: @escaping (DroppableTerminalView) -> Void,
        onProcessExit: ((Int32) -> Void)? = nil
    ) {
        self.workingDirectory = workingDirectory
        self.initialCommand = initialCommand
        self._terminalView = .constant(nil)
        self.existingTerminalView = existingTerminalView
        self.onTerminalViewCreated = onTerminalViewCreated
        self.onProcessExit = onProcessExit
        self.embeddedSession = nil
    }

    // MARK: - NSViewRepresentable

    func makeNSView(context: Context) -> DroppableTerminalView {
        // 埋め込みセッションの既存ビューがあれば再利用（セッション切り替え時）
        if let session = embeddedSession, let existing = session.terminalView {
            existing.processDelegate = context.coordinator
            existing.onTerminalOutputChanged = onTerminalOutputChanged
            context.coordinator.startOutputMonitoring(for: existing)
            return existing
        }

        // 既存のターミナルビューがあれば再利用
        if let existing = existingTerminalView {
            // デリゲートを再設定（Coordinatorを更新）
            existing.processDelegate = context.coordinator
            existing.onTerminalOutputChanged = onTerminalOutputChanged
            context.coordinator.startOutputMonitoring(for: existing)
            return existing
        }

        // 新規作成
        let terminal = DroppableTerminalView(frame: .zero)

        // フォント設定（スケール適用）
        let font = ScaledFontHelper.terminalFont(scale: fontScale)
        terminal.font = font

        // ターミナルのサイズ設定
        terminal.getTerminal().resize(
            cols: Constants.EmbeddedTerminal.terminalColumns,
            rows: Constants.EmbeddedTerminal.terminalRows
        )

        // デリゲート設定
        terminal.processDelegate = context.coordinator

        // ターミナル出力監視コールバックを設定
        terminal.onTerminalOutputChanged = onTerminalOutputChanged

        // シェルを起動
        startShell(terminal: terminal)

        // 参照を保持
        DispatchQueue.main.async {
            self.terminalView = terminal

            // ターミナルビュー作成コールバックを呼び出し
            self.onTerminalViewCreated?(terminal)

            // EmbeddedTerminalSessionにも参照を設定
            if let session = self.embeddedSession {
                session.terminalView = terminal
            }

            // 出力監視タイマーを開始
            context.coordinator.startOutputMonitoring(for: terminal)
        }

        return terminal
    }

    func updateNSView(_ nsView: DroppableTerminalView, context: Context) {
        // フォントスケール変更時にフォントを更新
        let newFont = ScaledFontHelper.terminalFont(scale: fontScale)
        if nsView.font != newFont {
            nsView.font = newFont
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onProcessExit: onProcessExit)
    }

    // MARK: - Private Methods

    /// シェルプロセスを起動
    private func startShell(terminal: DroppableTerminalView) {
        let shellPath = Constants.EmbeddedTerminal.shellPath
        let workingDir = workingDirectory.path

        // 環境変数を設定
        var environment = Foundation.ProcessInfo.processInfo.environment
        environment["TERM"] = "xterm-256color"
        environment["LANG"] = "ja_JP.UTF-8"

        // シェルを起動
        terminal.startProcess(
            executable: shellPath,
            args: ["-l"], // ログインシェルとして起動
            environment: environment.map { "\($0.key)=\($0.value)" },
            execName: "zsh"
        )

        // 作業ディレクトリに移動
        let cdCommand = "cd \"\(workingDir)\"\n"
        terminal.send(txt: cdCommand)

        // 初期コマンドがあれば実行
        if let command = initialCommand, !command.isEmpty {
            // 少し遅延させてからコマンドを実行
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                terminal.send(txt: "\(command)\n")
            }
        }
    }

    // MARK: - Coordinator

    /// プロセスイベントを処理するCoordinator
    class Coordinator: NSObject, LocalProcessTerminalViewDelegate {
        var onProcessExit: ((Int32) -> Void)?

        /// 出力監視用タイマー
        private var outputMonitorTimer: Timer?

        /// 監視対象のターミナルビュー
        private weak var monitoredTerminalView: DroppableTerminalView?

        /// 出力監視間隔（秒）
        private static let outputMonitorInterval: TimeInterval = 1.0

        init(onProcessExit: ((Int32) -> Void)?) {
            self.onProcessExit = onProcessExit
        }

        deinit {
            outputMonitorTimer?.invalidate()
        }

        /// ターミナル出力の定期監視を開始
        /// - Parameter terminal: 監視対象のターミナルビュー
        func startOutputMonitoring(for terminal: DroppableTerminalView) {
            // 既存のタイマーを停止
            outputMonitorTimer?.invalidate()
            monitoredTerminalView = terminal

            // 定期的にターミナル出力をチェック
            outputMonitorTimer = Timer.scheduledTimer(withTimeInterval: Self.outputMonitorInterval, repeats: true) { [weak self, weak terminal] _ in
                guard let terminal = terminal else {
                    self?.outputMonitorTimer?.invalidate()
                    return
                }
                terminal.notifyOutputChanged()
            }
        }

        func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {
            // サイズ変更時の処理
        }

        func setTerminalTitle(source: LocalProcessTerminalView, title: String) {
            // タイトル変更時にも出力チェックをトリガー
            if let terminal = source as? DroppableTerminalView {
                terminal.notifyOutputChanged()
            }
        }

        func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {
            // ディレクトリ変更時にも出力チェックをトリガー
            if let terminal = source as? DroppableTerminalView {
                terminal.notifyOutputChanged()
            }
        }

        func processTerminated(source: TerminalView, exitCode: Int32?) {
            // タイマーを停止
            outputMonitorTimer?.invalidate()

            if let exitCode = exitCode {
                onProcessExit?(exitCode)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    SwiftTermWrapperView(
        workingDirectory: URL(fileURLWithPath: NSHomeDirectory()),
        initialCommand: nil,
        terminalView: .constant(nil)
    )
    .frame(width: 320, height: 300)
}
