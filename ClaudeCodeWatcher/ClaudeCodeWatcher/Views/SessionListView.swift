import SwiftUI

/// セッション一覧を表示するListView
/// スクロール可能でピン留めセッションを上部に固定表示
struct SessionListView: View {

    // MARK: - Properties

    /// 表示するセッションの配列
    let sessions: [Session]

    /// 選択中のセッション
    @Binding var selectedSession: Session?

    /// ピン留めトグルのアクション
    let onTogglePin: (Session) -> Void

    /// メモ更新のアクション
    let onUpdateMemo: (Session, String) -> Void

    // MARK: - Body

    var body: some View {
        if sessions.isEmpty {
            emptyStateView
        } else {
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(sessions) { session in
                        SessionCardView(
                            session: session,
                            isSelected: selectedSession?.id == session.id,
                            onSelect: { selectedSession = session },
                            onTogglePin: { onTogglePin(session) },
                            onUpdateMemo: { memo in onUpdateMemo(session, memo) }
                        )
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "terminal")
                .font(.system(size: 40))
                .foregroundColor(.secondary)

            Text("セッションが見つかりません")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("Claude Codeを起動すると\nここにセッションが表示されます")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Preview

#Preview {
    let sessions = [
        Session(
            processInfo: ProcessInfo(pid: 1, processName: "claude", parentPid: 0),
            workingDirectory: "/Users/user/Projects/project1",
            state: .running,
            isPinned: true
        ),
        Session(
            processInfo: ProcessInfo(pid: 2, processName: "claude", parentPid: 0),
            workingDirectory: "/Users/user/Projects/project2",
            state: .waiting
        ),
        Session(
            processInfo: ProcessInfo(pid: 3, processName: "claude", parentPid: 0),
            workingDirectory: "/Users/user/Projects/project3",
            state: .idle
        )
    ]

    SessionListView(
        sessions: sessions,
        selectedSession: .constant(nil),
        onTogglePin: { _ in },
        onUpdateMemo: { _, _ in }
    )
    .frame(width: 320, height: 300)
}

#Preview("Empty State") {
    SessionListView(
        sessions: [],
        selectedSession: .constant(nil),
        onTogglePin: { _ in },
        onUpdateMemo: { _, _ in }
    )
    .frame(width: 320, height: 300)
}
