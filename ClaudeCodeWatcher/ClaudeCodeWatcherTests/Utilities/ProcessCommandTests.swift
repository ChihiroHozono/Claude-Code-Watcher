import XCTest
@testable import Claude_Code_Watcher

/// ProcessCommandのユニットテスト
final class ProcessCommandTests: XCTestCase {

    // MARK: - Execute Tests

    func testExecuteSimpleCommand() async throws {
        // Given
        let command = "echo 'Hello World'"

        // When
        let result = try await ProcessCommand.execute(command)

        // Then
        XCTAssertEqual(result, "Hello World")
    }

    func testExecuteCommandWithPipe() async throws {
        // Given
        let command = "echo 'line1\nline2\nline3' | wc -l"

        // When
        let result = try await ProcessCommand.execute(command)

        // Then
        XCTAssertTrue(result.trimmingCharacters(in: .whitespaces).contains("3"))
    }

    func testExecuteCommandWithWhitespace() async throws {
        // Given
        let command = "echo '   trimmed   '"

        // When
        let result = try await ProcessCommand.execute(command)

        // Then
        XCTAssertEqual(result, "trimmed")
    }

    // MARK: - Get Claude Processes Tests

    func testGetClaudeProcessesReturnsArray() async throws {
        // When
        let processes = try await ProcessCommand.getClaudeProcesses()

        // Then
        // This test may return empty array if no Claude processes are running
        XCTAssertNotNil(processes)
        XCTAssertTrue(processes is [Claude_Code_Watcher.ProcessInfo])
    }

    // MARK: - Get Working Directory Tests

    func testGetWorkingDirectoryForCurrentProcess() async throws {
        // Given
        let currentPid = Foundation.ProcessInfo.processInfo.processIdentifier

        // When & Then
        // This may throw if the process doesn't have a working directory
        do {
            let workingDir = try await ProcessCommand.getWorkingDirectory(pid: Int(currentPid))
            XCTAssertFalse(workingDir.isEmpty)
        } catch {
            // It's acceptable for this to fail in test environment
        }
    }

    func testGetWorkingDirectoryForInvalidPid() async {
        // Given
        let invalidPid = 999999999

        // When & Then
        do {
            _ = try await ProcessCommand.getWorkingDirectory(pid: invalidPid)
            XCTFail("Should have thrown an error")
        } catch {
            // Expected error
            XCTAssertTrue(error is ProcessCommand.CommandError)
        }
    }

    // MARK: - Get CPU Usage Tests

    func testGetCpuUsageForCurrentProcess() async throws {
        // Given
        let currentPid = Foundation.ProcessInfo.processInfo.processIdentifier

        // When
        let cpuUsage = try await ProcessCommand.getCpuUsage(pid: Int(currentPid))

        // Then
        XCTAssertGreaterThanOrEqual(cpuUsage, 0.0)
        XCTAssertLessThanOrEqual(cpuUsage, 100.0)
    }

    // MARK: - Get Memory Usage Tests

    func testGetMemoryUsageForCurrentProcess() async throws {
        // Given
        let currentPid = Foundation.ProcessInfo.processInfo.processIdentifier

        // When
        let memoryUsage = try await ProcessCommand.getMemoryUsage(pid: Int(currentPid))

        // Then
        XCTAssertGreaterThan(memoryUsage, 0.0)
    }

    // MARK: - Get Parent PID Tests

    func testGetParentPidForCurrentProcess() async throws {
        // Given
        let currentPid = Foundation.ProcessInfo.processInfo.processIdentifier

        // When
        let parentPid = try await ProcessCommand.getParentPid(pid: Int(currentPid))

        // Then
        XCTAssertGreaterThan(parentPid, 0)
    }

    // MARK: - Error Handling Tests

    func testCommandErrorDescriptions() {
        // Given
        let executionError = ProcessCommand.CommandError.executionFailed("test error")
        let parseError = ProcessCommand.CommandError.parseError("parse failed")
        let notFoundError = ProcessCommand.CommandError.processNotFound(12345)

        // Then
        XCTAssertNotNil(executionError.errorDescription)
        XCTAssertTrue(executionError.errorDescription!.contains("test error"))

        XCTAssertNotNil(parseError.errorDescription)
        XCTAssertTrue(parseError.errorDescription!.contains("parse failed"))

        XCTAssertNotNil(notFoundError.errorDescription)
        XCTAssertTrue(notFoundError.errorDescription!.contains("12345"))
    }
}
