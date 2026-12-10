import XCTest
@testable import Zachetka

/// Шаблон работ при создании предмета и пример данных
final class TemplateTests: XCTestCase {

    func testTemplateAddsUpToHundredPoints() {
        let works = Subject.templateWorks()
        XCTAssertEqual(works.count, 8)
        XCTAssertEqual(works.map { $0.maxPoints }.reduce(0, +), 100)
    }

    func testTemplateComposition() {
        let works = Subject.templateWorks()
        XCTAssertEqual(works.filter { $0.kind == .lab }.count, 4)
        XCTAssertEqual(works.filter { $0.kind == .test }.count, 2)
        XCTAssertEqual(works.filter { $0.kind == .attendance }.count, 1)
        XCTAssertEqual(works.filter { $0.kind == .exam }.count, 1)
        XCTAssertEqual(works.first?.title, "Лабораторная 1")
        XCTAssertEqual(works.last?.title, "Экзамен")
    }

    func testTemplateWorksStartEmpty() {
        for work in Subject.templateWorks() {
            XCTAssertNil(work.earnedPoints)
            XCTAssertNil(work.earnedDate)
            XCTAssertNil(work.deadline)
            XCTAssertNil(work.reminderDaysBefore)
        }
    }

    func testEveryCallGivesNewIdentifiers() {
        let first = Set(Subject.templateWorks().map { $0.id })
        let second = Set(Subject.templateWorks().map { $0.id })
        XCTAssertEqual(first.count, 8)
        XCTAssertTrue(first.isDisjoint(with: second))
    }

    func testWorkKindsHaveTitlesAndIcons() {
        XCTAssertEqual(WorkKind.allCases.count, 6)
        XCTAssertEqual(Set(WorkKind.allCases.map { $0.id }).count, 6)
        for kind in WorkKind.allCases {
            XCTAssertFalse(kind.title.isEmpty, "у \(kind) нет названия")
            XCTAssertFalse(kind.icon.isEmpty, "у \(kind) нет значка")
        }
    }

    func testDefaultSettings() {
        let settings = AppSettings()
        XCTAssertEqual(settings.stipendTarget, .good)
        XCTAssertTrue(settings.notificationsEnabled)
        XCTAssertEqual(settings.reminderHour, 9)
        XCTAssertEqual(settings.defaultScale, GradeScale())
    }
}

final class DemoDataTests: XCTestCase {
    private let today = makeDate(2026, 11, 12, 15, 30)

    private func demo() -> [Subject] {
        return DemoData.subjects(today: today)
    }

    private func subject(_ name: String) throws -> Subject {
        return try XCTUnwrap(demo().first { $0.name == name }, "нет предмета «\(name)»")
    }

    func testFourSubjectsWithDistinctColors() {
        let subjects = demo()
        XCTAssertEqual(subjects.map { $0.name }, ["Математика", "Программирование", "Физика", "Английский язык"])
        XCTAssertEqual(Set(subjects.map { $0.colorIndex }).count, 4)
        XCTAssertEqual(Set(subjects.map { $0.id }).count, 4)
    }

    func testEverySubjectHasHundredPoints() {
        for subject in demo() {
            XCTAssertEqual(subject.stats.maxTotal, 100, subject.name)
            XCTAssertTrue(subject.scale.isValid, subject.name)
        }
    }

    func testWorkIdentifiersAreUnique() {
        let all = demo().flatMap { $0.works }
        XCTAssertEqual(Set(all.map { $0.id }).count, all.count)
    }

    func testDemoDataIsInternallyConsistent() {
        for subject in demo() {
            for work in subject.works {
                if let earned = work.earnedPoints {
                    XCTAssertLessThanOrEqual(earned, work.maxPoints, "\(subject.name): \(work.title)")
                    XCTAssertGreaterThanOrEqual(earned, 0)
                    let date = work.earnedDate
                    XCTAssertNotNil(date, "оценённая работа без даты: \(work.title)")
                    if let date = date {
                        XCTAssertLessThanOrEqual(Fmt.daysFromToday(date, now: today), 0, "оценка из будущего: \(work.title)")
                    }
                    XCTAssertNil(work.deadline, "у оценённой работы не должно быть срока: \(work.title)")
                } else {
                    XCTAssertNil(work.earnedDate)
                }
                if work.reminderDaysBefore != nil {
                    XCTAssertNotNil(work.deadline, "напоминание без срока: \(work.title)")
                }
                if let deadline = work.deadline {
                    XCTAssertGreaterThanOrEqual(Fmt.daysFromToday(deadline, now: today), 0, "срок в прошлом: \(work.title)")
                }
            }
        }
    }

    func testDatesAreRelativeToGivenToday() throws {
        let math = try subject("Математика")
        let lab4 = try XCTUnwrap(math.works.first { $0.title == "Лабораторная 4" })
        let deadline = try XCTUnwrap(lab4.deadline)
        XCTAssertEqual(Fmt.daysFromToday(deadline, now: today), 5)
        XCTAssertEqual(lab4.reminderDaysBefore, 1)

        let physics = try subject("Физика")
        let lab3 = try XCTUnwrap(physics.works.first { $0.title == "Лабораторная 3" })
        XCTAssertEqual(Fmt.daysFromToday(try XCTUnwrap(lab3.deadline), now: today), 2)
    }

    func testPointsPerSubject() throws {
        let expected: [(String, Double, Double, Double)] = [
            // название, набрано, осталось получить, потеряно
            ("Математика", 45, 45, 10),
            ("Программирование", 66, 30, 4),
            ("Физика", 23, 55, 22),
            ("Английский язык", 44, 45, 11)
        ]
        for (name, earned, remaining, lost) in expected {
            let stats = try subject(name).stats
            XCTAssertEqual(stats.earned, earned, name)
            XCTAssertEqual(stats.remaining, remaining, name)
            XCTAssertEqual(stats.lost, lost, name)
        }
    }

    func testGradedCounts() throws {
        XCTAssertEqual(try subject("Математика").stats.gradedCount, 5)
        XCTAssertEqual(try subject("Программирование").stats.gradedCount, 6)
        XCTAssertEqual(try subject("Физика").stats.gradedCount, 4)
        XCTAssertEqual(try subject("Английский язык").stats.gradedCount, 4)
    }

    func testDemoShowsAllGoalStates() throws {
        // «Программирование»: автомат уже получен
        XCTAssertEqual(try subject("Программирование").automaticGoal?.status, .reached)
        // «Математика»: до автомата ещё 15 баллов
        let mathAuto = try XCTUnwrap(try subject("Математика").automaticGoal)
        XCTAssertEqual(mathAuto.status, .possible)
        XCTAssertEqual(mathAuto.need, 15)
        // «Физика»: на пятёрку уже не хватит (максимум 78, нужно 85)
        let physics = try subject("Физика")
        let exc = try XCTUnwrap(physics.goals.first { $0.id == "exc" })
        XCTAssertEqual(exc.status, .impossible)
        XCTAssertEqual(physics.stats.bestPossible, 78)
    }

    func testDemoStipendForOrdinaryTarget() {
        let report = StipendReport(subjects: demo(), target: .good)
        XCTAssertEqual(report.overall, .possible)
        XCTAssertTrue(report.lostItems.isEmpty)
        XCTAssertEqual(report.possibleItems.count, 3)
        XCTAssertEqual(report.totalNeed, 83)
        XCTAssertEqual(report.headline, "Возможна, нужно ещё 83 балла (предметов: 3)")
    }

    func testDemoStipendForHigherTarget() {
        let report = StipendReport(subjects: demo(), target: .excellent)
        XCTAssertEqual(report.overall, .lost)
        XCTAssertEqual(report.lostItems.map { $0.subject.name }, ["Физика"])
    }
}
