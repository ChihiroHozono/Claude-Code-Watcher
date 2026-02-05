import Foundation

/// 最近使用したディレクトリを管理するサービス
/// UserDefaultsに最大10件保存し、重複排除・最新順にソート
final class RecentDirectoriesService {

    // MARK: - Singleton

    /// 共有インスタンス
    static let shared = RecentDirectoriesService()

    // MARK: - Constants

    /// UserDefaultsのキー
    private let key = "recentDirectories"

    /// 保存する最大件数
    private let maxCount = 10

    // MARK: - Initialization

    private init() {}

    // MARK: - Public Methods

    /// 最近使用したディレクトリを取得
    /// - Returns: ディレクトリURLの配列（最新順、存在確認済み）
    func getRecent() -> [URL] {
        guard let paths = UserDefaults.standard.stringArray(forKey: key) else {
            return []
        }

        return paths.compactMap { path -> URL? in
            let url = URL(fileURLWithPath: path)
            // ディレクトリの存在確認
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory),
                  isDirectory.boolValue else {
                return nil
            }
            return url
        }
    }

    /// ディレクトリを追加
    /// - Parameter url: 追加するディレクトリのURL
    func add(_ url: URL) {
        var paths = UserDefaults.standard.stringArray(forKey: key) ?? []
        let newPath = url.path

        // 重複を削除（既存の同じパスを除去）
        paths.removeAll { $0 == newPath }

        // 先頭に追加
        paths.insert(newPath, at: 0)

        // 最大件数を超えた場合は古いものを削除
        if paths.count > maxCount {
            paths = Array(paths.prefix(maxCount))
        }

        UserDefaults.standard.set(paths, forKey: key)
    }

    /// ディレクトリを削除
    /// - Parameter url: 削除するディレクトリのURL
    func remove(_ url: URL) {
        var paths = UserDefaults.standard.stringArray(forKey: key) ?? []
        paths.removeAll { $0 == url.path }
        UserDefaults.standard.set(paths, forKey: key)
    }

    /// すべての履歴をクリア
    func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
