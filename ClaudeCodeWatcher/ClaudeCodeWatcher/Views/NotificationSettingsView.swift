import SwiftUI

/// 通知設定タブView
/// 各種通知のON/OFFとサウンド設定を提供
struct NotificationSettingsView: View {

    // MARK: - Properties

    @ObservedObject var settings: UserSettings

    // MARK: - Body

    var body: some View {
        Form {
            // 通知タイプ
            Section("通知タイプ") {
                Toggle("入力待ち通知", isOn: $settings.notifyWaiting)

                Toggle("完了通知", isOn: $settings.notifyCompleted)

                Toggle("エラー通知", isOn: $settings.notifyError)
            }

            // サウンド
            Section("サウンド") {
                Toggle("通知サウンド", isOn: $settings.soundEnabled)
            }

            // 説明
            Section {
                Text("通知をクリックすると、対応するターミナルウィンドウに移動します。")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Preview

#Preview {
    NotificationSettingsView(settings: UserSettings())
        .frame(width: 400, height: 300)
}
