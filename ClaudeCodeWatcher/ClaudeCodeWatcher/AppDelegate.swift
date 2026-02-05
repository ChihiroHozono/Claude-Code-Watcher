import SwiftUI
import AppKit

/// アプリケーションのデリゲート
/// アプリケーションライフサイクルを管理
@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {

    // MARK: - Properties

    /// 設定ウィンドウのコントローラー
    private var settingsWindowController: NSWindowController?

    // MARK: - NSApplicationDelegate

    /// アプリケーション起動完了時に呼ばれる
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 通知サービスの初期化
        Task {
            await NotificationService.shared.requestAuthorization()
            NotificationService.shared.registerNotificationCategories()
        }
    }

    /// アプリケーション終了時に呼ばれる
    func applicationWillTerminate(_ notification: Notification) {
        // クリーンアップ処理
    }

    /// アプリがアクティブになった時
    func applicationDidBecomeActive(_ notification: Notification) {
        // 必要に応じて処理
    }

    /// Dockアイコンクリック時の処理
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            // ウィンドウが表示されていない場合、新しいウィンドウを開く
            for window in sender.windows {
                window.makeKeyAndOrderFront(self)
            }
        }
        return true
    }

    // MARK: - Settings Window

    /// 設定ウィンドウを開く（showSettingsWindow: セレクタのハンドラー）
    /// - Parameter sender: アクションの送信元
    @objc func showSettingsWindow(_ sender: Any?) {
        // 既存のウィンドウがあれば前面に表示
        if let existingWindow = settingsWindowController?.window {
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        // 新しい設定ウィンドウを作成
        let settingsView = SettingsView()
        let hostingController = NSHostingController(rootView: settingsView)

        let window = NSWindow(contentViewController: hostingController)
        window.title = "設定"
        window.styleMask = [.titled, .closable]
        window.center()
        window.setFrameAutosaveName("SettingsWindow")

        let windowController = NSWindowController(window: window)
        settingsWindowController = windowController

        // ウィンドウが閉じられたときにコントローラーを解放
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            self?.settingsWindowController = nil
        }

        windowController.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
