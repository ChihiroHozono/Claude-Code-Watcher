import SwiftUI

/// 選択されたセッションのターミナルを表示するView
/// セッションの作業ディレクトリで埋め込みターミナルを起動する
struct SelectedSessionTerminalView: View {

    // MARK: - Properties

    /// 対象のセッション
    var session: Session

    /// ターミナルセッションマネージャー
    @ObservedObject var terminalManager: TerminalSessionManager

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // セッション情報ヘッダー
            headerView

            Divider()

            // 埋め込みターミナル
            terminalContent
        }
    }

    // MARK: - Header View

    /// セッション情報ヘッダー
    private var headerView: some View {
        HStack(spacing: 12) {
            // 状態インジケーター
            Circle()
                .fill(session.state.color)
                .frame(width: 10, height: 10)

            // プロジェクト名
            Text(session.projectName)
                .font(.system(size: 14, weight: .semibold))

            // パス
            Text(session.shortPath)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer()

            // 状態バッジ
            statusBadge

            // 外部ターミナルで開くボタン
            Button {
                openInExternalTerminal()
            } label: {
                Image(systemName: "arrow.up.forward.square")
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .help("外部ターミナルで開く")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(SwiftUI.Color(NSColor.controlBackgroundColor))
    }

    /// 状態テキスト
    private var statusText: String {
        switch session.state {
        case .running:
            return "実行中"
        case .waiting:
            return "入力待ち"
        case .idle:
            return "完了"
        case .terminated:
            return "終了"
        }
    }

    /// 状態の色
    private var statusColor: SwiftUI.Color {
        switch session.state {
        case .running:
            return .orange
        case .waiting:
            return .blue
        case .idle:
            return .green
        case .terminated:
            return .gray
        }
    }

    /// 状態バッジ
    private var statusBadge: some View {
        Text(statusText)
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(statusColor)
            .cornerRadius(4)
    }

    // MARK: - Terminal Content

    /// ターミナルコンテンツ
    /// 外部アプリのセッションの場合は情報表示、それ以外は埋め込みターミナルを表示
    private var terminalContent: some View {
        Group {
            if session.terminalApp != nil {
                // 外部アプリのセッション: 情報表示のみ
                externalAppInfoView
            } else {
                // 埋め込みターミナル
                TerminalContainerView(session: session)
            }
        }
    }

    /// 外部アプリ情報表示
    private var externalAppInfoView: some View {
        VStack(spacing: 16) {
            Image(systemName: "arrow.up.forward.app")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("\(session.terminalApp?.displayName ?? "外部アプリ")で開いています")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("セッションをクリックすると\n外部アプリにフォーカスが移動します")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SwiftUI.Color(NSColor.textBackgroundColor))
    }

    // MARK: - Actions

    /// 外部ターミナルで開く
    private func openInExternalTerminal() {
        TerminalIntegrationService.shared.activateTerminal(for: session)
    }
}

// MARK: - Preview

#Preview {
    let session = Session(
        processInfo: ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            cpuUsage: 5.0,
            memoryUsage: 100.0
        ),
        workingDirectory: NSHomeDirectory(),
        state: .idle
    )

    SelectedSessionTerminalView(
        session: session,
        terminalManager: TerminalSessionManager()
    )
    .frame(width: 600, height: 400)
}
