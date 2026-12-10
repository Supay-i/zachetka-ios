import XCTest
@testable import Zachetka

/// Хранилище: действия над предметами и работами, сохранение в файл, перезапуск приложения
final class AppStoreTests: XCTestCase {

    private var url: URL!
    private var scheduler: MockScheduler!

    override func setUp() {
        super.setUp()
        url = makeTempFileURL()
        scheduler = MockScheduler()
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: url)
        super.tearDown()
    }

    /// Новое хранилище, которое читает тот же файл. Так проверяем перезапуск приложения.
    private func openStore() -> AppStore {
        return AppStore(fileURL: url, scheduler: scheduler)
    }

    private func sampleSubject(_ name: String = "Математика") -> Subject {
        return makeSubject(name, works: [
            makeWork(10, title: "Лабораторная 1"),
            makeWork(20, title: "Экзамен", kind: .exam)
        ])
    }

    // MARK: Запуск

    func testFreshStoreIsEmptyAndLeavesNoFile() {
        let store = openStore()
        XCTAssertTrue(store.subjects.isEmpty)
        XCTAssertEqual(store.settings, AppSettings())
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        XCTAssertTrue(scheduler.rescheduleCalls.isEmpty, "при запуске ничего пересчитывать не нужно")
    }

    func testLoadingDoesNotTriggerSaveOrReschedule() {
        let first = openStore()
        first.addSubject(sampleSubject())
        let callsBefore = scheduler.rescheduleCalls.count

        _ = openStore()
        XCTAssertEqual(scheduler.rescheduleCalls.count, callsBefore)
    }

    func testCorruptedFileFallsBackToEmptyStore() throws {
        try Data("это не json".utf8).write(to: url)
        let store = openStore()
        XCTAssertTrue(store.subjects.isEmpty)
        XCTAssertEqual(store.settings, AppSettings())

        // и приложение продолжает работать: новое сохранение чинит файл
        store.addSubject(sampleSubject("Физика"))
        XCTAssertEqual(openStore().subjects.map { $0.name }, ["Физика"])
    }

    // MARK: Сохранение

    func testChangeIsWrittenToFileAndReschedulesNotifications() {
        let store = openStore()
        store.addSubject(sampleSubject())

        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(scheduler.rescheduleCalls.count, 1)
        XCTAssertEqual(scheduler.rescheduleCalls.last?.subjects.count, 1)
    }

    func testDataSurvivesRestart() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)
        store.setPoints(subjectID: subject.id, workID: subject.works[0].id, points: 7.5,
                        now: makeDate(2026, 11, 12, 10, 0))

        let reopened = openStore()
        XCTAssertEqual(reopened.subjects, store.subjects)
        XCTAssertEqual(reopened.subjects.first?.works.first?.earnedPoints, 7.5)
    }

    func testSettingsSurviveRestart() {
        let store = openStore()
        store.settings.stipendTarget = .excellent
        store.settings.notificationsEnabled = false
        store.settings.reminderHour = 18
        store.settings.defaultScale = GradeScale(satisfactory: 30, good: 45, excellent: 60, automatic: 40)

        XCTAssertEqual(openStore().settings, store.settings)
    }

    func testSavedFileIsReadableJSONWithBothSections() throws {
        let store = openStore()
        store.addSubject(sampleSubject())

        let data = try Data(contentsOf: url)
        let object = try JSONSerialization.jsonObject(with: data)
        let root = try XCTUnwrap(object as? [String: Any])
        XCTAssertNotNil(root["subjects"])
        XCTAssertNotNil(root["settings"])
    }

    func testSettingsChangeReschedulesNotifications() {
        let store = openStore()
        store.settings.reminderHour = 20
        XCTAssertEqual(scheduler.rescheduleCalls.count, 1)
        XCTAssertEqual(scheduler.rescheduleCalls.last?.settings.reminderHour, 20)
    }

    func testRescheduleNotificationsUsesCurrentData() {
        let store = openStore()
        store.addSubject(sampleSubject())
        let before = scheduler.rescheduleCalls.count

        store.rescheduleNotifications()
        XCTAssertEqual(scheduler.rescheduleCalls.count, before + 1)
        XCTAssertEqual(scheduler.rescheduleCalls.last?.subjects, store.subjects)
        XCTAssertEqual(scheduler.rescheduleCalls.last?.settings, store.settings)
    }

    // MARK: Предметы

    func testSubjectLookup() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)
        XCTAssertEqual(store.subject(subject.id), subject)
        XCTAssertNil(store.subject(UUID()))
    }

    func testUpdateSubjectReplacesItInPlace() {
        let store = openStore()
        let first = sampleSubject("Математика")
        let second = sampleSubject("Физика")
        store.addSubject(first)
        store.addSubject(second)

        var edited = first
        edited.name = "Высшая математика"
        edited.scale = GradeScale(satisfactory: 30, good: 45, excellent: 60, automatic: 40)
        store.updateSubject(edited)

        XCTAssertEqual(store.subjects.map { $0.name }, ["Высшая математика", "Физика"])
        XCTAssertEqual(store.subjects[0].scale.automatic, 40)
    }

    func testUpdateUnknownSubjectDoesNothing() {
        let store = openStore()
        store.addSubject(sampleSubject())
        let calls = scheduler.rescheduleCalls.count

        store.updateSubject(sampleSubject("Чужой"))
        XCTAssertEqual(store.subjects.count, 1)
        XCTAssertEqual(scheduler.rescheduleCalls.count, calls)
    }

    func testDeleteSubjectsAtOffsets() {
        let store = openStore()
        for name in ["А", "Б", "В"] {
            store.addSubject(sampleSubject(name))
        }
        store.deleteSubjects(at: IndexSet(integer: 1))
        XCTAssertEqual(store.subjects.map { $0.name }, ["А", "В"])
    }

    func testDeleteSubjectByID() {
        let store = openStore()
        let first = sampleSubject("А")
        let second = sampleSubject("Б")
        store.addSubject(first)
        store.addSubject(second)

        store.deleteSubject(id: first.id)
        XCTAssertEqual(store.subjects.map { $0.name }, ["Б"])
        XCTAssertEqual(openStore().subjects.map { $0.name }, ["Б"])
    }

    // MARK: Работы

    func testUpsertWorkAppendsNewWork() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)

        let newWork = makeWork(15, title: "Контрольная", kind: .test)
        store.upsertWork(subjectID: subject.id, work: newWork)

        XCTAssertEqual(store.subjects[0].works.count, 3)
        XCTAssertEqual(store.subjects[0].works.last?.id, newWork.id)
    }

    func testUpsertWorkReplacesExistingWork() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)

        var edited = subject.works[0]
        edited.title = "Лабораторная 1 (исправлена)"
        edited.maxPoints = 12
        store.upsertWork(subjectID: subject.id, work: edited)

        XCTAssertEqual(store.subjects[0].works.count, 2)
        XCTAssertEqual(store.subjects[0].works[0].title, "Лабораторная 1 (исправлена)")
        XCTAssertEqual(store.subjects[0].works[0].maxPoints, 12)
    }

    func testUpsertWorkForUnknownSubjectDoesNothing() {
        let store = openStore()
        store.addSubject(sampleSubject())
        let calls = scheduler.rescheduleCalls.count

        store.upsertWork(subjectID: UUID(), work: makeWork(10))
        XCTAssertEqual(store.subjects[0].works.count, 2)
        XCTAssertEqual(scheduler.rescheduleCalls.count, calls)
    }

    func testDeleteWork() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)

        store.deleteWork(subjectID: subject.id, workID: subject.works[0].id)
        XCTAssertEqual(store.subjects[0].works.map { $0.title }, ["Экзамен"])
    }

    // MARK: Баллы

    func testSetPointsStoresPointsAndDate() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)
        let when = makeDate(2026, 11, 12, 10, 0)

        store.setPoints(subjectID: subject.id, workID: subject.works[0].id, points: 8, now: when)

        let work = store.subjects[0].works[0]
        XCTAssertEqual(work.earnedPoints, 8)
        XCTAssertEqual(work.earnedDate, when)
        XCTAssertNil(store.subjects[0].works[1].earnedPoints, "соседняя работа не затронута")
    }

    func testSetPointsOverwritesPreviousValue() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)
        let workID = subject.works[0].id

        store.setPoints(subjectID: subject.id, workID: workID, points: 4, now: makeDate(2026, 11, 1))
        store.setPoints(subjectID: subject.id, workID: workID, points: 9, now: makeDate(2026, 11, 5))

        XCTAssertEqual(store.subjects[0].works[0].earnedPoints, 9)
        XCTAssertEqual(store.subjects[0].works[0].earnedDate, makeDate(2026, 11, 5))
    }

    func testSetPointsToZeroIsAGrade() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)

        store.setPoints(subjectID: subject.id, workID: subject.works[0].id, points: 0)
        XCTAssertEqual(store.subjects[0].works[0].earnedPoints, 0)
        XCTAssertNotNil(store.subjects[0].works[0].earnedDate)
        XCTAssertEqual(store.subjects[0].stats.gradedCount, 1)
    }

    func testSetPointsToNilClearsPointsAndDate() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)
        let workID = subject.works[0].id

        store.setPoints(subjectID: subject.id, workID: workID, points: 8)
        store.setPoints(subjectID: subject.id, workID: workID, points: nil)

        XCTAssertNil(store.subjects[0].works[0].earnedPoints)
        XCTAssertNil(store.subjects[0].works[0].earnedDate)
    }

    func testSetPointsForUnknownIdentifiersDoesNothing() {
        let store = openStore()
        let subject = sampleSubject()
        store.addSubject(subject)
        let calls = scheduler.rescheduleCalls.count

        store.setPoints(subjectID: UUID(), workID: subject.works[0].id, points: 5)
        store.setPoints(subjectID: subject.id, workID: UUID(), points: 5)

        XCTAssertEqual(store.subjects[0].stats.gradedCount, 0)
        XCTAssertEqual(scheduler.rescheduleCalls.count, calls)
    }

    func testEachChangeReschedulesExactlyOnce() {
        let store = openStore()
        let subject = sampleSubject()
        var expected = 0

        store.addSubject(subject)
        expected += 1
        XCTAssertEqual(scheduler.rescheduleCalls.count, expected)

        store.upsertWork(subjectID: subject.id, work: makeWork(5))
        expected += 1
        XCTAssertEqual(scheduler.rescheduleCalls.count, expected)

        store.setPoints(subjectID: subject.id, workID: subject.works[0].id, points: 3)
        expected += 1
        XCTAssertEqual(scheduler.rescheduleCalls.count, expected)

        store.deleteWork(subjectID: subject.id, workID: subject.works[1].id)
        expected += 1
        XCTAssertEqual(scheduler.rescheduleCalls.count, expected)

        store.deleteSubject(id: subject.id)
        expected += 1
        XCTAssertEqual(scheduler.rescheduleCalls.count, expected)
    }

    // MARK: Пример данных и очистка

    func testAddDemoDataAppendsFourSubjectsAndAsksForPermission() {
        let store = openStore()
        store.addDemoData()
        XCTAssertEqual(store.subjects.count, 4)
        XCTAssertEqual(scheduler.authorizationRequests, 1)

        store.addDemoData()
        XCTAssertEqual(store.subjects.count, 8, "пример добавляется к уже имеющимся данным")
    }

    func testDemoDataKeepsExistingSubjects() {
        let store = openStore()
        store.addSubject(sampleSubject("Своя"))
        store.addDemoData()
        XCTAssertEqual(store.subjects.first?.name, "Своя")
        XCTAssertEqual(store.subjects.count, 5)
    }

    func testEraseAllClearsMemoryAndFile() {
        let store = openStore()
        store.addDemoData()
        store.eraseAll()

        XCTAssertTrue(store.subjects.isEmpty)
        XCTAssertTrue(openStore().subjects.isEmpty)
    }

    func testEraseAllKeepsSettings() {
        let store = openStore()
        store.settings.reminderHour = 20
        store.addDemoData()
        store.eraseAll()

        XCTAssertEqual(openStore().settings.reminderHour, 20)
    }
}
