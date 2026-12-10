import XCTest
import UserNotifications
@testable import Zachetka

/// Какие напоминания планируются. Проверяется чистая функция requests(...),
/// настоящий центр уведомлений в тестах не трогаем.
final class NotificationSchedulingTests: XCTestCase {

    private let manager = NotificationManager()
    // «Сейчас»: 12 ноября 2026, 10:00
    private let now = makeDate(2026, 11, 12, 10, 0)

    private func requests(_ subjects: [Subject], settings: AppSettings = AppSettings()) -> [UNNotificationRequest] {
        return manager.requests(subjects: subjects, settings: settings, now: now, calendar: Calendar.current)
    }

    private func fireDate(_ request: UNNotificationRequest) -> Date? {
        guard let trigger = request.trigger as? UNCalendarNotificationTrigger else { return nil }
        return Calendar.current.date(from: trigger.dateComponents)
    }

    // MARK: Что и когда приходит

    func testReminderForTomorrowDeadline() throws {
        let work = makeWork(10, title: "Лабораторная 4", deadline: makeDate(2026, 11, 15), remind: 1)
        let subject = makeSubject("Математика", works: [work])

        let result = requests([subject])
        XCTAssertEqual(result.count, 1)

        let request = try XCTUnwrap(result.first)
        XCTAssertEqual(request.identifier, work.id.uuidString)
        XCTAssertEqual(request.content.title, "Завтра сдача: Математика")
        XCTAssertEqual(request.content.body, "Лабораторная 4. Срок: 15 ноября.")
        XCTAssertNotNil(request.content.sound, "уведомление должно быть со звуком")

        let trigger = try XCTUnwrap(request.trigger as? UNCalendarNotificationTrigger)
        XCTAssertFalse(trigger.repeats)
        XCTAssertEqual(fireDate(request), makeDate(2026, 11, 14, 9, 0))
    }

    func testTitleDependsOnHowEarlyTheReminderIs() {
        func title(daysBefore: Int) -> String? {
            let work = makeWork(10, deadline: makeDate(2026, 11, 30), remind: daysBefore)
            return requests([makeSubject("Физика", works: [work])]).first?.content.title
        }
        XCTAssertEqual(title(daysBefore: 0), "Сегодня сдача: Физика")
        XCTAssertEqual(title(daysBefore: 1), "Завтра сдача: Физика")
        XCTAssertEqual(title(daysBefore: 3), "Скоро сдача: Физика")
        XCTAssertEqual(title(daysBefore: 7), "Скоро сдача: Физика")
    }

    func testFireDateIsShiftedByReminderDays() throws {
        func fire(daysBefore: Int) -> Date? {
            let work = makeWork(10, deadline: makeDate(2026, 11, 30), remind: daysBefore)
            return requests([makeSubject(works: [work])]).first.flatMap { fireDate($0) }
        }
        XCTAssertEqual(fire(daysBefore: 0), makeDate(2026, 11, 30, 9, 0))
        XCTAssertEqual(fire(daysBefore: 1), makeDate(2026, 11, 29, 9, 0))
        XCTAssertEqual(fire(daysBefore: 3), makeDate(2026, 11, 27, 9, 0))
        XCTAssertEqual(fire(daysBefore: 7), makeDate(2026, 11, 23, 9, 0))
    }

    func testReminderCrossesMonthBoundary() {
        let work = makeWork(10, deadline: makeDate(2026, 12, 2), remind: 7)
        let request = requests([makeSubject(works: [work])]).first
        XCTAssertEqual(request.flatMap { fireDate($0) }, makeDate(2026, 11, 25, 9, 0))
    }

    func testReminderHourComesFromSettings() {
        var settings = AppSettings()
        settings.reminderHour = 18
        let work = makeWork(10, deadline: makeDate(2026, 11, 20), remind: 1)
        let request = requests([makeSubject(works: [work])], settings: settings).first
        XCTAssertEqual(request.flatMap { fireDate($0) }, makeDate(2026, 11, 19, 18, 0))
    }

    // MARK: Что пропускается

    func testNothingIsScheduledWhenNotificationsAreOff() {
        var settings = AppSettings()
        settings.notificationsEnabled = false
        let work = makeWork(10, deadline: makeDate(2026, 11, 20), remind: 1)
        XCTAssertTrue(requests([makeSubject(works: [work])], settings: settings).isEmpty)
    }

    func testGradedWorksAreSkipped() {
        let work = makeWork(10, earned: 8, deadline: makeDate(2026, 11, 20), remind: 1)
        XCTAssertTrue(requests([makeSubject(works: [work])]).isEmpty)
    }

    func testWorksWithoutDeadlineOrReminderAreSkipped() {
        let noDeadline = makeWork(10, remind: 1)
        let noReminder = makeWork(10, deadline: makeDate(2026, 11, 20))
        XCTAssertTrue(requests([makeSubject(works: [noDeadline, noReminder])]).isEmpty)
    }

    func testRemindersInThePastAreSkipped() {
        // сегодня уже 10:00, а напоминание было в 9:00
        let today = makeWork(10, deadline: makeDate(2026, 11, 12), remind: 0)
        let tomorrow = makeWork(10, deadline: makeDate(2026, 11, 13), remind: 1)
        let overdue = makeWork(10, deadline: makeDate(2026, 11, 1), remind: 1)
        XCTAssertTrue(requests([makeSubject(works: [today, tomorrow, overdue])]).isEmpty)
    }

    func testReminderLaterToday() {
        let early = AppSettings()
        let morning = manager.requests(
            subjects: [makeSubject(works: [makeWork(10, deadline: makeDate(2026, 11, 12), remind: 0)])],
            settings: early,
            now: makeDate(2026, 11, 12, 8, 0),
            calendar: Calendar.current
        )
        XCTAssertEqual(morning.count, 1, "в 8:00 напоминание на 9:00 ещё впереди")
    }

    func testReminderExactlyNowIsSkipped() {
        let work = makeWork(10, deadline: makeDate(2026, 11, 12), remind: 0)
        let atNine = manager.requests(
            subjects: [makeSubject(works: [work])],
            settings: AppSettings(),
            now: makeDate(2026, 11, 12, 9, 0),
            calendar: Calendar.current
        )
        XCTAssertTrue(atNine.isEmpty)
    }

    // MARK: Несколько предметов и лимит

    func testCollectsRemindersFromAllSubjects() {
        let a = makeWork(10, deadline: makeDate(2026, 11, 20), remind: 1)
        let b = makeWork(10, deadline: makeDate(2026, 11, 21), remind: 1)
        let c = makeWork(10, deadline: makeDate(2026, 11, 22), remind: 3)
        let subjects = [
            makeSubject("Математика", works: [a, b]),
            makeSubject("Физика", works: [c])
        ]
        let result = requests(subjects)
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(Set(result.map { $0.identifier }), Set([a.id, b.id, c.id].map { $0.uuidString }))
    }

    func testRemindersAreSortedByFireDate() {
        let late = makeWork(10, title: "Поздняя", deadline: makeDate(2026, 12, 20), remind: 0)
        let soon = makeWork(10, title: "Ближайшая", deadline: makeDate(2026, 11, 14), remind: 0)
        let middle = makeWork(10, title: "Средняя", deadline: makeDate(2026, 12, 1), remind: 0)
        let result = requests([makeSubject(works: [late, soon, middle])])
        XCTAssertEqual(result.map { $0.identifier }, [soon.id, middle.id, late.id].map { $0.uuidString })
    }

    func testOnlyTheNearestSixtyRemindersAreKept() throws {
        XCTAssertEqual(NotificationManager.maxScheduled, 60)
        XCTAssertLessThan(NotificationManager.maxScheduled, 64, "iOS не принимает больше 64 уведомлений")

        // 70 работ со сроками на 1...70 дней вперёд, в обратном порядке
        var works: [Work] = []
        for offset in stride(from: 70, through: 1, by: -1) {
            works.append(makeWork(10, title: "Работа \(offset)", deadline: shifted(now, days: offset), remind: 0))
        }
        let result = requests([makeSubject(works: works)])
        XCTAssertEqual(result.count, 60)

        let first = try XCTUnwrap(result.first)
        XCTAssertEqual(first.content.body.hasPrefix("Работа 1."), true)
        let last = try XCTUnwrap(result.last)
        XCTAssertEqual(last.content.body.hasPrefix("Работа 60."), true)

        let dates = result.compactMap { fireDate($0) }
        XCTAssertEqual(dates.count, 60)
        XCTAssertEqual(dates, dates.sorted())
    }
}
