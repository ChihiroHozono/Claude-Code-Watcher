import Foundation
import SwiftTerm

/// 埋め込みターミナルセッションのモデル
/// アプリ内で新規起動したClaude Codeセッションを管理する
final class EmbeddedTerminalSession: Identifiable, ObservableObject {

    // MARK: - Properties

    /// セッションの一意識別子
    let id: UUID

    /// セッション名（ディレクトリ名など）
    @Published var name: String

    /// 作業ディレクトリ
    let workingDirectory: URL

    /// セッション作成日時
    let createdAt: Date

    /// セッションの状態
    @Published var state: EmbeddedTerminalSessionState

    /// 最近完了したかどうか（Running → 完了に変化）
    @Published var recentlyCompleted: Bool = false

    /// 完了時刻
    @Published var completedAt: Date?

    /// セッションのサマリー（作業内容の要約）
    @Published var summary: String?

    /// ユーザーが付加したメモ
    @Published var memo: String?

    /// ターミナルビューへの参照（セッション切り替え時に再利用するためstrong参照）
    var terminalView: DroppableTerminalView?

    // MARK: - Computed Properties

    /// ディレクトリ名を取得
    var directoryName: String {
        workingDirectory.lastPathComponent
    }

    /// 短縮パス表示用
    var shortPath: String {
        let path = workingDirectory.path
        if path.hasPrefix(NSHomeDirectory()) {
            return "~" + path.dropFirst(NSHomeDirectory().count)
        }
        return path
    }

    // MARK: - Initialization

    /// 新しい埋め込みターミナルセッションを作成
    /// - Parameters:
    ///   - workingDirectory: 作業ディレクトリ
    ///   - name: セッション名（省略時はディレクトリ名）
    init(workingDirectory: URL, name: String? = nil) {
        self.id = UUID()
        self.workingDirectory = workingDirectory
        self.name = name ?? workingDirectory.lastPathComponent
        self.createdAt = Date()
        self.state = .starting
        self.terminalView = nil
    }

    /// 永続化から復元用のイニシャライザ
    /// - Parameters:
    ///   - id: セッションID
    ///   - workingDirectory: 作業ディレクトリ
    ///   - name: セッション名
    ///   - createdAt: 作成日時
    private init(id: UUID, workingDirectory: URL, name: String, createdAt: Date) {
        self.id = id
        self.workingDirectory = workingDirectory
        self.name = name
        self.createdAt = createdAt
        self.state = .starting
        self.terminalView = nil
    }

    // MARK: - Methods

    /// ターミナルにテキストを送信
    /// - Parameter text: 送信するテキスト
    func sendText(_ text: String) {
        terminalView?.send(txt: text)
    }

    /// ターミナルにコマンドを送信（改行付き）
    /// - Parameter command: 送信するコマンド
    func sendCommand(_ command: String) {
        sendText(command + "\n")
    }

    /// Claude Codeを起動
    func startClaudeCode() {
        state = .running
        sendCommand(Constants.EmbeddedTerminal.claudeCommand)
    }

    /// セッションを終了
    func terminate() {
        state = .terminated
        // Ctrl+C を送信
        sendText("\u{03}")
        // シェルを終了
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.sendCommand("exit")
        }
    }

    /// 完了としてマーク
    func markAsCompleted() {
        recentlyCompleted = true
        completedAt = Date()
    }

    /// 完了フラグをクリア（確認済み）
    func clearCompletedFlag() {
        recentlyCompleted = false
    }

    /// 完了からの経過時間（秒）
    var timeSinceCompletion: TimeInterval? {
        guard let completedAt = completedAt else { return nil }
        return Date().timeIntervalSince(completedAt)
    }

    /// メモを更新
    /// - Parameter newMemo: 新しいメモ（nilで削除）
    func updateMemo(_ newMemo: String?) {
        memo = newMemo?.isEmpty == true ? nil : newMemo
    }
}

// MARK: - EmbeddedTerminalSessionState

/// 埋め込みターミナルセッションの状態
enum EmbeddedTerminalSessionState: String, CaseIterable {
    /// 起動中
    case starting = "starting"

    /// 実行中（Claude Codeがアクティブに処理中）
    case running = "running"

    /// 入力待ち（ユーザーの入力を待っている状態）
    case waiting = "waiting"

    /// タスク完了（Claude Codeがタスクを完了した状態）
    case completed = "completed"

    /// 終了済み
    case terminated = "terminated"

    /// 状態の表示名
    var displayName: String {
        switch self {
        case .starting:
            return "起動中"
        case .running:
            return "実行中"
        case .waiting:
            return "入力待ち"
        case .completed:
            return "完了"
        case .terminated:
            return "終了"
        }
    }
}

// MARK: - Equatable

extension EmbeddedTerminalSession: Equatable {
    static func == (lhs: EmbeddedTerminalSession, rhs: EmbeddedTerminalSession) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Hashable

extension EmbeddedTerminalSession: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Codable

extension EmbeddedTerminalSession: Codable {
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case workingDirectory
        case createdAt
        // state, terminalView は永続化しない
    }

    convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decode(UUID.self, forKey: .id)
        let name = try container.decode(String.self, forKey: .name)
        let workingDirectory = try container.decode(URL.self, forKey: .workingDirectory)
        let createdAt = try container.decode(Date.self, forKey: .createdAt)

        self.init(id: id, workingDirectory: workingDirectory, name: name, createdAt: createdAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(workingDirectory, forKey: .workingDirectory)
        try container.encode(createdAt, forKey: .createdAt)
    }
}
