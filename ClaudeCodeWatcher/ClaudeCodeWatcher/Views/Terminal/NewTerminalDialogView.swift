import SwiftUI

/// 新規ターミナルセッション作成ダイアログ
/// ディレクトリ選択とオプション設定を行う
struct NewTerminalDialogView: View {

    // MARK: - Properties

    /// ダイアログの表示状態
    @Binding var isPresented: Bool

    /// セッション作成時のコールバック
    let onCreate: (URL, String?, Bool) -> Void

    /// 選択されたディレクトリ
    @State private var selectedDirectory: URL?

    /// セッション名（オプション）
    @State private var sessionName: String = ""

    /// Claude Codeを自動起動するかどうか
    @State private var autoStartClaude: Bool = true

    /// ディレクトリピッカーの表示状態
    @State private var showDirectoryPicker = false

    /// 最近使用したディレクトリ
    @State private var recentDirectories: [URL] = []

    // MARK: - Body

    var body: some View {
        VStack(spacing: 16) {
            // ヘッダー
            HStack {
                Text("新規ターミナルセッション")
                    .font(.headline)
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            // ディレクトリ選択
            VStack(alignment: .leading, spacing: 8) {
                Text("作業ディレクトリ")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                HStack {
                    if let directory = selectedDirectory {
                        Text(directory.path)
                            .font(.system(size: 11, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Text("ディレクトリを選択...")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button("選択") {
                        showDirectoryPicker = true
                    }
                    .controlSize(.small)
                }
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(nsColor: .controlBackgroundColor))
                )
            }

            // セッション名（オプション）
            VStack(alignment: .leading, spacing: 8) {
                Text("セッション名（オプション）")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField("ディレクトリ名を使用", text: $sessionName)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 11))
            }

            // オプション
            VStack(alignment: .leading, spacing: 8) {
                Toggle("Claude Codeを自動起動", isOn: $autoStartClaude)
                    .font(.subheadline)
            }

            Spacer()

            // アクションボタン
            HStack {
                Button("キャンセル") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("作成") {
                    guard let directory = selectedDirectory else { return }
                    onCreate(
                        directory,
                        sessionName.isEmpty ? nil : sessionName,
                        autoStartClaude
                    )
                    isPresented = false
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedDirectory == nil)
            }
        }
        .padding()
        .frame(width: 300, height: 280)
        .fileImporter(
            isPresented: $showDirectoryPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            handleDirectorySelection(result)
        }
    }

    // MARK: - Methods

    /// ディレクトリ選択結果を処理
    private func handleDirectorySelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            selectedDirectory = urls.first
        case .failure:
            selectedDirectory = nil
        }
    }
}

// MARK: - Preview

#Preview {
    NewTerminalDialogView(
        isPresented: .constant(true),
        onCreate: { _, _, _ in }
    )
}
