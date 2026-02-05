import SwiftUI

/// メインポップオーバーのタブ種別
enum MainPopoverTab: String, CaseIterable {
    case sessions = "sessions"
    case terminal = "terminal"

    var title: String {
        switch self {
        case .sessions:
            return "Sessions"
        case .terminal:
            return "Terminal"
        }
    }

    var icon: String {
        switch self {
        case .sessions:
            return "list.bullet"
        case .terminal:
            return "terminal"
        }
    }
}

/// メインポップオーバーのルートView
/// ヘッダー、タブ切り替え、コンテンツを組み合わせる
struct MainPopoverView: View {

    // MARK: - Properties

    @ObservedObject var viewModel: SessionListViewModel
    @StateObject private var terminalManager = TerminalSessionManager()

    /// 現在選択中のタブ
    @State private var selectedTab: MainPopoverTab = .sessions

    /// 選択中のセッション（ポップオーバーでは使用しないがAPIとして必要）
    @State private var selectedSession: Session?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // ヘッダー
            HeaderView(
                onRefresh: { viewModel.refresh() },
                onSettings: { openSettings() }
            )

            Divider()

            // タブ切り替え
            MainTabSelector(selectedTab: $selectedTab)

            Divider()

            // タブに応じたコンテンツ
            switch selectedTab {
            case .sessions:
                sessionsContent
            case .terminal:
                terminalContent
            }
        }
        .frame(width: Constants.Dimensions.popoverWidth)
        .frame(maxHeight: Constants.Dimensions.popoverMaxHeight)
        .background(VisualEffectView())
    }

    // MARK: - Content Views

    /// Sessionsタブのコンテンツ
    private var sessionsContent: some View {
        VStack(spacing: 0) {
            // システムリソース表示
            SystemResourceView(
                cpuUsage: viewModel.systemCpuUsage,
                memoryUsage: viewModel.systemMemoryUsage
            )

            Divider()

            // フィルタータブ
            FilterTabView(selection: $viewModel.filter)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

            Divider()

            // セッションリスト
            SessionListView(
                sessions: viewModel.filteredSessions,
                selectedSession: $selectedSession,
                onTogglePin: { session in
                    viewModel.togglePin(session: session)
                },
                onUpdateMemo: { session, memo in
                    viewModel.updateMemo(session: session, memo: memo)
                }
            )

            Divider()

            // フッター
            FooterView(
                sessionCount: viewModel.totalSessionCount,
                lastUpdated: viewModel.lastUpdated
            )
        }
    }

    /// Terminalタブのコンテンツ
    private var terminalContent: some View {
        TerminalContentView(sessionManager: terminalManager)
    }

    // MARK: - Private Methods

    private func openSettings() {
        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.showSettingsWindow(nil)
        }
    }
}

/// メインタブセレクター
struct MainTabSelector: View {

    @Binding var selectedTab: MainPopoverTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainPopoverTab.allCases, id: \.self) { tab in
                TabButton(
                    tab: tab,
                    isSelected: selectedTab == tab,
                    action: { selectedTab = tab }
                )
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

/// タブボタン
struct TabButton: View {

    let tab: MainPopoverTab
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 11))
                Text(tab.title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
            }
            .foregroundColor(isSelected ? .accentColor : .secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}

/// macOSのVisualEffectViewをSwiftUIで使用するためのラッパー
struct VisualEffectView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active
        view.material = .popover
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

// MARK: - Preview

#Preview {
    MainPopoverView(viewModel: SessionListViewModel())
}
