import XCTest
@testable import Zachetka

// Общие помощники для тестов

/// Заглушка вместо настоящего центра уведомлений: только запоминает, что у неё просили.
final class MockScheduler: NotificationScheduling {
    struct Call {
        let subjects: [Subject]
        let settings: AppSettings
    }

    private(set) var rescheduleCalls: [Call] = []
    private(set) var authorizationRequests = 0

    func reschedule(subjects: [Subject], settings: AppSettings) {
        rescheduleCalls.append(Call(subjects: subjects, settings: settings))
    }

    func requestAuthorization(completion: ((Bool) -> Void)?) {
        authorizationRequests += 1
    }
}

/// Дата в часовом поясе устройства, чтобы тесты не зависели от того, где их запустили
func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date {
    var c = DateComponents()
    c.year = year
    c.month = month
    c.day = day
    c.hour = hour
    c.minute = minute
    c.second = 0
    return Calendar.current.date(from: c) ?? Date(timeIntervalSince1970: 0)
}

/// Сдвиг даты на целое число дней
func shifted(_ date: Date, days: Int) -> Date {
    return Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
}

func makeWork(_ maxPoints: Double,
              title: String = "Работа",
              earned: Double? = nil,
              kind: WorkKind = .lab,
              deadline: Date? = nil,
              remind: Int? = nil) -> Work {
    var work = Work(title: title, kind: kind, maxPoints: maxPoints)
    work.earnedPoints = earned
    if earned != nil {
        work.earnedDate = makeDate(2026, 10, 1)
    }
    work.deadline = deadline
    work.reminderDaysBefore = remind
    return work
}

func makeSubject(_ name: String = "Предмет",
                 scale: GradeScale = GradeScale(),
                 works: [Work]) -> Subject {
    var subject = Subject(name: name)
    subject.scale = scale
    subject.works = works
    return subject
}

/// Уникальный временный файл для хранилища
func makeTempFileURL() -> URL {
    return FileManager.default.temporaryDirectory
        .appendingPathComponent("zachetka-test-\(UUID().uuidString).json")
}
