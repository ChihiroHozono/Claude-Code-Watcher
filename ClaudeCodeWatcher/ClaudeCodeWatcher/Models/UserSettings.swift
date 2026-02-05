import Foundation
import SwiftUI
import Combine

/// ユーザー設定を管理する構造体
/// @AppStorageと連携してUserDefaultsに永続化
class UserSettings: ObservableObject {

    // MARK: - General Settings

    /// 更新間隔（秒）: 1〜30秒
    @AppStorage(Constants.UserDefaultsKeys.refreshInterval)
    var refreshInterval: Int = Constants.DefaultValues.refreshInterval

    /// ログイン時に起動するかどうか
    @AppStorage(Constants.UserDefaultsKeys.launchAtLogin)
    var launchAtLogin: Bool = false

    /// デフォルトターミナル
    @AppStorage(Constants.UserDefaultsKeys.defaultTerminal)
    var defaultTerminalRawValue: String = ""

    /// 出力表示行数: 1〜10行
    @AppStorage(Constants.UserDefaultsKeys.outputLines)
    var outputLines: Int = Constants.DefaultValues.outputLines

    // MARK: - Notification Settings

    /// 入力待ち通知を有効にするかどうか
    @AppStorage(Constants.UserDefaultsKeys.notifyWaiting)
    var notifyWaiting: Bool = true

    /// 完了通知を有効にするかどうか
    @AppStorage(Constants.UserDefaultsKeys.notifyCompleted)
    var notifyCompleted: Bool = true

    /// エラー通知を有効にするかどうか
    @AppStorage(Constants.UserDefaultsKeys.notifyError)
    var notifyError: Bool = true

    /// 通知サウンドを有効にするかどうか
    @AppStorage(Constants.UserDefaultsKeys.soundEnabled)
    var soundEnabled: Bool = true

    // MARK: - Font Scale Settings

    /// フォントスケール（0.7〜1.5）
    @AppStorage(Constants.UserDefaultsKeys.fontScale)
    var fontScale: Double = Constants.DefaultValues.fontScale {
        didSet {
            // フォントスケール変更を通知
            NotificationCenter.default.post(name: .fontScaleDidChange, object: nil)
        }
    }

    // MARK: - Computed Properties

    /// デフォルトターミナル（TerminalApp型）
    var defaultTerminal: TerminalApp? {
        get {
            guard !defaultTerminalRawValue.isEmpty else { return nil }
            return TerminalApp(rawValue: defaultTerminalRawValue)
        }
        set {
            defaultTerminalRawValue = newValue?.rawValue ?? ""
        }
    }

    // MARK: - Initialization

    init() {}

    // MARK: - Validation

    /// 更新間隔を有効な範囲に制限
    func validateRefreshInterval() {
        refreshInterval = min(max(refreshInterval, Constants.DefaultValues.minRefreshInterval), Constants.DefaultValues.maxRefreshInterval)
    }

    /// 出力行数を有効な範囲に制限
    func validateOutputLines() {
        outputLines = min(max(outputLines, Constants.DefaultValues.minOutputLines), Constants.DefaultValues.maxOutputLines)
    }

    /// フォントスケールを有効な範囲に制限
    func validateFontScale() {
        fontScale = min(max(fontScale, Constants.DefaultValues.minFontScale), Constants.DefaultValues.maxFontScale)
    }

    // MARK: - Font Scale Methods

    /// フォントスケールを拡大
    func increaseFontScale() {
        let newScale = fontScale + Constants.DefaultValues.fontScaleStep
        if newScale <= Constants.DefaultValues.maxFontScale {
            fontScale = (newScale * 10).rounded() / 10  // 丸め誤差対策
        }
    }

    /// フォントスケールを縮小
    func decreaseFontScale() {
        let newScale = fontScale - Constants.DefaultValues.fontScaleStep
        if newScale >= Constants.DefaultValues.minFontScale {
            fontScale = (newScale * 10).rounded() / 10  // 丸め誤差対策
        }
    }

    /// フォントスケールをリセット
    func resetFontScale() {
        fontScale = Constants.DefaultValues.fontScale
    }

    // MARK: - Reset

    /// 設定をデフォルト値にリセット
    func resetToDefaults() {
        refreshInterval = Constants.DefaultValues.refreshInterval
        launchAtLogin = false
        defaultTerminalRawValue = ""
        outputLines = Constants.DefaultValues.outputLines
        notifyWaiting = true
        notifyCompleted = true
        notifyError = true
        soundEnabled = true
        fontScale = Constants.DefaultValues.fontScale
    }
}

// MARK: - Notification Names

extension Notification.Name {
    /// フォントスケール変更通知
    static let fontScaleDidChange = Notification.Name("fontScaleDidChange")
}
