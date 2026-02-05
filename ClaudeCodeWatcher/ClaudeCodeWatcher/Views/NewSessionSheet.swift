import SwiftUI

/// 新規セッション作成のモーダルシート
/// NSOpenPanelでディレクトリ選択、最近使ったディレクトリのリスト表示
struct NewSessionSheet: View {

    // MARK: - Properties

    /// シート表示状態
    @Binding var isPresented: Bool

    /// ディレクトリ選択時のコールバック
    let onDirectorySelected: (URL) -> Void

    /// 最近使ったディレクトリ
    @State private var recentDirectories: [URL] = []

    /// ホバー中のディレクトリ
    @State private var hoveredDirectory: URL?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // ヘッダー
            headerView
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)

            Divider()

            // フォルダ選択ボタン
            folderSelectButton
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

            Divider()

            // 最近使ったフォルダリスト
            recentDirectoriesSection
                .frame(minHeight: 150, maxHeight: 300)

            Divider()

            // フッター（キャンセルボタン）
            footerView
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
        }
        .frame(width: 400)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            loadRecentDirectories()
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "terminal")
                .font(.system(size: 32))
                .foregroundColor(.claudeBrand)

            Text("新しいセッションを開始")
                .font(.headline)
        }
    }

    // MARK: - Folder Select Button

    private var folderSelectButton: some View {
        Button(action: selectFolder) {
            HStack(spacing: 12) {
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 18))
                    .foregroundColor(.accentColor)

                Text("フォルダを選択...")
                    .font(.system(size: 14, weight: .medium))

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Recent Directories Section

    private var recentDirectoriesSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            // セクションヘッダー
            HStack {
                Text("最近使ったフォルダ")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)

                Spacer()

                if !recentDirectories.isEmpty {
                    Button(action: clearRecentDirectories) {
                        Text("クリア")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)

            if recentDirectories.isEmpty {
                // 空状態
                emptyRecentView
            } else {
                // リスト表示
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(recentDirectories, id: \.path) { directory in
                            recentDirectoryRow(directory)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                }
            }
        }
    }

    /// 最近使ったディレクトリの行
    private func recentDirectoryRow(_ directory: URL) -> some View {
        Button(action: { selectDirectory(directory) }) {
            HStack(spacing: 12) {
                Image(systemName: "folder")
                    .font(.system(size: 16))
                    .foregroundColor(.blue)

                VStack(alignment: .leading, spacing: 2) {
                    Text(directory.lastPathComponent)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)

                    Text(formatPath(directory))
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(hoveredDirectory == directory ? Color.gray.opacity(0.15) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered in
            hoveredDirectory = isHovered ? directory : nil
        }
    }

    /// 空状態表示
    private var emptyRecentView: some View {
        VStack(spacing: 8) {
            Image(systemName: "clock")
                .font(.system(size: 24))
                .foregroundColor(.secondary.opacity(0.5))

            Text("履歴がありません")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 32)
    }

    // MARK: - Footer View

    private var footerView: some View {
        HStack {
            Spacer()

            Button("キャンセル") {
                isPresented = false
            }
            .keyboardShortcut(.escape, modifiers: [])
        }
    }

    // MARK: - Actions

    /// フォルダ選択ダイアログを開く
    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.message = "セッションを開始するフォルダを選択してください"
        panel.prompt = "選択"

        if panel.runModal() == .OK, let url = panel.url {
            selectDirectory(url)
        }
    }

    /// ディレクトリを選択して処理
    private func selectDirectory(_ url: URL) {
        isPresented = false
        onDirectorySelected(url)
    }

    /// 最近使ったディレクトリをロード
    private func loadRecentDirectories() {
        recentDirectories = RecentDirectoriesService.shared.getRecent()
    }

    /// 最近使ったディレクトリをクリア
    private func clearRecentDirectories() {
        RecentDirectoriesService.shared.clear()
        recentDirectories = []
    }

    // MARK: - Helpers

    /// パスをフォーマット（ホームディレクトリを~に置換）
    private func formatPath(_ url: URL) -> String {
        let path = url.path
        if path.hasPrefix(NSHomeDirectory()) {
            return "~" + path.dropFirst(NSHomeDirectory().count)
        }
        return path
    }
}

// MARK: - Preview

#Preview {
    NewSessionSheet(
        isPresented: .constant(true),
        onDirectorySelected: { url in
            print("Selected: \(url)")
        }
    )
}
