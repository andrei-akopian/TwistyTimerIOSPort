import XCTest
@testable import TwistyTimerCore

final class TimeFormatterTests: XCTestCase {
    func testConvertTimeToString() {
        XCTAssertEqual("--", TimeFormatter.convertTimeToString(0))
        XCTAssertEqual("DNF", TimeFormatter.convertTimeToString(TimeFormatter.timeDNF))
        XCTAssertEqual("5.43", TimeFormatter.convertTimeToString(5430))
        XCTAssertEqual("1.00", TimeFormatter.convertTimeToString(1005))
        XCTAssertEqual("1.00", TimeFormatter.convertTimeToString(1009))
        XCTAssertEqual("1.01", TimeFormatter.convertTimeToString(1010))
        XCTAssertEqual("12.05", TimeFormatter.convertTimeToString(12050))
        XCTAssertEqual("1:05.09", TimeFormatter.convertTimeToString(65090))
        XCTAssertEqual("1h 02:03.45", TimeFormatter.convertTimeToString(3_723_450))
        XCTAssertEqual("12", TimeFormatter.convertTimeToString(12340, format: .noMilli))
        XCTAssertEqual("1:05", TimeFormatter.convertTimeToString(65340, format: .noMilli))
        XCTAssertEqual("1m", TimeFormatter.convertTimeToString(65340, format: .large))
        XCTAssertEqual("1h 2m", TimeFormatter.convertTimeToString(3_725_000, format: .large))
    }

    func testParseTime() {
        XCTAssertEqual(83450, TimeFormatter.parseTime("1:23.45"))
        XCTAssertEqual(95680, TimeFormatter.parseTime("95.6789"))
        XCTAssertEqual(62420, TimeFormatter.parseTime(" 1:02.42 "))
        XCTAssertEqual(0, TimeFormatter.parseTime("1:65.00"))
        XCTAssertEqual(0, TimeFormatter.parseTime("invalid"))
        XCTAssertEqual(0, TimeFormatter.parseTime("NaN"))
        XCTAssertEqual(0, TimeFormatter.parseTime("1e100"))
    }

    func testParseAddedTime() {
        XCTAssertEqual(12340, TimeFormatter.parseAddedTime("12.34"))
        XCTAssertEqual(83450, TimeFormatter.parseAddedTime("1:23.45"))
        XCTAssertEqual(3_723_450, TimeFormatter.parseAddedTime("1h02:03.45"))
    }

    func testFormatManualEntryDigits() {
        XCTAssertEqual("", TimeFormatter.formatManualEntryDigits(""))
        XCTAssertEqual("0.01", TimeFormatter.formatManualEntryDigits("1"))
        XCTAssertEqual("0.12", TimeFormatter.formatManualEntryDigits("12"))
        XCTAssertEqual("1.23", TimeFormatter.formatManualEntryDigits("123"))
        XCTAssertEqual("12.34", TimeFormatter.formatManualEntryDigits("1234"))
        XCTAssertEqual("1:23.45", TimeFormatter.formatManualEntryDigits("12345"))
        XCTAssertEqual("12:34.56", TimeFormatter.formatManualEntryDigits("123456"))
        XCTAssertEqual("1h23:45.67", TimeFormatter.formatManualEntryDigits("1234567"))
        XCTAssertEqual("12h34:56.78", TimeFormatter.formatManualEntryDigits("12345678"))
    }

    func testApplyRotationForAlgorithm() {
        XCTAssertEqual("F U F'", TimeFormatter.applyRotationForAlgorithm("R U R'", rotation: "y"))
        XCTAssertEqual("B U B'", TimeFormatter.applyRotationForAlgorithm("R U R'", rotation: "y'"))
        XCTAssertEqual("L U L'", TimeFormatter.applyRotationForAlgorithm("R U R'", rotation: "y2"))
        XCTAssertEqual("R U R'", TimeFormatter.applyRotationForAlgorithm("R U R'", rotation: ""))
    }
}
