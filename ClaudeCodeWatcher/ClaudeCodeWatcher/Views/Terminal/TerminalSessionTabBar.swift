import SwiftUI

/// ターミナルセッションを切り替えるためのタブバー
struct TerminalSessionTabBar: View {

    // MARK: - Properties

    /// セッション一覧
    let sessions: [EmbeddedTerminalSession]

    /// アクティブなセッション
    let activeSession: EmbeddedTerminalSession?

    /// 新規セッション作成が可能か
    let canCreateNew: Bool

    /// セッション選択時のコールバック
    let onSelect: (EmbeddedTerminalSession) -> Void

    /// セッション閉じる時のコールバック
    let onClose: (EmbeddedTerminalSession) -> Void

    /// 新規セッション作成時のコールバック
    let onNewSession: () -> Void

    // MARK: - Body

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                // 新規セッションボタン
                if canCreateNew {
                    newSessionButton
                }

                // セッションタブ
                ForEach(sessions) { session in
                    SessionTab(
                        session: session,
                        isActive: session == activeSession,
                        onSelect: { onSelect(session) },
                        onClose: { onClose(session) }
                    )
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 4)
        }
        .frame(height: Constants.EmbeddedTerminal.tabBarHeight)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    // MARK: - Subviews

    /// 新規セッション作成ボタン
    private var newSessionButton: some View {
        Button(action: onNewSession) {
            Image(systemName: "plus")
                .scaledFont(size: 12, weight: .medium)
                .foregroundColor(.secondary)
                .frame(width: 24, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(nsColor: .controlBackgroundColor))
                )
        }
        .buttonStyle(.plain)
        .help("新規ターミナルセッション")
    }
}

/// 個別のセッションタブ
struct SessionTab: View {

    // MARK: - Properties

    @ObservedObject var session: EmbeddedTerminalSession

    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void

    @State private var isHovering = false

    // MARK: - Body

    var body: some View {
        HStack(spacing: 4) {
            // 状態インジケーター
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)

            // セッション名
            Text(session.name)
                .scaledFont(size: 11)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 80)

            // 閉じるボタン（ホバー時またはアクティブ時に表示）
            if isHovering || isActive {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .scaledFont(size: 8, weight: .bold)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .frame(width: 14, height: 14)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(isActive ? Color.accentColor.opacity(0.2) : (isHovering ? Color.secondary.opacity(0.1) : Color.clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(isActive ? Color.accentColor.opacity(0.5) : Color.clear, lineWidth: 1)
        )
        .onTapGesture {
            onSelect()
        }
        .onHover { hovering in
            isHovering = hovering
        }
    }

    // MARK: - Computed Properties

    /// 状態に応じた色
    private var statusColor: Color {
        switch session.state {
        case .starting:
            return Constants.StatusColors.waiting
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
}

// MARK: - Preview

#Preview {
    VStack {
        // セッションがある場合
        TerminalSessionTabBar(
            sessions: [
                EmbeddedTerminalSession(workingDirectory: URL(fileURLWithPath: "/Users/test/project1")),
                EmbeddedTerminalSession(workingDirectory: URL(fileURLWithPath: "/Users/test/project2"))
            ],
            activeSession: nil,
            canCreateNew: true,
            onSelect: { _ in },
            onClose: { _ in },
            onNewSession: {}
        )

        // セッションがない場合
        TerminalSessionTabBar(
            sessions: [],
            activeSession: nil,
            canCreateNew: true,
            onSelect: { _ in },
            onClose: { _ in },
            onNewSession: {}
        )
    }
    .frame(width: 320)
}
