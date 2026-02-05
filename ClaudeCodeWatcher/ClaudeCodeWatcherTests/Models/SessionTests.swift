import XCTest
@testable import Claude_Code_Watcher

/// Session構造体のユニットテスト
final class SessionTests: XCTestCase {

    // MARK: - Properties

    var sampleProcessInfo: Claude_Code_Watcher.ProcessInfo!

    // MARK: - Setup

    override func setUp() {
        super.setUp()
        sampleProcessInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            cpuUsage: 25.5,
            memoryUsage: 128.0
        )
    }

    override func tearDown() {
        sampleProcessInfo = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitialization() {
        // Given
        let workingDirectory = "/Users/user/Projects/my-project"

        // When
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: workingDirectory,
            state: .running
        )

        // Then
        XCTAssertEqual(session.processInfo.pid, 12345)
        XCTAssertEqual(session.workingDirectory, workingDirectory)
        XCTAssertEqual(session.state, .running)
        XCTAssertFalse(session.isPinned)
        XCTAssertNil(session.memo)
        XCTAssertTrue(session.output.isEmpty)
    }

    func testDefaultState() {
        // Given & When
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // Then
        XCTAssertEqual(session.state, .idle)
    }

    // MARK: - Computed Properties Tests

    func testProjectName() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/Users/user/Projects/my-awesome-project"
        )

        // Then
        XCTAssertEqual(session.projectName, "my-awesome-project")
    }

    func testProjectNameWithTrailingSlash() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/Users/user/Projects/project/"
        )

        // Then
        // Note: NSString.lastPathComponent handles trailing slashes
        XCTAssertEqual(session.projectName, "project")
    }

    func testShortPathWithHomeDirectory() {
        // Given
        let homeDir = NSHomeDirectory()
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "\(homeDir)/Projects/test"
        )

        // Then
        XCTAssertEqual(session.shortPath, "~/Projects/test")
    }

    func testShortPathWithoutHomeDirectory() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/var/log/system"
        )

        // Then
        XCTAssertEqual(session.shortPath, "/var/log/system")
    }

    // MARK: - State Update Tests

    func testUpdateStateWithStability() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path",
            state: .idle
        )

        // When - First update (stability count = 1)
        let changed1 = session.updateState(.running)

        // Then - Should not change yet (threshold is 2)
        XCTAssertFalse(changed1)
        XCTAssertEqual(session.state, .idle)

        // When - Second update (stability count = 2)
        let changed2 = session.updateState(.running)

        // Then - Should change now
        XCTAssertTrue(changed2)
        XCTAssertEqual(session.state, .running)
    }

    func testUpdateStateResetOnDifferentState() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path",
            state: .idle
        )

        // When - First running detection
        _ = session.updateState(.running)
        // When - Different state detected (resets counter)
        _ = session.updateState(.waiting)
        // When - Running detected again (counter = 1)
        let changed = session.updateState(.running)

        // Then - Should not change (counter reset)
        XCTAssertFalse(changed)
        XCTAssertEqual(session.state, .idle)
    }

    func testForceUpdateState() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path",
            state: .idle
        )

        // When
        session.forceUpdateState(.running)

        // Then
        XCTAssertEqual(session.state, .running)
        XCTAssertEqual(session.detectedState, .running)
    }

    // MARK: - Pin Tests

    func testTogglePin() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )
        XCTAssertFalse(session.isPinned)

        // When
        session.togglePin()

        // Then
        XCTAssertTrue(session.isPinned)

        // When
        session.togglePin()

        // Then
        XCTAssertFalse(session.isPinned)
    }

    // MARK: - Memo Tests

    func testUpdateMemo() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // When
        session.updateMemo("Bug fix for issue #123")

        // Then
        XCTAssertEqual(session.memo, "Bug fix for issue #123")
    }

    func testUpdateMemoWithEmptyString() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )
        session.updateMemo("Initial memo")

        // When
        session.updateMemo("")

        // Then
        XCTAssertNil(session.memo)
    }

    func testUpdateMemoWithNil() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )
        session.updateMemo("Initial memo")

        // When
        session.updateMemo(nil)

        // Then
        XCTAssertNil(session.memo)
    }

    // MARK: - Completion Tests

    func testMarkAsCompleted() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // When
        session.markAsCompleted()

        // Then
        XCTAssertTrue(session.recentlyCompleted)
        XCTAssertNotNil(session.completedAt)
    }

    func testClearCompletedFlag() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )
        session.markAsCompleted()

        // When
        session.clearCompletedFlag()

        // Then
        XCTAssertFalse(session.recentlyCompleted)
    }

    func testTimeSinceCompletion() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // When - Not completed
        XCTAssertNil(session.timeSinceCompletion)

        // When - Completed
        session.markAsCompleted()

        // Then
        XCTAssertNotNil(session.timeSinceCompletion)
        XCTAssertGreaterThanOrEqual(session.timeSinceCompletion!, 0)
    }

    // MARK: - Output Tests

    func testAppendOutput() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // When
        session.appendOutput("Line 1\nLine 2\n")
        session.appendOutput("Line 3\n")

        // Then
        XCTAssertTrue(session.output.contains("Line 1"))
        XCTAssertTrue(session.output.contains("Line 2"))
        XCTAssertTrue(session.output.contains("Line 3"))
    }

    func testAppendOutputTruncation() {
        // Given
        let session = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // When - Add more than maxLines
        for i in 1...10 {
            session.appendOutput("Line \(i)\n", maxLines: 5)
        }

        // Then - Should only keep last 5 lines
        let lines = session.output.components(separatedBy: "\n").filter { !$0.isEmpty }
        XCTAssertLessThanOrEqual(lines.count, 5)
    }

    // MARK: - Equatable Tests

    func testEquatableWithSameId() {
        // Given
        let id = UUID()
        let session1 = Session(
            id: id,
            processInfo: sampleProcessInfo,
            workingDirectory: "/path1"
        )
        let session2 = Session(
            id: id,
            processInfo: sampleProcessInfo,
            workingDirectory: "/path2"
        )

        // Then
        XCTAssertEqual(session1, session2)
    }

    func testEquatableWithDifferentId() {
        // Given
        let session1 = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )
        let session2 = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // Then
        XCTAssertNotEqual(session1, session2)
    }

    // MARK: - Hashable Tests

    func testHashable() {
        // Given
        let session1 = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )
        let session2 = Session(
            processInfo: sampleProcessInfo,
            workingDirectory: "/path"
        )

        // When
        var set = Set<Session>()
        set.insert(session1)
        set.insert(session2)

        // Then
        XCTAssertEqual(set.count, 2)
    }
}
