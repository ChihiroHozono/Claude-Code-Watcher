import SwiftUI

/// アプリ全体で使用する定数を定義
enum Constants {

    // MARK: - Status Colors

    /// セッション状態の色
    enum StatusColors {
        /// Running状態: 緑 (#34C759)
        static let running = Color(red: 0.204, green: 0.780, blue: 0.349)

        /// Waiting状態: 黄 (#FFCC00)
        static let waiting = Color(red: 1.0, green: 0.8, blue: 0.0)

        /// Idle状態: グレー (#8E8E93)
        static let idle = Color(red: 0.557, green: 0.557, blue: 0.576)

        /// Terminated状態: グレー (#8E8E93)
        static let terminated = Color(red: 0.557, green: 0.557, blue: 0.576)
    }

    // MARK: - App Colors

    /// アプリのブランドカラー
    enum AppColors {
        /// Claude brand color (#D97757)
        static let brand = Color(red: 0.851, green: 0.467, blue: 0.341)
    }

    // MARK: - UserDefaults Keys

    /// UserDefaultsのキー
    enum UserDefaultsKeys {
        /// 更新間隔（秒）
        static let refreshInterval = "refreshInterval"

        /// ログイン時に起動
        static let launchAtLogin = "launchAtLogin"

        /// デフォルトターミナル
        static let defaultTerminal = "defaultTerminal"

        /// ピン留めされたセッションのパス
        static let pinnedSessions = "pinnedSessions"

        /// セッションのメモ
        static let memos = "memos"

        /// 入力待ち通知
        static let notifyWaiting = "notifyWaiting"

        /// 完了通知
        static let notifyCompleted = "notifyCompleted"

        /// エラー通知
        static let notifyError = "notifyError"

        /// 通知サウンド
        static let soundEnabled = "soundEnabled"

        /// 出力表示行数
        static let outputLines = "outputLines"

        /// グローバルショートカット
        static let globalShortcut = "globalShortcut"

        /// フォントスケール
        static let fontScale = "fontScale"

        /// 埋め込みターミナルセッション
        static let embeddedTerminalSessions = "embeddedTerminalSessions"

        /// 最後に選択されたセッションの作業ディレクトリ
        static let lastSelectedSessionDirectory = "lastSelectedSessionDirectory"

        /// 最後に選択されたセッションが埋め込みセッションかどうか
        static let lastSelectedSessionIsEmbedded = "lastSelectedSessionIsEmbedded"
    }

    // MARK: - Default Values

    /// デフォルト値
    enum DefaultValues {
        /// 更新間隔（秒）
        static let refreshInterval: Int = 3

        /// 出力表示行数
        static let outputLines: Int = 3

        /// 最小更新間隔（秒）
        static let minRefreshInterval: Int = 1

        /// 最大更新間隔（秒）
        static let maxRefreshInterval: Int = 30

        /// 最小出力行数
        static let minOutputLines: Int = 1

        /// 最大出力行数
        static let maxOutputLines: Int = 10

        /// フォントスケール（デフォルト）
        static let fontScale: Double = 1.0

        /// フォントスケール（最小）
        static let minFontScale: Double = 0.7

        /// フォントスケール（最大）
        static let maxFontScale: Double = 1.5

        /// フォントスケールのステップ
        static let fontScaleStep: Double = 0.1
    }

    // MARK: - UI Dimensions

    /// UI寸法
    enum Dimensions {
        /// ポップオーバーの幅
        static let popoverWidth: CGFloat = 320

        /// ポップオーバーの最大高さ
        static let popoverMaxHeight: CGFloat = 480

        /// 設定画面の幅
        static let settingsWidth: CGFloat = 400

        /// 設定画面の高さ
        static let settingsHeight: CGFloat = 300

        /// 状態インジケーターのサイズ
        static let statusIndicatorSize: CGFloat = 12

        /// メニューバーアイコンのサイズ
        static let menuBarIconSize: CGFloat = 16
    }

    // MARK: - Process Detection

    /// プロセス検出
    enum ProcessDetection {
        /// Claude Codeのプロセス名パターン
        static let claudeProcessPattern = "claude"

        /// Running判定のCPU閾値（%）
        static let runningCpuThreshold: Double = 5.0

        /// Idle判定のCPU閾値（%）
        static let idleCpuThreshold: Double = 1.0
    }

    // MARK: - Animation

    /// アニメーション設定
    enum Animation {
        /// Waiting状態の点滅周期（秒）
        static let blinkDuration: Double = 1.0

        /// 点滅の最小透明度
        static let blinkMinOpacity: Double = 0.3

        /// 点滅の最大透明度
        static let blinkMaxOpacity: Double = 1.0
    }

    // MARK: - Error Patterns

    /// エラー検出パターン
    enum ErrorPatterns {
        /// エラーパターンのリスト
        static let patterns = [
            "error:",
            "Error:",
            "ERROR:",
            "failed:",
            "Failed:",
            "FAILED:",
            "exception:",
            "Exception:",
            "EXCEPTION:"
        ]
    }

    // MARK: - Claude Code Data

    /// Claude Codeセッションデータ関連
    enum ClaudeCodeData {
        /// プロジェクトディレクトリのベースパス
        static let projectsDirectory = "~/.claude/projects"

        /// セッションインデックスファイル名
        static let sessionsIndexFile = "sessions-index.json"

        /// 出力表示の最大行数
        static let maxOutputLines: Int = 10
    }

    // MARK: - Embedded Terminal

    /// 埋め込みターミナル関連
    enum EmbeddedTerminal {
        /// ターミナルのフォントサイズ
        static let fontSize: CGFloat = 11.0

        /// ターミナルのフォント名
        static let fontName: String = "Menlo"

        /// ターミナルの行数（高さ計算用）
        static let terminalRows: Int = 20

        /// ターミナルの列数（幅320px対応）
        static let terminalColumns: Int = 38

        /// Claude Code起動コマンド
        static let claudeCommand: String = "claude"

        /// シェルパス
        static let shellPath: String = "/bin/zsh"

        /// 最大セッション数
        static let maxSessions: Int = 5

        /// タブバーの高さ
        static let tabBarHeight: CGFloat = 32

        /// ターミナルビューの最小高さ
        static let terminalMinHeight: CGFloat = 200

        /// ターミナルビューの最大高さ
        static let terminalMaxHeight: CGFloat = 400
    }

    // MARK: - Drag and Drop

    /// ドラッグ&ドロップ関連
    enum DragAndDrop {
        /// サポートする画像拡張子
        static let supportedImageExtensions = ["png", "jpg", "jpeg", "gif", "tiff", "tif", "webp", "bmp"]

        /// 一時ディレクトリ名
        static let tempDirectoryName = "ClaudeCodeWatcher"

        /// スクリーンショットファイル名のプレフィックス
        static let screenshotPrefix = "screenshot_"
    }
}
