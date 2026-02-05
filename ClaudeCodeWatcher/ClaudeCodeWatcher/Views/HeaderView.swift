import SwiftUI

/// ポップオーバーヘッダーView
/// アプリタイトル、更新ボタン、設定ボタンを配置
struct HeaderView: View {

    // MARK: - Properties

    /// 更新ボタンのアクション
    let onRefresh: () -> Void

    /// 設定ボタンのアクション
    let onSettings: () -> Void

    // MARK: - Body

    var body: some View {
        HStack {
            // アプリタイトル
            Text("Claude Code Watcher")
                .font(.headline)
                .fontWeight(.semibold)

            Spacer()

            // 更新ボタン
            Button(action: onRefresh) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .help("更新")

            // 設定ボタン
            Button(action: {
                onSettings()
            }) {
                Image(systemName: "gearshape")
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .help("設定")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

// MARK: - Preview

#Preview {
    HeaderView(
        onRefresh: { print("Refresh") },
        onSettings: { print("Settings") }
    )
    .frame(width: 320)
}
