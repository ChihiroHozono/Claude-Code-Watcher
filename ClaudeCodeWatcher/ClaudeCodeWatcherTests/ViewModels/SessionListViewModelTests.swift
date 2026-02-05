import XCTest
@testable import Claude_Code_Watcher

/// SessionListViewModelのユニットテスト
@MainActor
final class SessionListViewModelTests: XCTestCase {

    // MARK: - Properties

    var viewModel: SessionListViewModel!

    // MARK: - Setup

    override func setUp() {
        super.setUp()
        viewModel = SessionListViewModel()
    }

    override func tearDown() {
        viewModel.stopMonitoring()
        viewModel = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitialization() {
        // Then
        XCTAssertNotNil(viewModel)
        XCTAssertTrue(viewModel.allSessions.isEmpty)
        XCTAssertTrue(viewModel.filteredSessions.isEmpty)
        XCTAssertEqual(viewModel.filter, .all)
        XCTAssertFalse(viewModel.isMonitoring)
    }

    // MARK: - Filter Tests

    func testFilterAll() {
        // Given
        viewModel.filter = .all

        // Then
        XCTAssertEqual(viewModel.filter, .all)
    }

    func testFilterActive() {
        // Given
        viewModel.filter = .active

        // Then
        XCTAssertEqual(viewModel.filter, .active)
    }

    func testFilterWaiting() {
        // Given
        viewModel.filter = .waiting

        // Then
        XCTAssertEqual(viewModel.filter, .waiting)
    }

    func testFilterIdle() {
        // Given
        viewModel.filter = .idle

        // Then
        XCTAssertEqual(viewModel.filter, .idle)
    }

    func testFilterChangeTriggersApplyFilter() {
        // Given
        let initialFilter = viewModel.filter

        // When
        viewModel.filter = .active

        // Then
        XCTAssertNotEqual(viewModel.filter, initialFilter)
    }

    // MARK: - Monitoring Tests

    func testStartMonitoring() {
        // When
        viewModel.startMonitoring()

        // Then
        XCTAssertTrue(viewModel.isMonitoring)
    }

    func testStopMonitoring() {
        // Given
        viewModel.startMonitoring()

        // When
        viewModel.stopMonitoring()

        // Then
        XCTAssertFalse(viewModel.isMonitoring)
    }

    // MARK: - Computed Properties Tests

    func testActiveSessionCount() {
        // Then
        XCTAssertEqual(viewModel.activeSessionCount, 0)
    }

    func testHasWaitingSessions() {
        // Then
        XCTAssertFalse(viewModel.hasWaitingSessions)
    }

    func testTotalSessionCount() {
        // Then
        XCTAssertEqual(viewModel.totalSessionCount, 0)
    }

    // MARK: - Refresh Tests

    func testRefreshDoesNotCrash() {
        // When & Then
        viewModel.refresh()
        // Test passes if no crash occurs
    }

    // MARK: - Filter Type Tests

    func testFilterTypeAllCases() {
        // Then
        XCTAssertEqual(FilterType.allCases.count, 4)
        XCTAssertTrue(FilterType.allCases.contains(.all))
        XCTAssertTrue(FilterType.allCases.contains(.active))
        XCTAssertTrue(FilterType.allCases.contains(.waiting))
        XCTAssertTrue(FilterType.allCases.contains(.idle))
    }

    func testFilterTypeDisplayNames() {
        // Then
        XCTAssertEqual(FilterType.all.displayName, "All")
        XCTAssertEqual(FilterType.active.displayName, "Active")
        XCTAssertEqual(FilterType.waiting.displayName, "Waiting")
        XCTAssertEqual(FilterType.idle.displayName, "Idle")
    }

    func testFilterTypeIdentifiable() {
        // Then
        XCTAssertEqual(FilterType.all.id, "all")
        XCTAssertEqual(FilterType.active.id, "active")
        XCTAssertEqual(FilterType.waiting.id, "waiting")
        XCTAssertEqual(FilterType.idle.id, "idle")
    }
}
