import XCTest
@testable import Claude_Code_Watcher

/// StateDetectorServiceのユニットテスト
final class StateDetectorServiceTests: XCTestCase {

    // MARK: - Running State Tests

    func testHighCpuUsageReturnsRunning() {
        // Given
        let cpuUsage = 10.0 // Above running threshold (5%)

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        XCTAssertEqual(state, .running)
    }

    func testVeryHighCpuUsageReturnsRunning() {
        // Given
        let cpuUsage = 95.0

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        XCTAssertEqual(state, .running)
    }

    func testBorderlineCpuUsageForRunning() {
        // Given
        let cpuUsage = 5.1 // Just above threshold

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        XCTAssertEqual(state, .running)
    }

    // MARK: - Idle State Tests

    func testLowCpuUsageReturnsIdle() {
        // Given
        let cpuUsage = 0.5 // Below idle threshold (1%)

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        XCTAssertEqual(state, .idle)
    }

    func testZeroCpuUsageReturnsIdle() {
        // Given
        let cpuUsage = 0.0

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        XCTAssertEqual(state, .idle)
    }

    func testBorderlineCpuUsageForIdle() {
        // Given
        let cpuUsage = 0.9 // Just below idle threshold

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        XCTAssertEqual(state, .idle)
    }

    // MARK: - Middle Range Tests

    func testMiddleCpuUsageReturnsIdle() {
        // Given
        // CPU usage between idle and running thresholds
        let cpuUsage = 3.0 // Between 1% and 5%

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        // Current implementation returns idle for middle range
        XCTAssertEqual(state, .idle)
    }

    // MARK: - Threshold Boundary Tests

    func testExactRunningThreshold() {
        // Given
        let cpuUsage = 5.0 // Exact threshold

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        // At exactly 5%, should be idle (threshold is >5%)
        XCTAssertEqual(state, .idle)
    }

    func testExactIdleThreshold() {
        // Given
        let cpuUsage = 1.0 // Exact idle threshold

        // When
        let state = StateDetectorService.detectState(cpuUsage: cpuUsage, ioWaiting: false)

        // Then
        // At exactly 1%, should be idle (threshold is <1%)
        XCTAssertEqual(state, .idle)
    }
}
