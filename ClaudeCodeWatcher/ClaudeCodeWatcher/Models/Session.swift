import Foundation
import SwiftUI
import CoreGraphics
import SwiftTerm

/// Claude Codeセッションを表すモデル
/// プロセスID、作業ディレクトリ、状態、起動時刻、出力などを保持
class Session: Identifiable, ObservableObject, Equatable {

    // MARK: - Properties

    /// 一意の識別子
    let id: UUID

    /// プロセス情報
    @Published var processInfo: ProcessInfo

    /// 作業ディレクトリのパス
    @Published var workingDirectory: String

    /// セッションの状態
    @Published var state: SessionState

    /// ターミナル出力（最新の出力を保持）
    @Published var output: String

    /// ピン留めされているかどうか
    @Published var isPinned: Bool

    /// ユーザーが付加したメモ
    @Published var memo: String?

    /// 関連するターミナルアプリ
    @Published var terminalApp: TerminalApp?

    /// ウィンドウID（CGWindowID）- 同一ディレクトリの複数セッションを区別するために使用
    @Published var windowId: CGWindowID?

    /// 最近完了したかどうか（Running → Waiting/Idle に変化）
    @Published var recentlyCompleted: Bool = false

    /// 完了時刻
    @Published var completedAt: Date?

    /// Claude Codeの最新出力（JSONLファイルから取得）
    @Published var claudeOutput: String = ""

    /// セッションのサマリー（作業内容の要約）
    @Published var summary: String?

    /// 最初のプロンプト（ユーザーの最初の依頼内容）
    @Published var firstPrompt: String?

    /// 状態安定化用：検出された状態
    var detectedState: SessionState

    /// 状態安定化用：同じ状態が検出された回数
    var stateStabilityCount: Int = 0

    /// 状態が安定したとみなすための閾値
    static let stateStabilityThreshold = 2

    /// 埋め込みターミナルビュー（状態保持用）
    /// セッション切り替え時にターミナルの状態を維持するためにキャッシュ
    var terminalView: LocalProcessTerminalView?

    // MARK: - Computed Properties

    /// プロジェクト名（作業ディレクトリの最後のコンポーネント）
    var projectName: String {
        (workingDirectory as NSString).lastPathComponent
    }

    /// 起動からの経過時間（秒）
    var elapsedTime: TimeInterval {
        Date().timeIntervalSince(processInfo.launchTime)
    }

    /// 短縮されたパス表示
    var shortPath: String {
        let home = NSHomeDirectory()
        if workingDirectory.hasPrefix(home) {
            return "~" + workingDirectory.dropFirst(home.count)
        }
        return workingDirectory
    }

    // MARK: - Initialization

    /// イニシャライザ
    /// - Parameters:
    ///   - id: 一意の識別子（省略時は自動生成）
    ///   - processInfo: プロセス情報
    ///   - workingDirectory: 作業ディレクトリのパス
    ///   - state: セッションの状態
    ///   - output: ターミナル出力
    ///   - isPinned: ピン留めされているかどうか
    ///   - memo: ユーザーが付加したメモ
    ///   - terminalApp: 関連するターミナルアプリ
    init(
        id: UUID = UUID(),
        processInfo: ProcessInfo,
        workingDirectory: String,
        state: SessionState = .idle,
        output: String = "",
        isPinned: Bool = false,
        memo: String? = nil,
        terminalApp: TerminalApp? = nil
    ) {
        self.id = id
        self.processInfo = processInfo
        self.workingDirectory = workingDirectory
        self.state = state
        self.detectedState = state
        self.output = output
        self.isPinned = isPinned
        self.memo = memo
        self.terminalApp = terminalApp
    }

    // MARK: - Equatable

    /// 等価性の比較（IDで判定）
    static func == (lhs: Session, rhs: Session) -> Bool {
        lhs.id == rhs.id
    }

    // MARK: - Methods

    /// 状態を更新（安定化機能付き）
    /// - Parameter newState: 新しい検出状態
    /// - Returns: 実際に状態が変化したかどうか
    @discardableResult
    func updateState(_ newState: SessionState) -> Bool {
        // 検出された状態が前回と同じ場合、カウンターを増やす
        if newState == detectedState {
            stateStabilityCount += 1
        } else {
            // 検出された状態が変わった場合、カウンターをリセット
            detectedState = newState
            stateStabilityCount = 1
        }

        // 安定化閾値に達したら、実際の状態を更新
        if stateStabilityCount >= Session.stateStabilityThreshold && state != detectedState {
            let previousState = state
            state = detectedState
            return previousState != state
        }

        return false
    }

    /// 状態を強制的に更新（安定化をスキップ）
    /// - Parameter newState: 新しい状態
    func forceUpdateState(_ newState: SessionState) {
        state = newState
        detectedState = newState
        stateStabilityCount = Session.stateStabilityThreshold
    }

    /// プロセス情報を更新
    /// - Parameter newProcessInfo: 新しいプロセス情報
    func updateProcessInfo(_ newProcessInfo: ProcessInfo) {
        processInfo = newProcessInfo
    }

    /// 出力を追加
    /// - Parameters:
    ///   - newOutput: 追加する出力
    ///   - maxLines: 保持する最大行数
    func appendOutput(_ newOutput: String, maxLines: Int = Constants.DefaultValues.outputLines) {
        let lines = (output + newOutput).components(separatedBy: "\n")
        let trimmedLines = lines.suffix(maxLines)
        output = trimmedLines.joined(separator: "\n")
    }

    /// ピン留め状態を切り替え
    func togglePin() {
        isPinned.toggle()
    }

    /// メモを更新
    /// - Parameter newMemo: 新しいメモ（nilで削除）
    func updateMemo(_ newMemo: String?) {
        memo = newMemo?.isEmpty == true ? nil : newMemo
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
}

// MARK: - Hashable

extension Session: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
