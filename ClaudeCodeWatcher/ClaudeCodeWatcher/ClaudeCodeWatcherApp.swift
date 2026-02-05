import SwiftUI

/// Claude Code Watcherアプリケーションのエントリポイント
@main
struct ClaudeCodeWatcherApp: App {
    /// AppDelegateを使用してNSApplicationDelegateの機能を利用
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    /// セッションリストのViewModel
    @StateObject private var sessionListViewModel = SessionListViewModel()

    /// ユーザー設定（フォントスケール用）
    @StateObject private var userSettings = UserSettings()

    var body: some Scene {
        // メインウィンドウ
        WindowGroup {
            ContentView(viewModel: sessionListViewModel)
                .environment(\.fontScale, userSettings.fontScale)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 400, height: 600)
        .commands {
            // 表示メニューにフォントサイズ変更コマンドを追加
            CommandMenu("表示") {
                Button("文字を拡大") {
                    userSettings.increaseFontScale()
                }
                .keyboardShortcut("+", modifiers: .command)

                Button("文字を縮小") {
                    userSettings.decreaseFontScale()
                }
                .keyboardShortcut("-", modifiers: .command)

                Button("文字サイズをリセット") {
                    userSettings.resetFontScale()
                }
                .keyboardShortcut("0", modifiers: .command)
            }
        }

        // 設定画面
        Settings {
            SettingsView()
                .environment(\.fontScale, userSettings.fontScale)
                .environmentObject(userSettings)
        }
    }
}
