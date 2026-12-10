import XCTest
@testable import Zachetka

/// Расчёт стипендии по всем предметам
final class StipendTests: XCTestCase {

    // Уже набрано 90 из 100, оценено всё
    private let strong = makeSubject("Сильный", works: [makeWork(100, earned: 90)])
    // Набрано 40 из 60 оценённых, ещё можно получить 40
    private let middle = makeSubject("Средний", works: [makeWork(60, earned: 40), makeWork(40)])
    // Набрано 30 из 100, оценено всё, исправить уже нечем
    private let failed = makeSubject("Провальный", works: [makeWork(100, earned: 30)])

    func testNoSubjectsMeansNoData() {
        let report = StipendReport(subjects: [], target: .good)
        XCTAssertEqual(report.overall, .noData)
        XCTAssertTrue(report.items.isEmpty)
        XCTAssertEqual(report.headline, "Добавьте предметы и работы, и приложение всё посчитает")
    }

    func testAllThresholdsReached() {
        let report = StipendReport(subjects: [strong], target: .good)
        XCTAssertEqual(report.overall, .achieved)
        XCTAssertTrue(report.lostItems.isEmpty)
        XCTAssertTrue(report.possibleItems.isEmpty)
        XCTAssertEqual(report.totalNeed, 0)
        XCTAssertEqual(report.headline, "Условия выполняются по всем предметам")
    }

    func testPossibleWhenSomethingStillCanBeEarned() throws {
        let report = StipendReport(subjects: [strong, middle], target: .good)
        XCTAssertEqual(report.overall, .possible)
        XCTAssertEqual(report.possibleItems.count, 1)
        XCTAssertEqual(report.totalNeed, 25)
        XCTAssertEqual(report.headline, "Возможна, нужно ещё 25 баллов (предметов: 1)")

        let item = try XCTUnwrap(report.possibleItems.first)
        XCTAssertEqual(item.subject.name, "Средний")
        XCTAssertEqual(item.threshold, 65)
        XCTAssertEqual(item.need, 25)
        XCTAssertEqual(try XCTUnwrap(item.share), 0.625, accuracy: 0.0001)
    }

    func testLostWhenThresholdIsOutOfReach() {
        // для повышенной стипендии «Среднему» нужно 85, а максимум 80
        let report = StipendReport(subjects: [strong, middle], target: .excellent)
        XCTAssertEqual(report.overall, .lost)
        XCTAssertEqual(report.lostItems.map { $0.subject.name }, ["Средний"])
        XCTAssertEqual(report.headline, "Под угрозой, не хватает баллов по предметам: 1")
    }

    func testLostBeatsPossible() {
        let report = StipendReport(subjects: [middle, failed], target: .good)
        XCTAssertEqual(report.overall, .lost)
        XCTAssertEqual(report.lostItems.count, 1)
        XCTAssertEqual(report.possibleItems.count, 1)
    }

    func testTargetSwitchesThreshold() {
        let good = StipendReport(subjects: [strong], target: .good)
        let excellent = StipendReport(subjects: [strong], target: .excellent)
        XCTAssertEqual(good.items.first?.threshold, 65)
        XCTAssertEqual(excellent.items.first?.threshold, 85)
        XCTAssertEqual(excellent.overall, .achieved)   // 90 хватает и на повышенную
    }

    func testEachSubjectUsesItsOwnScale() {
        let scale = GradeScale(satisfactory: 55, good: 70, excellent: 90, automatic: 60)
        let subject = makeSubject(scale: scale, works: [makeWork(100, earned: 68)])

        let good = StipendReport(subjects: [subject], target: .good)
        XCTAssertEqual(good.items.first?.threshold, 70)
        XCTAssertEqual(good.overall, .lost)   // 68 меньше 70, а оставшихся работ нет

        let excellent = StipendReport(subjects: [subject], target: .excellent)
        XCTAssertEqual(excellent.items.first?.threshold, 90)
    }

    func testExactThresholdCounts() {
        let subject = makeSubject(works: [makeWork(100, earned: 65)])
        XCTAssertEqual(StipendReport(subjects: [subject], target: .good).overall, .achieved)
        XCTAssertEqual(StipendReport(subjects: [subject], target: .excellent).overall, .lost)
    }

    func testSubjectsWithoutWorksAreIgnored() {
        let empty = makeSubject("Пустой", works: [])

        let mixed = StipendReport(subjects: [strong, empty], target: .good)
        XCTAssertEqual(mixed.items.count, 1)
        XCTAssertEqual(mixed.overall, .achieved)

        let onlyEmpty = StipendReport(subjects: [empty], target: .good)
        XCTAssertEqual(onlyEmpty.overall, .noData)
    }

    func testItemsKeepSubjectOrderAndIdentity() {
        let report = StipendReport(subjects: [middle, strong, failed], target: .good)
        XCTAssertEqual(report.items.map { $0.subject.name }, ["Средний", "Сильный", "Провальный"])
        XCTAssertEqual(report.items.map { $0.id }, [middle.id, strong.id, failed.id])
    }

    func testItemDetailTexts() throws {
        let good = StipendReport(subjects: [strong, middle], target: .good)
        XCTAssertEqual(good.items[0].detail, "Порог 65 выполнен, набрано 90")
        XCTAssertEqual(good.items[1].detail, "Нужно ещё 25 баллов из 40 возможных")

        let excellent = StipendReport(subjects: [middle], target: .excellent)
        XCTAssertEqual(try XCTUnwrap(excellent.items.first).detail,
                       "Не хватит даже при максимуме: можно набрать 80, нужно 85")
    }

    func testStipendTargetTexts() {
        XCTAssertEqual(StipendTarget.good.title, "Обычная")
        XCTAssertEqual(StipendTarget.excellent.title, "Повышенная")
        XCTAssertEqual(StipendTarget.allCases.count, 2)
        for target in StipendTarget.allCases {
            XCTAssertFalse(target.explanation.isEmpty)
        }
    }
}
