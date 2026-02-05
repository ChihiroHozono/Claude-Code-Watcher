import XCTest
@testable import Claude_Code_Watcher

/// TerminalApp enumのユニットテスト
final class TerminalAppTests: XCTestCase {

    // MARK: - Bundle Identifier Tests

    func testTerminalBundleIdentifier() {
        XCTAssertEqual(TerminalApp.terminal.bundleIdentifier, "com.apple.Terminal")
    }

    func testWarpBundleIdentifier() {
        XCTAssertEqual(TerminalApp.warp.bundleIdentifier, "dev.warp.Warp-Stable")
    }

    func testCursorBundleIdentifier() {
        XCTAssertEqual(TerminalApp.cursor.bundleIdentifier, "com.todesktop.230313mzl4w4u92")
    }

    func testITerm2BundleIdentifier() {
        XCTAssertEqual(TerminalApp.iterm2.bundleIdentifier, "com.googlecode.iterm2")
    }

    // MARK: - Display Name Tests

    func testTerminalDisplayName() {
        XCTAssertEqual(TerminalApp.terminal.displayName, "Terminal.app")
    }

    func testWarpDisplayName() {
        XCTAssertEqual(TerminalApp.warp.displayName, "Warp")
    }

    func testCursorDisplayName() {
        XCTAssertEqual(TerminalApp.cursor.displayName, "Cursor")
    }

    func testITerm2DisplayName() {
        XCTAssertEqual(TerminalApp.iterm2.displayName, "iTerm2")
    }

    // MARK: - Launch Command Tests

    func testTerminalLaunchCommand() {
        XCTAssertEqual(TerminalApp.terminal.launchCommand, "open -a Terminal")
    }

    func testWarpLaunchCommand() {
        XCTAssertEqual(TerminalApp.warp.launchCommand, "open -a Warp")
    }

    func testCursorLaunchCommand() {
        XCTAssertEqual(TerminalApp.cursor.launchCommand, "cursor")
    }

    func testITerm2LaunchCommand() {
        XCTAssertEqual(TerminalApp.iterm2.launchCommand, "open -a iTerm")
    }

    // MARK: - AppleScript Support Tests

    func testTerminalSupportsAppleScript() {
        XCTAssertTrue(TerminalApp.terminal.supportsAppleScript)
    }

    func testWarpSupportsAppleScript() {
        XCTAssertFalse(TerminalApp.warp.supportsAppleScript)
    }

    func testCursorSupportsAppleScript() {
        XCTAssertFalse(TerminalApp.cursor.supportsAppleScript)
    }

    func testITerm2SupportsAppleScript() {
        XCTAssertTrue(TerminalApp.iterm2.supportsAppleScript)
    }

    // MARK: - From Process Name Tests

    func testFromProcessNameTerminal() {
        XCTAssertEqual(TerminalApp.from(processName: "Terminal"), .terminal)
        XCTAssertEqual(TerminalApp.from(processName: "/Applications/Utilities/Terminal.app"), .terminal)
        XCTAssertEqual(TerminalApp.from(processName: "terminal"), .terminal)
    }

    func testFromProcessNameWarp() {
        XCTAssertEqual(TerminalApp.from(processName: "Warp"), .warp)
        XCTAssertEqual(TerminalApp.from(processName: "/Applications/Warp.app/Contents/MacOS/stable"), .warp)
        XCTAssertEqual(TerminalApp.from(processName: "warp"), .warp)
    }

    func testFromProcessNameCursor() {
        XCTAssertEqual(TerminalApp.from(processName: "Cursor"), .cursor)
        XCTAssertEqual(TerminalApp.from(processName: "Cursor Helper: terminal pty-host"), .cursor)
        XCTAssertEqual(TerminalApp.from(processName: "/Applications/Cursor.app/Contents/MacOS/Cursor"), .cursor)
    }

    func testFromProcessNameITerm() {
        XCTAssertEqual(TerminalApp.from(processName: "iTerm2"), .iterm2)
        XCTAssertEqual(TerminalApp.from(processName: "iterm"), .iterm2)
        XCTAssertEqual(TerminalApp.from(processName: "/Applications/iTerm.app"), .iterm2)
    }

    func testFromProcessNameUnknown() {
        XCTAssertNil(TerminalApp.from(processName: "unknown"))
        XCTAssertNil(TerminalApp.from(processName: "zsh"))
        XCTAssertNil(TerminalApp.from(processName: "bash"))
    }

    func testFromProcessNameExcludesWatcher() {
        // "Claude Code Watcher" should not match "Terminal"
        XCTAssertNil(TerminalApp.from(processName: "Claude Code Watcher"))
    }

    // MARK: - From Bundle Identifier Tests

    func testFromBundleIdentifierTerminal() {
        XCTAssertEqual(TerminalApp.from(bundleIdentifier: "com.apple.Terminal"), .terminal)
    }

    func testFromBundleIdentifierWarp() {
        XCTAssertEqual(TerminalApp.from(bundleIdentifier: "dev.warp.Warp-Stable"), .warp)
    }

    func testFromBundleIdentifierCursor() {
        XCTAssertEqual(TerminalApp.from(bundleIdentifier: "com.todesktop.230313mzl4w4u92"), .cursor)
    }

    func testFromBundleIdentifierITerm2() {
        XCTAssertEqual(TerminalApp.from(bundleIdentifier: "com.googlecode.iterm2"), .iterm2)
    }

    func testFromBundleIdentifierUnknown() {
        XCTAssertNil(TerminalApp.from(bundleIdentifier: "com.unknown.app"))
    }

    // MARK: - All Cases Tests

    func testAllCases() {
        let allCases = TerminalApp.allCases
        XCTAssertEqual(allCases.count, 4)
        XCTAssertTrue(allCases.contains(.terminal))
        XCTAssertTrue(allCases.contains(.warp))
        XCTAssertTrue(allCases.contains(.cursor))
        XCTAssertTrue(allCases.contains(.iterm2))
    }

    // MARK: - Identifiable Tests

    func testIdentifiable() {
        XCTAssertEqual(TerminalApp.terminal.id, "terminal")
        XCTAssertEqual(TerminalApp.warp.id, "warp")
        XCTAssertEqual(TerminalApp.cursor.id, "cursor")
        XCTAssertEqual(TerminalApp.iterm2.id, "iterm2")
    }

    // MARK: - Codable Tests

    func testCodable() throws {
        // Given
        let original = TerminalApp.warp

        // When
        let encoder = JSONEncoder()
        let data = try encoder.encode(original)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(TerminalApp.self, from: data)

        // Then
        XCTAssertEqual(original, decoded)
    }
}
