import SwiftUI
import SwiftTerm

/// ターミナルタブのルートView
/// 埋め込みターミナルセッションの表示と管理を行う
struct TerminalContentView: View {

    // MARK: - Properties

    @ObservedObject var sessionManager: TerminalSessionManager

    /// 新規ターミナルダイアログの表示状態
    @State private var showNewTerminalDialog = false

    /// ディレクトリ選択パネルの表示状態
    @State private var showDirectoryPicker = false

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            if sessionManager.hasSessions {
                // セッションタブバー
                TerminalSessionTabBar(
                    sessions: sessionManager.sessions,
                    activeSession: sessionManager.activeSession,
                    canCreateNew: sessionManager.canCreateNewSession,
                    onSelect: { session in
                        sessionManager.activateSession(session)
                    },
                    onClose: { session in
                        sessionManager.closeSession(session)
                    },
                    onNewSession: {
                        showDirectoryPicker = true
                    }
                )

                Divider()

                // アクティブセッションのターミナル表示
                if let activeSession = sessionManager.activeSession {
                    TerminalSessionView(session: activeSession)
                        .id(activeSession.id) // セッション変更時にビューを強制再作成
                } else {
                    emptyStateView
                }
            } else {
                // セッションがない場合の表示
                noSessionView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .controlBackgroundColor))
        .fileImporter(
            isPresented: $showDirectoryPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            handleDirectorySelection(result)
        }
        .alert("エラー", isPresented: .init(
            get: { sessionManager.errorMessage != nil },
            set: { if !$0 { sessionManager.clearError() } }
        )) {
            Button("OK") {
                sessionManager.clearError()
            }
        } message: {
            if let message = sessionManager.errorMessage {
                Text(message)
            }
        }
    }

    // MARK: - Subviews

    /// セッションがない場合のビュー
    private var noSessionView: some View {
        VStack(spacing: 16) {
            Image(systemName: "terminal")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("ターミナルセッションがありません")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("新しいセッションを作成して\nClaude Codeを起動できます")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button(action: {
                showDirectoryPicker = true
            }) {
                Label("新規セッション", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    /// アクティブセッションがない場合の空状態ビュー
    private var emptyStateView: some View {
        VStack {
            Text("セッションを選択してください")
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Methods

    /// ディレクトリ選択結果を処理
    private func handleDirectorySelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let directoryURL = urls.first else { return }

            // セキュリティスコープ付きリソースへのアクセスを開始
            if directoryURL.startAccessingSecurityScopedResource() {
                defer { directoryURL.stopAccessingSecurityScopedResource() }

                sessionManager.createSession(
                    directory: directoryURL,
                    autoStartClaude: true
                )
            }

        case .failure(let error):
            sessionManager.errorMessage = "ディレクトリの選択に失敗しました: \(error.localizedDescription)"
        }
    }
}

/// 個別のターミナルセッションを表示するビュー
struct TerminalSessionView: View {

    // MARK: - Properties

    @ObservedObject var session: EmbeddedTerminalSession

    @State private var terminalView: DroppableTerminalView?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // ターミナルビュー
            SwiftTermWrapperView(
                workingDirectory: session.workingDirectory,
                initialCommand: nil,
                terminalView: $terminalView,
                onProcessExit: { exitCode in
                    session.state = .terminated
                }
            )
            .onChange(of: terminalView) { newValue in
                session.terminalView = newValue
            }

            // ステータスバー
            HStack {
                // 状態表示
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)

                Text(session.state.displayName)
                    .font(.caption2)
                    .foregroundColor(.secondary)

                Spacer()

                // パス表示
                Text(session.shortPath)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(SwiftUI.Color(nsColor: .controlBackgroundColor))
        }
    }

    // MARK: - Computed Properties

    /// 状態に応じた色
    private var statusColor: SwiftUI.Color {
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
    TerminalContentView(sessionManager: TerminalSessionManager())
        .frame(width: 320, height: 400)
}
