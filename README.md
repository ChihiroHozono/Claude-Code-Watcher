# Claude Code Watcher

複数の Claude Code セッションの状態を一覧で確認・管理できる macOS デスクトップアプリケーション。

## 概要

複数のターミナルで Claude Code を並行して使用している際に、各セッションの状態（実行中・入力待ち・待機中）を一目で把握できます。ターミナルを切り替える手間を削減し、並行開発の生産性を向上させます。

## スクリーンショット

```
┌─────────────────────────────────────────────┐
│  Claude Code Watcher          ⟳  ⚙️         │
├─────────────────────────────────────────────┤
│  🟢 my-app                        2:34:12   │
│     ~/Projects/my-app                       │
│     "APIエンドポイントを実装中..."             │
├─────────────────────────────────────────────┤
│  🟡 backend-service               0:45:33   │
│     ~/Projects/backend-service              │
│     "確認してください: このまま進めて..."       │
├─────────────────────────────────────────────┤
│  ⚪ docs-site                      1:12:05   │
│     ~/Projects/docs-site                    │
│     (5分前から待機中)                         │
└─────────────────────────────────────────────┘
```

## 主な機能

### セッション監視
- Claude Code プロセスの自動検出・状態監視
- Running / Waiting / Idle の状態をリアルタイム表示
- 作業ディレクトリ・経過時間・CPU/メモリ使用率の表示

### 埋め込みターミナル
- アプリ内で直接ターミナルを操作（SwiftTerm 使用）
- 最大 5 セッションの同時管理
- 画像ファイルのドラッグ&ドロップでパス入力
- ターミナル出力からの状態自動検出

### ターミナル連携
- Terminal.app / Warp / iTerm2 / Cursor 対応
- セッションクリックで対応ターミナルにジャンプ
- 外部ターミナルでの新規タブ起動

### 通知
- 入力待ち・タスク完了・エラー発生時に macOS 通知
- Claude Code hooks 連携による完了通知

### UI/UX
- メニューバー常駐
- グローバルショートカット（Cmd+Shift+C）
- セッションのピン留め・フィルタリング・メモ付加
- クイック入力（Yes/No ボタン）
- フォントサイズ調整

## 動作環境

| 項目 | 内容 |
|------|------|
| OS | macOS 13 (Ventura) 以降 |
| アーキテクチャ | Apple Silicon / Intel（Universal Binary） |
| 依存ツール | [Claude Code](https://docs.anthropic.com/en/docs/claude-code) |

## 技術スタック

- **言語**: Swift
- **UI**: SwiftUI + AppKit
- **ターミナル**: [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm)
- **最小デプロイターゲット**: macOS 13.0

## ビルド方法

### 前提条件

- Xcode 15 以降
- macOS 13 以降

### ビルド手順

```bash
# リポジトリをクローン
git clone https://github.com/ChihiroHozono/Claude-Code-Watcher.git
cd Claude-Code-Watcher

# Xcode でビルド
xcodebuild -project ClaudeCodeWatcher/ClaudeCodeWatcher.xcodeproj \
  -scheme ClaudeCodeWatcher \
  -configuration Debug \
  build
```

または Xcode で `ClaudeCodeWatcher/ClaudeCodeWatcher.xcodeproj` を開いてビルドしてください。

## セットアップ

### Claude Code hooks の設定

埋め込みターミナルのセッション完了通知を有効にするには、`~/.claude/settings.json` に以下の hooks 設定を追加してください。

```json
{
  "hooks": {
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/notify-watcher.sh"
          }
        ]
      }
    ]
  }
}
```

通知スクリプト（`~/.claude/hooks/notify-watcher.sh`）はアプリの初回セットアップ時に自動生成されます。

## プロジェクト構成

```
Claude-Code-Watcher/
├── 0.doc/                          # プロジェクトドキュメント
│   ├── 1.要件定義/                  # 要件定義書
│   ├── 2.設計/                      # 基本設計・詳細設計
│   └── 3.実装/                      # タスク管理表
├── ClaudeCodeWatcher/              # Xcode プロジェクト
│   ├── ClaudeCodeWatcher/          # メインアプリケーションソース
│   │   ├── Models/                 # データモデル
│   │   ├── Views/                  # SwiftUI ビュー
│   │   ├── ViewModels/             # ViewModel
│   │   ├── Services/               # サービス層
│   │   ├── Utilities/              # ユーティリティ
│   │   ├── Extensions/             # Swift 拡張
│   │   └── Resources/              # リソース・ローカライズ
│   ├── ClaudeCodeWatcherTests/     # ユニットテスト
│   └── ClaudeCodeWatcherUITests/   # UI テスト
└── .claude/                        # Claude Code 設定
```

## ライセンス

MIT License
