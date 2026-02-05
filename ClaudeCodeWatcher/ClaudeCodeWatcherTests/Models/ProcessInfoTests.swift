import XCTest
@testable import Claude_Code_Watcher

/// ProcessInfo構造体のユニットテスト
final class ProcessInfoTests: XCTestCase {

    // MARK: - Initialization Tests

    func testInitialization() {
        // Given
        let pid = 12345
        let processName = "claude"
        let parentPid = 1234
        let cpuUsage = 25.5
        let memoryUsage = 128.0

        // When
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: pid,
            processName: processName,
            parentPid: parentPid,
            cpuUsage: cpuUsage,
            memoryUsage: memoryUsage
        )

        // Then
        XCTAssertEqual(processInfo.pid, pid)
        XCTAssertEqual(processInfo.processName, processName)
        XCTAssertEqual(processInfo.parentPid, parentPid)
        XCTAssertEqual(processInfo.cpuUsage, cpuUsage)
        XCTAssertEqual(processInfo.memoryUsage, memoryUsage)
    }

    func testDefaultLaunchTime() {
        // Given & When
        let before = Date()
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234
        )
        let after = Date()

        // Then
        XCTAssertGreaterThanOrEqual(processInfo.launchTime, before)
        XCTAssertLessThanOrEqual(processInfo.launchTime, after)
    }

    // MARK: - CPU Usage Validation Tests

    func testCpuUsageClampedToMaximum() {
        // Given
        let excessiveCpuUsage = 150.0

        // When
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            cpuUsage: excessiveCpuUsage
        )

        // Then
        XCTAssertEqual(processInfo.cpuUsage, 100.0)
    }

    func testCpuUsageClampedToMinimum() {
        // Given
        let negativeCpuUsage = -10.0

        // When
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            cpuUsage: negativeCpuUsage
        )

        // Then
        XCTAssertEqual(processInfo.cpuUsage, 0.0)
    }

    func testValidCpuUsageRange() {
        // Given
        let validCpuUsage = 50.0

        // When
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            cpuUsage: validCpuUsage
        )

        // Then
        XCTAssertEqual(processInfo.cpuUsage, validCpuUsage)
    }

    // MARK: - Memory Usage Validation Tests

    func testMemoryUsageClampedToMinimum() {
        // Given
        let negativeMemoryUsage = -50.0

        // When
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            memoryUsage: negativeMemoryUsage
        )

        // Then
        XCTAssertEqual(processInfo.memoryUsage, 0.0)
    }

    func testValidMemoryUsage() {
        // Given
        let validMemoryUsage = 256.0

        // When
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            memoryUsage: validMemoryUsage
        )

        // Then
        XCTAssertEqual(processInfo.memoryUsage, validMemoryUsage)
    }

    // MARK: - Equatable Tests

    func testEquatableWithSamePid() {
        // Given
        let processInfo1 = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234,
            cpuUsage: 25.0,
            memoryUsage: 128.0
        )
        let processInfo2 = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "different",
            parentPid: 5678,
            cpuUsage: 50.0,
            memoryUsage: 256.0
        )

        // Then
        XCTAssertEqual(processInfo1, processInfo2)
    }

    func testEquatableWithDifferentPid() {
        // Given
        let processInfo1 = Claude_Code_Watcher.ProcessInfo(
            pid: 12345,
            processName: "claude",
            parentPid: 1234
        )
        let processInfo2 = Claude_Code_Watcher.ProcessInfo(
            pid: 54321,
            processName: "claude",
            parentPid: 1234
        )

        // Then
        XCTAssertNotEqual(processInfo1, processInfo2)
    }

    // MARK: - Identifiable Tests

    func testIdentifiableId() {
        // Given
        let pid = 12345
        let processInfo = Claude_Code_Watcher.ProcessInfo(
            pid: pid,
            processName: "claude",
            parentPid: 1234
        )

        // Then
        XCTAssertEqual(processInfo.id, pid)
    }
}
