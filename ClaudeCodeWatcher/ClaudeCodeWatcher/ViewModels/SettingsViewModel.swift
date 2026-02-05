import Foundation
import SwiftUI
import ServiceManagement

/// 設定画面を管理するViewModel
/// UserSettingsの読み書きとLogin Items登録を制御
@MainActor
class SettingsViewModel: ObservableObject {

    // MARK: - Published Properties

    /// ユーザー設定
    @Published var settings = UserSettings()

    /// ログイン項目の登録状態
    @Published private(set) var isLoginItemEnabled: Bool = false

    /// エラーメッセージ
    @Published var errorMessage: String?

    // MARK: - Initialization

    init() {
        checkLoginItemStatus()
    }

    // MARK: - Public Methods

    /// 設定を保存
    func saveSettings() {
        settings.validateRefreshInterval()
        settings.validateOutputLines()

        // Login Itemの設定を同期
        if settings.launchAtLogin {
            registerLoginItem()
        } else {
            unregisterLoginItem()
        }
    }

    /// ログイン項目に登録
    func registerLoginItem() {
        do {
            if #available(macOS 13.0, *) {
                try SMAppService.mainApp.register()
                isLoginItemEnabled = true
                settings.launchAtLogin = true
            }
        } catch {
            errorMessage = "ログイン項目の登録に失敗しました: \(error.localizedDescription)"
            settings.launchAtLogin = false
        }
    }

    /// ログイン項目から解除
    func unregisterLoginItem() {
        do {
            if #available(macOS 13.0, *) {
                try SMAppService.mainApp.unregister()
                isLoginItemEnabled = false
                settings.launchAtLogin = false
            }
        } catch {
            errorMessage = "ログイン項目の解除に失敗しました: \(error.localizedDescription)"
        }
    }

    /// 設定をデフォルトにリセット
    func resetToDefaults() {
        settings.resetToDefaults()
        unregisterLoginItem()
    }

    // MARK: - Private Methods

    /// ログイン項目の登録状態を確認
    private func checkLoginItemStatus() {
        if #available(macOS 13.0, *) {
            isLoginItemEnabled = SMAppService.mainApp.status == .enabled
            settings.launchAtLogin = isLoginItemEnabled
        }
    }
}
