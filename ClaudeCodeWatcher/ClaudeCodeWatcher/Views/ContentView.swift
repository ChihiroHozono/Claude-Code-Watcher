import SwiftUI
import os.log

/// デバッグ用ロガー
private let restoreLogger = Logger(subsystem: "com.chihiro.ClaudeCodeWatcher", category: "SessionRestore")

/// メインウィンドウのコンテンツView
/// 左右スプリットビュー: 左側にセッションリスト、右側に選択セッションのターミナル
struct ContentView: View {

    // MARK: - Properties

    @ObservedObject var viewModel: SessionListViewModel
    @StateObject private var terminalManager = TerminalSessionManager()

    /// 選択中のセッション（監視セッション）
    @State private var selectedSession: Session?

    /// 選択中の埋め込みセッション
    @State private var selectedEmbeddedSession: EmbeddedTerminalSession?

    /// 新規セッションシート表示フラグ
    @State private var showNewSessionSheet = false

    /// 折りたたまれているディレクトリのセット
    @State private var collapsedDirectories: Set<String> = []

    /// セッション復元済みフラグ
    @State private var hasRestoredSession = false

    /// セッション復元試行回数
    @State private var restoreAttemptCount = 0

    /// StorageService
    private let storageService = StorageService()

    // MARK: - Computed Properties

    /// 合計セッション数（監視セッション + 埋め込みセッション）
    private var totalSessionCount: Int {
        viewModel.totalSessionCount + terminalManager.sessions.count
    }

    /// 統合グルーピング：SessionとEmbeddedTerminalSessionをディレクトリ別にグループ化
    /// - Returns: (ディレクトリパス, Claudeセッション配列, ターミナルセッション配列) のタプル配列（ディレクトリ名でソート）
    private var unifiedGroupedSessions: [(directory: String, claudeSessions: [Session], terminalSessions: [EmbeddedTerminalSession])] {
        let sessions = viewModel.filteredSessions
        let embeddedSessions = terminalManager.sessions

        var claudeGroups: [String: [Session]] = [:]
        var terminalGroups: [String: [EmbeddedTerminalSession]] = [:]

        // Claudeセッションをグループ化
        for session in sessions {
            let dir = session.workingDirectory
            claudeGroups[dir, default: []].append(session)
        }

        // 内蔵ターミナルセッションをグループ化（URL.pathでString化）
        for embeddedSession in embeddedSessions {
            let dir = embeddedSession.workingDirectory.path
            terminalGroups[dir, default: []].append(embeddedSession)
        }

        // 全ディレクトリを統合
        var allDirectories = Set(claudeGroups.keys)
        allDirectories.formUnion(terminalGroups.keys)

        return allDirectories
            .map { dir in
                (
                    directory: dir,
                    claudeSessions: claudeGroups[dir] ?? [],
                    terminalSessions: terminalGroups[dir] ?? []
                )
            }
            .sorted { ($0.directory as NSString).lastPathComponent < ($1.directory as NSString).lastPathComponent }
    }

    // MARK: - Body

    var body: some View {
        HSplitView {
            // 左側: セッションリスト
            sessionsContent
                .frame(minWidth: 300, idealWidth: 350, maxWidth: 400)

            // 右側: ターミナルパネル
            terminalPanel
                .frame(minWidth: 400)
        }
        .frame(minWidth: 750, minHeight: 500)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            viewModel.startMonitoring()
        }
        .onReceive(viewModel.$allSessions) { _ in
            // セッションリストが更新されたら、初回のみ選択を復元
            restoreLastSelectedSessionIfNeeded()
        }
        .onReceive(terminalManager.$sessions) { _ in
            // 埋め込みセッションリストが更新されたら、初回のみ選択を復元
            restoreLastSelectedSessionIfNeeded()
        }
        .onReceive(viewModel.$lastUpdated) { _ in
            // 監視セッションの更新タイミングで埋め込みセッションのサマリーも更新
            terminalManager.refreshSummaries()
        }
        .onDisappear {
            viewModel.stopMonitoring()
        }
        .sheet(isPresented: $showNewSessionSheet) {
            NewSessionSheet(isPresented: $showNewSessionSheet) { url in
                createNewEmbeddedSession(directory: url)
            }
        }
    }

    // MARK: - Sessions Content

    /// セッションリスト（左パネル）
    private var sessionsContent: some View {
        VStack(spacing: 0) {
            // ヘッダー
            headerView

            Divider()

            // システムリソース表示
            SystemResourceView(
                cpuUsage: viewModel.systemCpuUsage,
                memoryUsage: viewModel.systemMemoryUsage
            )

            Divider()

            // フィルタータブ
            FilterTabView(selection: $viewModel.filter)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

            Divider()

            // 統合セッションリスト
            integratedSessionListView

            Divider()

            // フッター
            footerView
        }
    }

    // MARK: - Integrated Session List

    /// 監視セッションと埋め込みセッションを統合したリスト
    private var integratedSessionListView: some View {
        let groups = unifiedGroupedSessions

        return Group {
            if groups.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(groups, id: \.directory) { group in
                            DirectorySessionGroup(
                                directory: group.directory,
                                claudeSessions: group.claudeSessions,
                                terminalSessions: group.terminalSessions,
                                isCollapsed: collapsedDirectories.contains(group.directory),
                                selectedSessionId: selectedSession?.id,
                                selectedEmbeddedSessionId: selectedEmbeddedSession?.id,
                                onToggleCollapse: {
                                    toggleDirectoryCollapse(group.directory)
                                },
                                onSelectSession: { session in
                                    selectMonitoredSession(session)
                                },
                                onSelectEmbeddedSession: { embeddedSession in
                                    selectEmbeddedSession(embeddedSession)
                                },
                                onTogglePin: { session in
                                    viewModel.togglePin(session: session)
                                },
                                onUpdateMemo: { session, memo in
                                    viewModel.updateMemo(session: session, memo: memo)
                                },
                                onCloseEmbeddedSession: { embeddedSession in
                                    closeEmbeddedSession(embeddedSession)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
            }
        }
    }

    /// ディレクトリの折りたたみ状態を切り替え
    private func toggleDirectoryCollapse(_ directory: String) {
        if collapsedDirectories.contains(directory) {
            collapsedDirectories.remove(directory)
        } else {
            collapsedDirectories.insert(directory)
        }
    }

    /// 空状態表示
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "terminal")
                .scaledFont(size: 40)
                .foregroundColor(.secondary)

            Text("セッションが見つかりません")
                .scaledFont(size: 16, weight: .semibold)
                .foregroundColor(.secondary)

            Text("Claude Codeを起動するか\n「+」ボタンで新しいセッションを作成してください")
                .scaledFont(size: 12)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    // MARK: - Terminal Panel

    /// ターミナルパネル（右パネル）
    /// TerminalContainerViewを使用してセッション切り替え時の状態を維持
    private var terminalPanel: some View {
        Group {
            if let embeddedSession = selectedEmbeddedSession {
                // 埋め込みセッションのターミナル表示
                EmbeddedTerminalPanel(
                    session: embeddedSession,
                    terminalManager: terminalManager
                )
            } else if let session = selectedSession {
                // 監視セッションのターミナル表示
                SelectedSessionTerminalView(
                    session: session,
                    terminalManager: terminalManager
                )
            } else {
                // 未選択時のプレースホルダー
                VStack(spacing: 16) {
                    Image(systemName: "terminal")
                        .scaledFont(size: 48)
                        .foregroundColor(.secondary)
                    Text("セッションを選択してください")
                        .scaledFont(size: 16, weight: .semibold)
                        .foregroundColor(.secondary)
                    Text("左側のリストからセッションを選択すると\nターミナルが表示されます")
                        .scaledFont(size: 12)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    Button(action: { showNewSessionSheet = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                            Text("新しいセッションを開始")
                        }
                        .scaledFont(size: 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(NSColor.textBackgroundColor))
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // アプリタイトル
            HStack(spacing: 8) {
                Image(systemName: "terminal")
                    .scaledFont(size: 18, weight: .semibold)
                    .foregroundColor(.claudeBrand)

                Text("Claude Code Watcher")
                    .scaledFont(size: 16, weight: .semibold)
            }

            Spacer()

            // アクションボタン
            HStack(spacing: 12) {
                // 新規セッションボタン
                Button(action: { showNewSessionSheet = true }) {
                    Image(systemName: "plus")
                        .scaledFont(size: 14, weight: .medium)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("新しいセッションを開始")

                // 更新ボタン
                Button(action: { viewModel.refresh() }) {
                    Image(systemName: "arrow.clockwise")
                        .scaledFont(size: 14)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("更新")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Footer View

    /// アプリバージョン
    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "v\(version)(\(build))"
    }

    private var footerView: some View {
        HStack {
            // セッション数
            Text("\(totalSessionCount) sessions")
                .scaledFont(size: 11)
                .foregroundColor(.secondary)

            Spacer()

            // 最終更新時刻 + バージョン
            Text("Updated: \(formattedLastUpdated) | \(appVersion)")
                .scaledFont(size: 11)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Computed Properties

    private var formattedLastUpdated: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: viewModel.lastUpdated)
    }

    // MARK: - Actions

    /// 新しい埋め込みセッションを作成
    private func createNewEmbeddedSession(directory: URL) {
        // 最近使ったディレクトリに追加
        RecentDirectoriesService.shared.add(directory)

        // セッションを作成（autoStartClaude: false でシェルのみ起動）
        if let session = terminalManager.createSession(
            directory: directory,
            autoStartClaude: false
        ) {
            // 作成したセッションを選択
            selectEmbeddedSession(session)
        }
    }

    /// 監視セッションを選択
    private func selectMonitoredSession(_ session: Session) {
        selectedSession = session
        selectedEmbeddedSession = nil
        // 外部ターミナルウィンドウにフォーカス移動
        TerminalIntegrationService.shared.activateTerminal(for: session)
        // 選択を永続化
        storageService.saveLastSelectedSession(workingDirectory: session.workingDirectory, isEmbedded: false)
    }

    /// 埋め込みセッションを選択
    private func selectEmbeddedSession(_ session: EmbeddedTerminalSession) {
        selectedEmbeddedSession = session
        selectedSession = nil
        terminalManager.activateSession(session)
        // 選択を永続化
        storageService.saveLastSelectedSession(workingDirectory: session.workingDirectory.path, isEmbedded: true)
    }

    /// 埋め込みセッションを閉じる
    private func closeEmbeddedSession(_ session: EmbeddedTerminalSession) {
        let wasSelected = selectedEmbeddedSession?.id == session.id
        terminalManager.closeSession(session)

        // 選択中のセッションを閉じた場合、選択をクリア
        if wasSelected {
            selectedEmbeddedSession = terminalManager.sessions.first
        }
    }

    // MARK: - Session Restoration

    /// 前回選択していたセッションを復元（初回のみ）
    private func restoreLastSelectedSessionIfNeeded() {
        // デバッグログ
        restoreLogger.debug("=== restoreLastSelectedSessionIfNeeded called ===")
        restoreLogger.debug("hasRestoredSession: \(self.hasRestoredSession)")

        // 既に復元済みの場合はスキップ
        guard !hasRestoredSession else {
            restoreLogger.debug("Already restored, skipping")
            return
        }

        // 既に選択がある場合は復元不要
        if selectedSession != nil || selectedEmbeddedSession != nil {
            restoreLogger.debug("Session already selected, marking as restored")
            hasRestoredSession = true
            return
        }

        // 保存された選択情報を取得
        guard let lastSelected = storageService.loadLastSelectedSession() else {
            // 保存された情報がない場合は復元完了とみなす
            restoreLogger.debug("No saved session info found")
            hasRestoredSession = true
            return
        }

        restoreLogger.info("lastSelected.workingDirectory: \(lastSelected.workingDirectory, privacy: .public)")
        restoreLogger.info("lastSelected.isEmbedded: \(lastSelected.isEmbedded)")
        restoreLogger.info("viewModel.allSessions.count: \(self.viewModel.allSessions.count)")

        // 監視セッションの workingDirectory 一覧を出力
        for (index, session) in viewModel.allSessions.enumerated() {
            restoreLogger.info("allSessions[\(index)].workingDirectory: \(session.workingDirectory, privacy: .public)")
        }

        // 監視セッションリストが空の場合はまだ待機（スキャン中）
        // ただし埋め込みセッションの場合は監視セッションを待たない
        if viewModel.allSessions.isEmpty && !lastSelected.isEmbedded {
            restoreLogger.debug("Waiting for sessions to load...")
            return
        }

        // 復元を試みる
        var restored = false

        if lastSelected.isEmbedded {
            // 埋め込みセッションから検索（起動ごとに再作成されるため、通常は見つからない）
            restoreLogger.debug("Searching in embedded sessions...")
            if let session = terminalManager.sessions.first(where: {
                $0.workingDirectory.path == lastSelected.workingDirectory
            }) {
                restoreLogger.info("Found matching embedded session!")
                selectedEmbeddedSession = session
                terminalManager.activateSession(session)
                restored = true
            }
        }

        // 埋め込みセッションが見つからない場合、または監視セッションとして保存されていた場合
        if !restored {
            restoreLogger.debug("Searching in monitored sessions...")
            if let session = viewModel.allSessions.first(where: {
                $0.workingDirectory == lastSelected.workingDirectory
            }) {
                restoreLogger.info("Found matching monitored session! Setting selectedSession")
                selectedSession = session
                restored = true
            } else {
                restoreLogger.warning("No matching session found in allSessions")
            }
        }

        restoreLogger.info("restored: \(restored)")
        restoreLogger.info("restoreAttemptCount: \(self.restoreAttemptCount)")

        if restored {
            // 復元成功
            restoreLogger.info("Session restored successfully!")
            hasRestoredSession = true
        } else if !viewModel.allSessions.isEmpty {
            // セッションリストがあるが見つからない場合
            restoreAttemptCount += 1
            // 最大10回まで試行（セッションがまだ読み込み中の可能性があるため）
            if restoreAttemptCount >= 10 {
                restoreLogger.warning("Max restore attempts reached, giving up")
                hasRestoredSession = true
            } else {
                restoreLogger.debug("Session not found yet, will retry (attempt \(self.restoreAttemptCount)/10)")
            }
        }
    }
}

// MARK: - Embedded Terminal Panel

/// 埋め込みセッション用のターミナルパネル
private struct EmbeddedTerminalPanel: View {

    @ObservedObject var session: EmbeddedTerminalSession
    @ObservedObject var terminalManager: TerminalSessionManager

    var body: some View {
        VStack(spacing: 0) {
            // ヘッダー
            HStack {
                Image(systemName: "terminal")
                    .scaledFont(size: 14)
                    .foregroundColor(.purple)

                Text(session.name)
                    .scaledFont(size: 14, weight: .semibold)

                Text("- \(session.shortPath)")
                    .scaledFont(size: 12)
                    .foregroundColor(.secondary)

                Spacer()

                // 状態表示
                Text(session.state.displayName)
                    .scaledFont(size: 11)
                    .foregroundColor(.secondary)

                // 外部ターミナルで開くボタン
                Menu {
                    ForEach(TerminalApp.installedApps) { app in
                        Button(action: {
                            openInExternalTerminal(app)
                        }) {
                            Text("\(app.displayName)で開く")
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.forward.square")
                        .scaledFont(size: 14)
                }
                .menuStyle(.borderlessButton)
                .help("外部ターミナルで開く")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // ターミナルビュー
            // .id()でセッション切り替え時にビューを再作成
            SwiftTermWrapperView(
                session: session,
                onTerminalOutputChanged: { [weak session] lastLine in
                    guard let session = session else { return }
                    Task { @MainActor in
                        terminalManager.handleTerminalOutput(for: session, lastLine: lastLine)
                    }
                }
            )
                .id(session.id)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(NSColor.textBackgroundColor))
    }

    // MARK: - Private Methods

    /// 外部ターミナルアプリで開く
    /// - Parameter app: 開くターミナルアプリ
    private func openInExternalTerminal(_ app: TerminalApp) {
        TerminalIntegrationService.shared.openNewTerminalTab(
            app: app,
            path: session.workingDirectory.path
        )
    }
}

// MARK: - Directory Session Group

/// ディレクトリ別にグループ化されたセッション表示
/// 同一ディレクトリに複数セッションがある場合は折りたたみ可能なセクションとして表示
/// ClaudeセッションとEmbeddedTerminalSessionの両方を統合表示
private struct DirectorySessionGroup: View {

    // MARK: - Properties

    let directory: String
    let claudeSessions: [Session]
    let terminalSessions: [EmbeddedTerminalSession]
    let isCollapsed: Bool
    let selectedSessionId: UUID?
    let selectedEmbeddedSessionId: UUID?
    let onToggleCollapse: () -> Void
    let onSelectSession: (Session) -> Void
    let onSelectEmbeddedSession: (EmbeddedTerminalSession) -> Void
    let onTogglePin: (Session) -> Void
    let onUpdateMemo: (Session, String) -> Void
    let onCloseEmbeddedSession: (EmbeddedTerminalSession) -> Void

    // MARK: - Computed Properties

    /// ディレクトリ名（最後のコンポーネント）
    private var directoryName: String {
        (directory as NSString).lastPathComponent
    }

    /// 短縮パス表示
    private var shortPath: String {
        let home = NSHomeDirectory()
        if directory.hasPrefix(home) {
            return "~" + directory.dropFirst(home.count)
        }
        return directory
    }

    /// 合計セッション数
    private var totalCount: Int {
        claudeSessions.count + terminalSessions.count
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // セクションヘッダー（常に表示）
            sectionHeader

            // セッションリスト（折りたたまれていない場合のみ表示）
            if !isCollapsed {
                // 内蔵ターミナルセッションを先に表示
                ForEach(terminalSessions) { embeddedSession in
                    EmbeddedSessionCardView(
                        session: embeddedSession,
                        isSelected: selectedEmbeddedSessionId == embeddedSession.id,
                        onSelect: { onSelectEmbeddedSession(embeddedSession) },
                        onClose: { onCloseEmbeddedSession(embeddedSession) }
                    )
                    .padding(.leading, 12)
                }

                // Claudeセッション
                ForEach(claudeSessions) { session in
                    SessionCardView(
                        session: session,
                        isSelected: selectedSessionId == session.id,
                        onSelect: {
                            onSelectSession(session)
                        },
                        onTogglePin: {
                            onTogglePin(session)
                        },
                        onUpdateMemo: { memo in
                            onUpdateMemo(session, memo)
                        },
                        isCompact: true
                    )
                    .padding(.leading, 12)
                }
            }
        }
    }

    // MARK: - Section Header

    /// セクションヘッダー（折りたたみ可能）
    private var sectionHeader: some View {
        Button(action: onToggleCollapse) {
            HStack(spacing: 6) {
                // 折りたたみインジケーター
                Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                    .scaledFont(size: 10, weight: .semibold)
                    .foregroundColor(.secondary)
                    .frame(width: 12)

                // フォルダアイコン
                Image(systemName: "folder.fill")
                    .scaledFont(size: 12)
                    .foregroundColor(.claudeBrand)

                // ディレクトリ名
                Text(directoryName)
                    .scaledFont(size: 12, weight: .semibold)
                    .foregroundColor(.primary)

                // セッション数バッジ（合計数を表示）
                Text("\(totalCount)")
                    .scaledFont(size: 10, weight: .medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.claudeBrand.opacity(0.8))
                    .clipShape(Capsule())

                Spacer()

                // パス表示（折りたたまれている場合）
                if isCollapsed {
                    Text(shortPath)
                        .scaledFont(size: 10)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
        .padding(.bottom, 2)
    }
}

// MARK: - Preview

#Preview {
    ContentView(viewModel: SessionListViewModel())
        .frame(width: 800, height: 600)
}
