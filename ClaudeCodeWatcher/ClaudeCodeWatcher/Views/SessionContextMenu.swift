import SwiftUI
import AppKit

/// セッションカードの右クリックメニュー
/// ターミナルで開く、Finderで開く、パスコピー、ピン留め、プロセス終了を提供
struct SessionContextMenu: View {

    // MARK: - Properties

    /// 対象のセッション
    let session: Session

    /// ピン留めトグルのアクション
    let onTogglePin: () -> Void

    /// メモ更新のアクション
    let onUpdateMemo: (String) -> Void

    /// プロセス終了のアクション
    var onKillProcess: (() -> Void)?

    // MARK: - Body

    var body: some View {
        Group {
            // 現在のターミナルで開く（既に開いているターミナルにフォーカス）
            Button {
                activateCurrentTerminal()
            } label: {
                if let terminalApp = session.terminalApp {
                    Label("\(terminalApp.displayName)で表示", systemImage: "terminal")
                } else {
                    Label("ターミナルで表示", systemImage: "terminal")
                }
            }
            .keyboardShortcut("o", modifiers: .command)

            // 外部ターミナルで開く（新しいタブ/ウィンドウで開く）
            Menu("外部ターミナルで開く") {
                ForEach(TerminalApp.installedApps) { app in
                    Button(action: {
                        openInExternalTerminal(app)
                    }) {
                        Text(app.displayName)
                    }
                }
            }

            Divider()

            // Finderで開く
            Button {
                openInFinder()
            } label: {
                Label("Finderで開く", systemImage: "folder")
            }
            .keyboardShortcut("o", modifiers: [.command, .shift])

            // パスをコピー
            Button {
                copyPathToClipboard()
            } label: {
                Label("パスをコピー", systemImage: "doc.on.doc")
            }
            .keyboardShortcut("c", modifiers: .command)

            Divider()

            // ピン留め/解除
            Button {
                onTogglePin()
            } label: {
                Label(
                    session.isPinned ? "ピン留めを解除" : "ピン留め",
                    systemImage: session.isPinned ? "pin.slash" : "pin"
                )
            }
            .keyboardShortcut("p", modifiers: .command)

            // メモを編集
            Button {
                editMemo()
            } label: {
                Label("メモを編集", systemImage: "pencil")
            }
            .keyboardShortcut("m", modifiers: .command)

            Divider()

            // プロセスを終了
            Button(role: .destructive) {
                killProcess()
            } label: {
                Label("プロセスを終了", systemImage: "xmark.circle")
            }
            .keyboardShortcut(.delete, modifiers: .command)
        }
    }

    // MARK: - Private Methods

    /// 現在のターミナルをアクティブにする（既に開いているセッションにフォーカス）
    private func activateCurrentTerminal() {
        TerminalIntegrationService.shared.activateTerminal(for: session)
    }

    /// 外部ターミナルアプリで開く（新しいタブ/ウィンドウで開く）
    private func openInExternalTerminal(_ app: TerminalApp) {
        TerminalIntegrationService.shared.openNewTerminalTab(
            app: app,
            path: session.workingDirectory
        )
    }

    /// Finderで開く
    private func openInFinder() {
        let url = URL(fileURLWithPath: session.workingDirectory)
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: url.path)
    }

    /// パスをクリップボードにコピー
    private func copyPathToClipboard() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(session.workingDirectory, forType: .string)
    }

    /// メモを編集
    private func editMemo() {
        // TODO: メモ編集ダイアログを表示
        // 現時点ではシンプルなアラートを表示
    }

    /// プロセスを終了
    private func killProcess() {
        let pid = session.processInfo.pid

        // 確認ダイアログを表示
        let alert = NSAlert()
        alert.messageText = "プロセスを終了しますか？"
        alert.informativeText = "Claude Code (PID: \(pid)) を終了します。\n保存されていない作業は失われる可能性があります。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "終了")
        alert.addButton(withTitle: "キャンセル")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            // プロセスを終了
            let result = kill(Int32(pid), SIGTERM)
            if result != 0 {
                // SIGTERMで終了できない場合はSIGKILLを試す
                kill(Int32(pid), SIGKILL)
            }

            // コールバックがあれば実行
            onKillProcess?()
        }
    }
}

// MARK: - Preview

#Preview {
    let session = Session(
        processInfo: ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234
        ),
        workingDirectory: "/Users/user/Projects/test",
        state: .running
    )

    Text("Right-click me")
        .padding()
        .contextMenu {
            SessionContextMenu(
                session: session,
                onTogglePin: {},
                onUpdateMemo: { _ in },
                onKillProcess: {}
            )
        }
}
