import SwiftUI

/// ショートカット設定タブView
/// グローバルホットキーの設定を提供
struct ShortcutSettingsView: View {

    // MARK: - Properties

    @State private var shortcutText = "⌘⇧C"

    // MARK: - Body

    var body: some View {
        Form {
            Section("グローバルショートカット") {
                HStack {
                    Text("ポップオーバーを開く")

                    Spacer()

                    // TODO: MASShortcutViewをラップしたShortcutRecorderViewに置き換え
                    Text(shortcutText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(6)
                        .font(.system(size: 13, design: .monospaced))
                }
            }

            Section {
                Text("ショートカットキーを押すと、どこからでもポップオーバーを表示できます。")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("ポップオーバー内ショートカット") {
                VStack(alignment: .leading, spacing: 8) {
                    shortcutRow("⌘1〜9", description: "セッションにジャンプ")
                    shortcutRow("⌘O", description: "ターミナルで開く")
                    shortcutRow("⌘⇧O", description: "Finderで開く")
                    shortcutRow("⌘C", description: "パスをコピー")
                    shortcutRow("⌘P", description: "ピン留め/解除")
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: - Private Views

    private func shortcutRow(_ shortcut: String, description: String) -> some View {
        HStack {
            Text(shortcut)
                .font(.system(size: 12, design: .monospaced))
                .frame(width: 60, alignment: .leading)

            Text(description)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Preview

#Preview {
    ShortcutSettingsView()
        .frame(width: 400, height: 300)
}
