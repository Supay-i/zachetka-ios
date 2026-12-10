import Foundation

/// Пример данных, чтобы сразу увидеть, как работает приложение
enum DemoData {
    static func subjects(today now: Date = Date()) -> [Subject] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)

        func day(_ offset: Int) -> Date {
            return cal.date(byAdding: .day, value: offset, to: today) ?? today
        }

        func w(_ title: String, _ kind: WorkKind, _ pts: Double,
               earned: Double? = nil, ago: Int = 0, due: Int? = nil, remind: Int? = nil) -> Work {
            var work = Work(title: title, kind: kind, maxPoints: pts)
            if let e = earned {
                work.earnedPoints = e
                work.earnedDate = day(-ago)
            }
            if let d = due {
                work.deadline = day(d)
            }
            work.reminderDaysBefore = remind
            return work
        }

        let math = Subject(name: "Математика", colorIndex: 0, works: [
            w("Лабораторная 1", .lab, 10, earned: 9, ago: 50),
            w("Лабораторная 2", .lab, 10, earned: 8, ago: 40),
            w("Лабораторная 3", .lab, 10, earned: 7, ago: 28),
            w("Лабораторная 4", .lab, 10, due: 5, remind: 1),
            w("Контрольная 1", .test, 15, earned: 12, ago: 35),
            w("Контрольная 2", .test, 15, due: 12, remind: 3),
            w("Посещаемость", .attendance, 10, earned: 9, ago: 3),
            w("Экзамен", .exam, 20)
        ])

        let programming = Subject(name: "Программирование", colorIndex: 1, works: [
            w("Лабораторная 1", .lab, 10, earned: 10, ago: 48),
            w("Лабораторная 2", .lab, 10, earned: 10, ago: 37),
            w("Лабораторная 3", .lab, 10, earned: 9, ago: 20),
            w("Лабораторная 4", .lab, 10, earned: 10, ago: 8),
            w("Контрольная", .test, 20, earned: 17, ago: 22),
            w("Посещаемость", .attendance, 10, earned: 10, ago: 2),
            w("Курсовой проект", .homework, 30, due: 20, remind: 7)
        ])

        let physics = Subject(name: "Физика", colorIndex: 2, works: [
            w("Лабораторная 1", .lab, 10, earned: 6, ago: 45),
            w("Лабораторная 2", .lab, 10, earned: 5, ago: 30),
            w("Лабораторная 3", .lab, 10, due: 2, remind: 1),
            w("Лабораторная 4", .lab, 10, due: 16, remind: 3),
            w("Контрольная 1", .test, 15, earned: 7, ago: 30),
            w("Контрольная 2", .test, 15, due: 9, remind: 1),
            w("Посещаемость", .attendance, 10, earned: 5, ago: 4),
            w("Экзамен", .exam, 20)
        ])

        let english = Subject(name: "Английский язык", colorIndex: 3, works: [
            w("Тест 1", .test, 15, earned: 11, ago: 42),
            w("Тест 2", .test, 15, earned: 12, ago: 24),
            w("Тест 3", .test, 15, due: 7, remind: 1),
            w("Эссе", .homework, 15, earned: 13, ago: 14),
            w("Устный ответ", .other, 15, due: 14, remind: 3),
            w("Посещаемость", .attendance, 10, earned: 8, ago: 5),
            w("Экзамен", .exam, 15)
        ])

        return [math, programming, physics, english]
    }
}
