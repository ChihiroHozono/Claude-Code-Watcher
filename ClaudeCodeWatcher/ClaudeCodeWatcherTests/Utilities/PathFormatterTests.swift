import XCTest
@testable import Claude_Code_Watcher

final class PathFormatterTests: XCTestCase {

    // MARK: - replaceHomeDirectory Tests

    func testReplaceHomeDirectory_WithHomePrefix() {
        let home = NSHomeDirectory()
        let path = "\(home)/Projects/test"
        let result = PathFormatter.replaceHomeDirectory(path)
        XCTAssertEqual(result, "~/Projects/test")
    }

    func testReplaceHomeDirectory_WithoutHomePrefix() {
        let path = "/usr/local/bin"
        let result = PathFormatter.replaceHomeDirectory(path)
        XCTAssertEqual(result, "/usr/local/bin")
    }

    // MARK: - shortenPath Tests

    func testShortenPath_ShortPath() {
        let path = "~/Projects/test"
        let result = PathFormatter.shortenPath(path, maxLength: 40)
        XCTAssertEqual(result, "~/Projects/test")
    }

    func testShortenPath_LongPath() {
        let path = "~/Projects/very/long/path/to/some/project/directory"
        let result = PathFormatter.shortenPath(path, maxLength: 30)
        XCTAssertTrue(result.count <= 30)
        XCTAssertTrue(result.contains("..."))
    }

    // MARK: - extractProjectName Tests

    func testExtractProjectName_StandardPath() {
        let path = "/Users/user/Projects/my-project"
        let result = PathFormatter.extractProjectName(path)
        XCTAssertEqual(result, "my-project")
    }

    func testExtractProjectName_RootPath() {
        let path = "/"
        let result = PathFormatter.extractProjectName(path)
        XCTAssertEqual(result, "/")
    }

    // MARK: - expandPath Tests

    func testExpandPath_WithTilde() {
        let path = "~/Projects/test"
        let result = PathFormatter.expandPath(path)
        let home = NSHomeDirectory()
        XCTAssertEqual(result, "\(home)/Projects/test")
    }

    func testExpandPath_WithoutTilde() {
        let path = "/usr/local/bin"
        let result = PathFormatter.expandPath(path)
        XCTAssertEqual(result, "/usr/local/bin")
    }
}
