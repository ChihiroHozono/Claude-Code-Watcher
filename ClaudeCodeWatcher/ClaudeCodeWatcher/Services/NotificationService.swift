import Foundation
import UserNotifications

/// 通知管理サービス
/// ユーザー通知の送信と管理を行う
@MainActor
final class NotificationService: ObservableObject {

    // MARK: - Singleton

    static let shared = NotificationService()

    // MARK: - Published Properties

    /// 通知が許可されているかどうか
    @Published private(set) var isAuthorized = false

    // MARK: - Private Properties

    /// 通知センター
    private let notificationCenter = UNUserNotificationCenter.current()

    // MARK: - Initialization

    private init() {
        Task {
            await checkAuthorizationStatus()
        }
    }

    // MARK: - Public Methods

    /// 通知の許可をリクエスト
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await notificationCenter.requestAuthorization(
                options: [.alert, .sound, .badge]
            )
            isAuthorized = granted
            return granted
        } catch {
            print("通知許可リクエストエラー: \(error.localizedDescription)")
            return false
        }
    }

    /// Waiting状態の通知を送信
    /// - Parameter session: 対象セッション
    func sendWaitingNotification(session: Session) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "入力待ち"
        content.subtitle = session.projectName
        content.body = "Claude Codeが入力を待っています"
        content.sound = isSoundEnabled() ? .default : nil
        content.categoryIdentifier = "WAITING_NOTIFICATION"
        content.userInfo = [
            "sessionId": session.id.uuidString,
            "path": session.workingDirectory
        ]

        scheduleNotification(identifier: "waiting-\(session.id)", content: content)
    }

    /// 完了通知を送信
    /// - Parameter session: 対象セッション
    func sendCompletedNotification(session: Session) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "完了"
        content.subtitle = session.projectName
        content.body = "Claude Codeの処理が完了しました"
        content.sound = isSoundEnabled() ? .default : nil
        content.categoryIdentifier = "COMPLETED_NOTIFICATION"
        content.userInfo = [
            "sessionId": session.id.uuidString,
            "path": session.workingDirectory
        ]

        scheduleNotification(identifier: "completed-\(session.id)", content: content)
    }

    /// エラー通知を送信
    /// - Parameters:
    ///   - session: 対象セッション
    ///   - error: エラーメッセージ
    func sendErrorNotification(session: Session, error: String) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "エラー"
        content.subtitle = session.projectName
        content.body = error
        content.sound = isSoundEnabled() ? .defaultCritical : nil
        content.categoryIdentifier = "ERROR_NOTIFICATION"
        content.userInfo = [
            "sessionId": session.id.uuidString,
            "path": session.workingDirectory,
            "error": error
        ]

        scheduleNotification(identifier: "error-\(session.id)", content: content)
    }

    /// セッション終了通知を送信
    /// - Parameter session: 対象セッション
    func sendTerminatedNotification(session: Session) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "セッション終了"
        content.subtitle = session.projectName
        content.body = "Claude Codeセッションが終了しました"
        content.sound = isSoundEnabled() ? .default : nil
        content.categoryIdentifier = "TERMINATED_NOTIFICATION"
        content.userInfo = [
            "sessionId": session.id.uuidString,
            "path": session.workingDirectory
        ]

        scheduleNotification(identifier: "terminated-\(session.id)", content: content)
    }

    /// 保留中の通知をすべてキャンセル
    func cancelAllPendingNotifications() {
        notificationCenter.removeAllPendingNotificationRequests()
    }

    /// 特定のセッションの通知をキャンセル
    /// - Parameter sessionId: セッションID
    func cancelNotifications(for sessionId: UUID) {
        let identifiers = [
            "waiting-\(sessionId)",
            "completed-\(sessionId)",
            "error-\(sessionId)",
            "terminated-\(sessionId)"
        ]
        notificationCenter.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    /// 通知カテゴリを登録
    func registerNotificationCategories() {
        // Waiting通知のアクション
        let openAction = UNNotificationAction(
            identifier: "OPEN_ACTION",
            title: "ターミナルを開く",
            options: .foreground
        )

        let dismissAction = UNNotificationAction(
            identifier: "DISMISS_ACTION",
            title: "閉じる",
            options: .destructive
        )

        // カテゴリ定義
        let waitingCategory = UNNotificationCategory(
            identifier: "WAITING_NOTIFICATION",
            actions: [openAction, dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        let completedCategory = UNNotificationCategory(
            identifier: "COMPLETED_NOTIFICATION",
            actions: [openAction, dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        let errorCategory = UNNotificationCategory(
            identifier: "ERROR_NOTIFICATION",
            actions: [openAction, dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        let terminatedCategory = UNNotificationCategory(
            identifier: "TERMINATED_NOTIFICATION",
            actions: [dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        notificationCenter.setNotificationCategories([
            waitingCategory,
            completedCategory,
            errorCategory,
            terminatedCategory
        ])
    }

    // MARK: - Private Methods

    /// サウンド設定が有効かどうかを確認
    /// - Returns: サウンドが有効な場合true
    private func isSoundEnabled() -> Bool {
        // UserDefaultsから直接読み込み（@AppStorageの遅延反映問題を回避）
        // キーが存在しない場合はデフォルト値true
        if UserDefaults.standard.object(forKey: Constants.UserDefaultsKeys.soundEnabled) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: Constants.UserDefaultsKeys.soundEnabled)
    }

    /// 許可状態を確認
    private func checkAuthorizationStatus() async {
        let settings = await notificationCenter.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
    }

    /// 通知をスケジュール
    private func scheduleNotification(identifier: String, content: UNNotificationContent) {
        // 即座に通知
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )

        notificationCenter.add(request) { error in
            if let error = error {
                print("通知スケジュールエラー: \(error.localizedDescription)")
            }
        }
    }
}
