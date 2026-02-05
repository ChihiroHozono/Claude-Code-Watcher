import XCTest
import SwiftUI
@testable import Claude_Code_Watcher

/// SessionState enumのユニットテスト
final class SessionStateTests: XCTestCase {

    // MARK: - Color Tests

    func testRunningStateColor() {
        // Given
        let state = SessionState.running

        // Then
        XCTAssertEqual(state.color, Color.green)
    }

    func testWaitingStateColor() {
        // Given
        let state = SessionState.waiting

        // Then
        XCTAssertEqual(state.color, Color.yellow)
    }

    func testIdleStateColor() {
        // Given
        let state = SessionState.idle

        // Then
        XCTAssertEqual(state.color, Color.gray)
    }

    func testTerminatedStateColor() {
        // Given
        let state = SessionState.terminated

        // Then
        XCTAssertEqual(state.color, Color.gray)
    }

    // MARK: - Icon Name Tests

    func testRunningStateIconName() {
        // Given
        let state = SessionState.running

        // Then
        XCTAssertEqual(state.iconName, "play.circle.fill")
    }

    func testWaitingStateIconName() {
        // Given
        let state = SessionState.waiting

        // Then
        XCTAssertEqual(state.iconName, "pause.circle.fill")
    }

    func testIdleStateIconName() {
        // Given
        let state = SessionState.idle

        // Then
        XCTAssertEqual(state.iconName, "checkmark.circle.fill")
    }

    func testTerminatedStateIconName() {
        // Given
        let state = SessionState.terminated

        // Then
        XCTAssertEqual(state.iconName, "xmark.circle.fill")
    }

    // MARK: - Display Text Tests

    func testRunningStateDisplayText() {
        // Given
        let state = SessionState.running

        // Then
        XCTAssertEqual(state.displayText, "Running")
    }

    func testWaitingStateDisplayText() {
        // Given
        let state = SessionState.waiting

        // Then
        XCTAssertEqual(state.displayText, "Waiting")
    }

    func testIdleStateDisplayText() {
        // Given
        let state = SessionState.idle

        // Then
        XCTAssertEqual(state.displayText, "Idle")
    }

    func testTerminatedStateDisplayText() {
        // Given
        let state = SessionState.terminated

        // Then
        XCTAssertEqual(state.displayText, "Terminated")
    }

    // MARK: - All Cases Tests

    func testAllCases() {
        // Given
        let allCases = SessionState.allCases

        // Then
        XCTAssertEqual(allCases.count, 4)
        XCTAssertTrue(allCases.contains(.running))
        XCTAssertTrue(allCases.contains(.waiting))
        XCTAssertTrue(allCases.contains(.idle))
        XCTAssertTrue(allCases.contains(.terminated))
    }
}
