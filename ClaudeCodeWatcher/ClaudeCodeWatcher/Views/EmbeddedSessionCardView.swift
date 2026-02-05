import SwiftUI

/// 埋め込みターミナルセッション用のカードView
/// SessionCardViewと同様のデザインで「ターミナル」アイコンで区別
struct EmbeddedSessionCardView: View {

    // MARK: - Properties

    /// 表示するセッション
    @ObservedObject var session: EmbeddedTerminalSession

    /// 選択されているかどうか
    let isSelected: Bool

    /// 選択時のコールバック
    let onSelect: () -> Void

    /// 閉じるボタンのコールバック
    let onClose: () -> Void

    /// ホバー状態
    @State private var isHovered = false

    // MARK: - Computed Properties

    /// 背景色
    private var backgroundColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.15)
        } else if session.recentlyCompleted {
            return Color.green.opacity(0.15)
        } else if session.state == .running {
            return Color.orange.opacity(0.08)
        } else if isHovered {
            return Color.gray.opacity(0.1)
        }
        return Color.clear
    }

    /// ボーダー色
    private var borderColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.5)
        } else if session.recentlyCompleted {
            return Color.green.opacity(0.5)
        } else if session.state == .running {
            return Color.orange.opacity(0.3)
        }
        return Color.clear
    }

    /// 状態の色
    private var stateColor: Color {
        switch session.state {
        case .starting:
            return Color.orange
        case .running:
            return Constants.StatusColors.running
        case .waiting:
            return Constants.StatusColors.waiting
        case .completed:
            return Constants.StatusColors.idle
        case .terminated:
            return Constants.StatusColors.terminated
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 上部: 状態インジケーターとバッジ
            HStack(alignment: .center, spacing: 8) {
                // 状態インジケーター
                Circle()
                    .fill(stateColor)
                    .frame(width: 10, height: 10)

                Spacer()

                // ターミナルバッジ
                terminalBadge

                // 状態バッジ
                statusBadge

                // 閉じるボタン（ホバー時のみ表示）
                if isHovered {
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .scaledFont(size: 14)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("セッションを閉じる")
                }
            }

            // サマリー表示（Claude Codeが起動中または完了した場合のみ）
            if let summary = session.summary, !summary.isEmpty,
               session.state == .running || session.state == .completed {
                sessionSummaryView(summary: summary)
            }

            // メモ表示（存在する場合）
            if let memo = session.memo, !memo.isEmpty {
                Text(memo)
                    .scaledFont(size: 11)
                    .foregroundColor(.secondary)
                    .italic()
                    .lineLimit(1)
            }

            // 起動中の場合
            if session.state == .starting {
                HStack(spacing: 6) {
                    ProgressView()
                        .scaleEffect(0.6)
                        .frame(width: 14, height: 14)

                    Text("シェルを起動中...")
                        .scaledFont(size: 11)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(borderColor, lineWidth: isSelected ? 2 : 1)
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onSelect()
        }
        .contextMenu {
            // 外部ターミナルで開く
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
            Button(action: {
                TerminalIntegrationService.shared.openInFinder(path: session.workingDirectory.path)
            }) {
                Label("Finderで開く", systemImage: "folder")
            }

            // パスをコピー
            Button(action: {
                TerminalIntegrationService.shared.copyPathToClipboard(path: session.workingDirectory.path)
            }) {
                Label("パスをコピー", systemImage: "doc.on.doc")
            }

            Divider()

            // セッションを閉じる
            Button(role: .destructive, action: onClose) {
                Label("セッションを閉じる", systemImage: "xmark.circle")
            }
        }
    }

    // MARK: - Private Methods

    /// 外部ターミナルアプリで開く
    private func openInExternalTerminal(_ app: TerminalApp) {
        TerminalIntegrationService.shared.openNewTerminalTab(
            app: app,
            path: session.workingDirectory.path
        )
    }

    // MARK: - Subviews

    /// ターミナルバッジ
    private var terminalBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "terminal")
                .scaledFont(size: 9)

            Text("ターミナル")
                .scaledFont(size: 9, weight: .medium)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Color.purple)
        .cornerRadius(4)
    }

    /// 状態バッジ
    @ViewBuilder
    private var statusBadge: some View {
        if session.recentlyCompleted {
            // 完了バッジ（目立つ）
            Text("✓ 完了")
                .scaledFont(size: 11, weight: .bold)
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.green)
                .cornerRadius(4)
        } else if session.state == .running {
            // 実行中バッジ
            HStack(spacing: 4) {
                ProgressView()
                    .scaleEffect(0.5)
                    .frame(width: 12, height: 12)
                Text("実行中")
                    .scaledFont(size: 10)
            }
            .foregroundColor(.orange)
        }
        // 経過時間は表示しない
    }

    /// セッションサマリー表示
    private func sessionSummaryView(summary: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "text.bubble")
                .scaledFont(size: 10)
                .foregroundColor(.blue)

            Text(summary)
                .scaledFont(size: 11, weight: .medium)
                .foregroundColor(.primary.opacity(0.9))
                .lineLimit(2)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue.opacity(0.08))
        .cornerRadius(6)
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 16) {
        // 起動中
        EmbeddedSessionCardView(
            session: {
                let s = EmbeddedTerminalSession(
                    workingDirectory: URL(fileURLWithPath: "/Users/user/Projects/my-project")
                )
                s.state = .starting
                return s
            }(),
            isSelected: false,
            onSelect: {},
            onClose: {}
        )

        // 実行中（選択状態）
        EmbeddedSessionCardView(
            session: {
                let s = EmbeddedTerminalSession(
                    workingDirectory: URL(fileURLWithPath: "/Users/user/Projects/selected-project")
                )
                s.state = .running
                return s
            }(),
            isSelected: true,
            onSelect: {},
            onClose: {}
        )

        // 終了
        EmbeddedSessionCardView(
            session: {
                let s = EmbeddedTerminalSession(
                    workingDirectory: URL(fileURLWithPath: "/Users/user/Projects/ended-project")
                )
                s.state = .terminated
                return s
            }(),
            isSelected: false,
            onSelect: {},
            onClose: {}
        )
    }
    .frame(width: 350)
    .padding()
}
