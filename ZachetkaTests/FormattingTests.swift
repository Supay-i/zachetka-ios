import XCTest
@testable import Zachetka

/// Числа, склонения слов, разбор ввода и даты по-русски
final class FormattingTests: XCTestCase {

    // MARK: Числа

    func testNumberUsesCommaAndDropsTrailingZero() {
        XCTAssertEqual(Fmt.number(7), "7")
        XCTAssertEqual(Fmt.number(0), "0")
        XCTAssertEqual(Fmt.number(100), "100")
        XCTAssertEqual(Fmt.number(7.5), "7,5")
        XCTAssertEqual(Fmt.number(12.5), "12,5")
    }

    func testNumberRoundsToOneDecimal() {
        XCTAssertEqual(Fmt.number(7.04), "7")
        XCTAssertEqual(Fmt.number(7.46), "7,5")
    }

    // MARK: Слово «балл»

    func testBallsWordAgreesWithNumber() {
        let expected: [(Double, String)] = [
            (0, "баллов"), (1, "балл"), (2, "балла"), (3, "балла"), (4, "балла"), (5, "баллов"),
            (11, "баллов"), (12, "баллов"), (13, "баллов"), (14, "баллов"),
            (21, "балл"), (22, "балла"), (25, "баллов"),
            (100, "баллов"), (101, "балл"), (111, "баллов"),
            (1.5, "балла"), (0.5, "балла")
        ]
        for (value, word) in expected {
            XCTAssertEqual(Fmt.ballsWord(value), word, "для значения \(value)")
        }
    }

    func testPointsCombinesNumberAndWord() {
        XCTAssertEqual(Fmt.points(1), "1 балл")
        XCTAssertEqual(Fmt.points(4), "4 балла")
        XCTAssertEqual(Fmt.points(0), "0 баллов")
        XCTAssertEqual(Fmt.points(21), "21 балл")
        XCTAssertEqual(Fmt.points(25), "25 баллов")
        XCTAssertEqual(Fmt.points(7.5), "7,5 балла")
    }

    // MARK: Слово «день»

    func testDaysWordAgreesWithNumber() {
        let expected: [(Int, String)] = [
            (0, "дней"), (1, "день"), (2, "дня"), (4, "дня"), (5, "дней"),
            (11, "дней"), (12, "дней"), (14, "дней"),
            (21, "день"), (22, "дня"), (100, "дней"),
            (-1, "день"), (-3, "дня")
        ]
        for (value, word) in expected {
            XCTAssertEqual(Fmt.daysWord(value), word, "для значения \(value)")
        }
    }

    // MARK: Разбор того, что ввёл пользователь

    func testParseAcceptsCommaAndDot() {
        XCTAssertEqual(Fmt.parse("7"), 7)
        XCTAssertEqual(Fmt.parse("7,5"), 7.5)
        XCTAssertEqual(Fmt.parse("7.5"), 7.5)
        XCTAssertEqual(Fmt.parse("0"), 0)
    }

    func testParseIgnoresSpaces() {
        XCTAssertEqual(Fmt.parse("  12  "), 12)
        XCTAssertEqual(Fmt.parse("1 000"), 1000)
        XCTAssertEqual(Fmt.parse("1\u{00A0}000"), 1000)
    }

    func testParseKeepsSignSoValidationCanRejectIt() {
        XCTAssertEqual(Fmt.parse("-5"), -5)
    }

    func testParseRejectsGarbage() {
        let bad = ["", "   ", "abc", "1,2,3", "7,5,", "inf", "nan", "1e", "--1", "5 баллов"]
        for text in bad {
            XCTAssertNil(Fmt.parse(text), "«\(text)» не должно разбираться как число")
        }
    }

    func testParseOfFormattedNumberGivesBackSameValue() {
        for value in [0.0, 1, 7.5, 12.5, 60, 100] {
            XCTAssertEqual(Fmt.parse(Fmt.number(value)), value)
        }
    }

    // MARK: Даты

    func testDayIsInRussianGenitive() {
        XCTAssertEqual(Fmt.day(makeDate(2026, 11, 12)), "12 ноября")
        XCTAssertEqual(Fmt.day(makeDate(2027, 1, 1)), "1 января")
        XCTAssertEqual(Fmt.day(makeDate(2026, 3, 8)), "8 марта")
    }

    func testDaysFromTodayIgnoresTimeOfDay() {
        let now = makeDate(2026, 11, 12, 15, 30)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 11, 12, 0, 5), now: now), 0)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 11, 12, 23, 59), now: now), 0)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 11, 13, 0, 0), now: now), 1)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 11, 11, 23, 59), now: now), -1)
    }

    func testDaysFromTodayAcrossMonths() {
        let now = makeDate(2026, 11, 12)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 11, 22), now: now), 10)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 11, 30), now: now), 18)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 12, 12), now: now), 30)
        XCTAssertEqual(Fmt.daysFromToday(makeDate(2026, 10, 12), now: now), -31)
    }

    func testRelativeWording() {
        let now = makeDate(2026, 11, 12, 10, 0)
        let expected: [(Int, String)] = [
            (0, "сегодня"),
            (1, "завтра"),
            (-1, "вчера"),
            (2, "через 2 дня"),
            (5, "через 5 дней"),
            (21, "через 21 день"),
            (-3, "просрочено на 3 дня"),
            (-5, "просрочено на 5 дней"),
            (-21, "просрочено на 21 день")
        ]
        for (offset, text) in expected {
            XCTAssertEqual(Fmt.relative(shifted(now, days: offset), now: now), text, "для сдвига \(offset)")
        }
    }
}
