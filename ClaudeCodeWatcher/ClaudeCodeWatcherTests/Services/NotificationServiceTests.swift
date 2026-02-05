import XCTest
@testable import Claude_Code_Watcher

/// NotificationServiceのユニットテスト
@MainActor
final class NotificationServiceTests: XCTestCase {

    // MARK: - Properties

    var notificationService: NotificationService!
    var sampleSession: Session!

    // MARK: - Setup

    override func setUp() {
        super.setUp()
        notificationService = NotificationService.shared

        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            cpuUsage: 25.0,
            memoryUsage: 128.0
        )
        sampleSession = Session(
            processInfo: processInfo,
            workingDirectory: "/Users/test/Projects/my-project",
            state: .running
        )
    }

    override func tearDown() {
        notificationService = nil
        sampleSession = nil
        super.tearDown()
    }

    // MARK: - Singleton Tests

    func testSharedInstanceExists() {
        // Then
        XCTAssertNotNil(NotificationService.shared)
    }

    func testSharedInstanceIsSingleton() {
        // Given
        let instance1 = NotificationService.shared
        let instance2 = NotificationService.shared

        // Then
        XCTAssertTrue(instance1 === instance2)
    }

    // MARK: - Notification Content Tests

    func testWaitingNotificationCanBeCreated() {
        // Given
        sampleSession.forceUpdateState(.waiting)

        // When & Then
        // This test verifies the method exists and doesn't crash
        // Actual notification delivery would require user permission
        notificationService.sendWaitingNotification(session: sampleSession)
    }

    func testCompletedNotificationCanBeCreated() {
        // Given
        sampleSession.forceUpdateState(.idle)

        // When & Then
        notificationService.sendCompletedNotification(session: sampleSession)
    }

    func testErrorNotificationCanBeCreated() {
        // Given
        let errorMessage = "Test error message"

        // When & Then
        notificationService.sendErrorNotification(session: sampleSession, error: errorMessage)
    }

    // MARK: - Project Name Extraction Tests

    func testNotificationUsesProjectName() {
        // Given
        let session = Session(
            processInfo: Claude_Code_Watcher.ProcessInfo(
                pid: 12345,
                processName: "claude",
                parentPid: 1234
            ),
            workingDirectory: "/Users/test/Projects/awesome-project"
        )

        // Then
        XCTAssertEqual(session.projectName, "awesome-project")
    }
}
