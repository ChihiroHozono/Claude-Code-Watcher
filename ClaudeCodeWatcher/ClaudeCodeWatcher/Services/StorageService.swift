import Foundation

/// データ永続化サービス
/// UserDefaultsを使用してピン留め、メモ、設定を保存・読み込み
class StorageService {

    // MARK: - Properties

    private let userDefaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // MARK: - Pinned Sessions

    /// ピン留めされたセッションのパスを保存
    /// - Parameter paths: パスの配列
    func savePinnedSessions(_ paths: [String]) {
        userDefaults.set(paths, forKey: Constants.UserDefaultsKeys.pinnedSessions)
    }

    /// ピン留めされたセッションのパスを読み込み
    /// - Returns: パスの配列
    func loadPinnedSessions() -> [String] {
        userDefaults.stringArray(forKey: Constants.UserDefaultsKeys.pinnedSessions) ?? []
    }

    /// パスがピン留めされているかどうかを確認
    /// - Parameter path: 確認するパス
    /// - Returns: ピン留めされている場合はtrue
    func isPinned(path: String) -> Bool {
        loadPinnedSessions().contains(path)
    }

    /// パスをピン留めに追加
    /// - Parameter path: 追加するパス
    func addPinnedSession(path: String) {
        var paths = loadPinnedSessions()
        if !paths.contains(path) {
            paths.append(path)
            savePinnedSessions(paths)
        }
    }

    /// パスをピン留めから削除
    /// - Parameter path: 削除するパス
    func removePinnedSession(path: String) {
        var paths = loadPinnedSessions()
        paths.removeAll { $0 == path }
        savePinnedSessions(paths)
    }

    // MARK: - Session Memos

    /// メモを保存
    /// - Parameters:
    ///   - path: セッションのパス（キー）
    ///   - memo: 保存するメモ
    func saveMemo(path: String, memo: SessionMemo) {
        var memos = loadAllMemos()
        memos[path] = memo
        saveMemos(memos)
    }

    /// メモを読み込み
    /// - Parameter path: セッションのパス（キー）
    /// - Returns: メモ（存在しない場合はnil）
    func loadMemo(path: String) -> SessionMemo? {
        let memos = loadAllMemos()
        return memos[path]
    }

    /// メモを削除
    /// - Parameter path: セッションのパス（キー）
    func deleteMemo(path: String) {
        var memos = loadAllMemos()
        memos.removeValue(forKey: path)
        saveMemos(memos)
    }

    /// 全メモを読み込み
    /// - Returns: パスをキーとしたメモの辞書
    func loadAllMemos() -> [String: SessionMemo] {
        guard let data = userDefaults.data(forKey: Constants.UserDefaultsKeys.memos),
              let memos = try? decoder.decode([String: SessionMemo].self, from: data) else {
            return [:]
        }
        return memos
    }

    // MARK: - Private Methods

    /// メモを保存（内部用）
    private func saveMemos(_ memos: [String: SessionMemo]) {
        if let data = try? encoder.encode(memos) {
            userDefaults.set(data, forKey: Constants.UserDefaultsKeys.memos)
        }
    }

    // MARK: - Last Selected Session

    /// 最後に選択されたセッション情報を保存
    /// - Parameters:
    ///   - workingDirectory: セッションの作業ディレクトリ（nilで選択解除）
    ///   - isEmbedded: 埋め込みセッションかどうか
    func saveLastSelectedSession(workingDirectory: String?, isEmbedded: Bool) {
        if let directory = workingDirectory {
            userDefaults.set(directory, forKey: Constants.UserDefaultsKeys.lastSelectedSessionDirectory)
            userDefaults.set(isEmbedded, forKey: Constants.UserDefaultsKeys.lastSelectedSessionIsEmbedded)
        } else {
            userDefaults.removeObject(forKey: Constants.UserDefaultsKeys.lastSelectedSessionDirectory)
            userDefaults.removeObject(forKey: Constants.UserDefaultsKeys.lastSelectedSessionIsEmbedded)
        }
    }

    /// 最後に選択されたセッション情報を読み込み
    /// - Returns: (作業ディレクトリ, 埋め込みセッションかどうか) のタプル、保存されていない場合はnil
    func loadLastSelectedSession() -> (workingDirectory: String, isEmbedded: Bool)? {
        guard let directory = userDefaults.string(forKey: Constants.UserDefaultsKeys.lastSelectedSessionDirectory) else {
            return nil
        }
        let isEmbedded = userDefaults.bool(forKey: Constants.UserDefaultsKeys.lastSelectedSessionIsEmbedded)
        return (workingDirectory: directory, isEmbedded: isEmbedded)
    }

    // MARK: - Utility

    /// 全データをクリア
    func clearAllData() {
        userDefaults.removeObject(forKey: Constants.UserDefaultsKeys.pinnedSessions)
        userDefaults.removeObject(forKey: Constants.UserDefaultsKeys.memos)
        userDefaults.removeObject(forKey: Constants.UserDefaultsKeys.lastSelectedSessionDirectory)
        userDefaults.removeObject(forKey: Constants.UserDefaultsKeys.lastSelectedSessionIsEmbedded)
    }
}
