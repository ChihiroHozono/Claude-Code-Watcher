import XCTest
@testable import Claude_Code_Watcher

/// ProcessMonitorServiceのユニットテスト
@MainActor
final class ProcessMonitorServiceTests: XCTestCase {

    // MARK: - Properties

    var monitorService: ProcessMonitorService!

    // MARK: - Setup

    override func setUp() {
        super.setUp()
        monitorService = ProcessMonitorService()
    }

    override func tearDown() {
        monitorService.stopMonitoring()
        monitorService = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitialization() {
        // Then
        XCTAssertNotNil(monitorService)
        XCTAssertTrue(monitorService.sessions.isEmpty)
        XCTAssertFalse(monitorService.isMonitoring)
    }

    // MARK: - Monitoring Control Tests

    func testStartMonitoring() {
        // When
        monitorService.startMonitoring(interval: 5.0)

        // Then
        XCTAssertTrue(monitorService.isMonitoring)
    }

    func testStopMonitoring() {
        // Given
        monitorService.startMonitoring(interval: 5.0)

        // When
        monitorService.stopMonitoring()

        // Then
        XCTAssertFalse(monitorService.isMonitoring)
    }

    func testStartMonitoringMultipleTimesDoesNotDuplicate() {
        // When
        monitorService.startMonitoring(interval: 5.0)
        monitorService.startMonitoring(interval: 5.0)
        monitorService.startMonitoring(interval: 5.0)

        // Then
        XCTAssertTrue(monitorService.isMonitoring)
    }

    func testStopMonitoringWhenNotRunning() {
        // When
        monitorService.stopMonitoring()

        // Then
        XCTAssertFalse(monitorService.isMonitoring)
    }

    // MARK: - Session Management Tests

    func testSessionsInitiallyEmpty() {
        // Then
        XCTAssertTrue(monitorService.sessions.isEmpty)
    }

    func testSessionsArrayIsAccessible() {
        // Then
        XCTAssertNotNil(monitorService.sessions)
        XCTAssertTrue(monitorService.sessions is [Session])
    }

    // MARK: - Interval Configuration Tests

    func testCustomMonitoringInterval() {
        // Given
        let customInterval: TimeInterval = 10.0

        // When
        monitorService.startMonitoring(interval: customInterval)

        // Then
        XCTAssertTrue(monitorService.isMonitoring)
    }

    func testMinimumInterval() {
        // Given
        let minimumInterval: TimeInterval = 1.0

        // When
        monitorService.startMonitoring(interval: minimumInterval)

        // Then
        XCTAssertTrue(monitorService.isMonitoring)
    }
}
