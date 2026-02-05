import XCTest
@testable import Claude_Code_Watcher

final class TimeFormatterTests: XCTestCase {

    // MARK: - formatElapsedTime Tests

    func testFormatElapsedTime_Zero() {
        let result = TimeFormatter.formatElapsedTime(0)
        XCTAssertEqual(result, "00:00:00")
    }

    func testFormatElapsedTime_OneSecond() {
        let result = TimeFormatter.formatElapsedTime(1)
        XCTAssertEqual(result, "00:00:01")
    }

    func testFormatElapsedTime_OneMinute() {
        let result = TimeFormatter.formatElapsedTime(60)
        XCTAssertEqual(result, "00:01:00")
    }

    func testFormatElapsedTime_OneHour() {
        let result = TimeFormatter.formatElapsedTime(3600)
        XCTAssertEqual(result, "01:00:00")
    }

    func testFormatElapsedTime_Complex() {
        // 1時間1分1秒 = 3661秒
        let result = TimeFormatter.formatElapsedTime(3661)
        XCTAssertEqual(result, "01:01:01")
    }

    func testFormatElapsedTime_24Hours() {
        // 24時間 = 86400秒
        let result = TimeFormatter.formatElapsedTime(86400)
        XCTAssertEqual(result, "24:00:00")
    }

    func testFormatElapsedTime_NegativeValue() {
        // 負の値は0として扱う
        let result = TimeFormatter.formatElapsedTime(-100)
        XCTAssertEqual(result, "00:00:00")
    }

    // MARK: - formatElapsedTimeShort Tests

    func testFormatElapsedTimeShort_Seconds() {
        let result = TimeFormatter.formatElapsedTimeShort(45)
        XCTAssertEqual(result, "45s")
    }

    func testFormatElapsedTimeShort_Minutes() {
        let result = TimeFormatter.formatElapsedTimeShort(90)
        XCTAssertEqual(result, "1m 30s")
    }

    func testFormatElapsedTimeShort_Hours() {
        let result = TimeFormatter.formatElapsedTimeShort(3661)
        XCTAssertEqual(result, "1h 1m")
    }

    // MARK: - formatTime Tests

    func testFormatTime_ReturnsCorrectFormat() {
        let date = Date()
        let result = TimeFormatter.formatTime(date)

        // HH:mm:ss形式であることを確認
        let regex = try! NSRegularExpression(pattern: "^\\d{2}:\\d{2}:\\d{2}$")
        let range = NSRange(result.startIndex..., in: result)
        XCTAssertNotNil(regex.firstMatch(in: result, range: range))
    }
}
