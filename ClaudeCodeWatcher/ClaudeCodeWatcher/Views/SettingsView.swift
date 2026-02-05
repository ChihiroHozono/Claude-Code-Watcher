import SwiftUI

/// 設定画面のルートView
/// TabViewで一般/通知/ショートカットタブを切り替え
struct SettingsView: View {

    // MARK: - Properties

    @StateObject private var viewModel = SettingsViewModel()

    // MARK: - Body

    var body: some View {
        TabView {
            GeneralSettingsView(settings: viewModel.settings)
                .tabItem {
                    Label("一般", systemImage: "gearshape")
                }

            NotificationSettingsView(settings: viewModel.settings)
                .tabItem {
                    Label("通知", systemImage: "bell")
                }

            ShortcutSettingsView()
                .tabItem {
                    Label("ショートカット", systemImage: "keyboard")
                }
        }
        .frame(
            width: Constants.Dimensions.settingsWidth,
            height: Constants.Dimensions.settingsHeight
        )
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
}
