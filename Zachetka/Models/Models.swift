import Foundation

// MARK: - Тип работы

enum WorkKind: String, Codable, CaseIterable, Identifiable {
    case lab, test, homework, attendance, exam, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lab: return "Лабораторная"
        case .test: return "Контрольная"
        case .homework: return "Домашнее задание"
        case .attendance: return "Посещаемость"
        case .exam: return "Экзамен / зачёт"
        case .other: return "Другое"
        }
    }

    /// Название SF Symbol для значка
    var icon: String {
        switch self {
        case .lab: return "wrench.and.screwdriver"
        case .test: return "pencil"
        case .homework: return "book"
        case .attendance: return "person.2"
        case .exam: return "graduationcap"
        case .other: return "star"
        }
    }
}

// MARK: - Балльная система предмета

/// Пороги баллов. Их задаёт преподаватель, поэтому они настраиваются для каждого предмета.
struct GradeScale: Codable, Hashable {
    var satisfactory: Double = 50   // порог оценки «3»
    var good: Double = 65           // порог оценки «4»
    var excellent: Double = 85      // порог оценки «5»
    var automatic: Double = 60      // порог «автомата»

    func grade(for points: Double) -> Int {
        if points >= excellent { return 5 }
        if points >= good { return 4 }
        if points >= satisfactory { return 3 }
        return 2
    }

    var isValid: Bool {
        return automatic > 0 && satisfactory > 0 && satisfactory < good && good < excellent
    }
}

// MARK: - Работа (лабораторная, контрольная и т.д.)

struct Work: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var kind: WorkKind = .other
    var maxPoints: Double
    var earnedPoints: Double? = nil        // nil, пока работа не оценена
    var earnedDate: Date? = nil            // когда внесли баллы
    var deadline: Date? = nil              // срок сдачи
    var reminderDaysBefore: Int? = nil     // за сколько дней напомнить (0 = в день сдачи)
}

// MARK: - Предмет

struct Subject: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var colorIndex: Int = 0
    var scale = GradeScale()
    var works: [Work] = []

    /// Шаблон балльно-рейтинговой системы на 100 баллов
    static func templateWorks() -> [Work] {
        var list: [Work] = []
        for i in 1...4 {
            list.append(Work(title: "Лабораторная \(i)", kind: .lab, maxPoints: 10))
        }
        list.append(Work(title: "Контрольная 1", kind: .test, maxPoints: 15))
        list.append(Work(title: "Контрольная 2", kind: .test, maxPoints: 15))
        list.append(Work(title: "Посещаемость", kind: .attendance, maxPoints: 10))
        list.append(Work(title: "Экзамен", kind: .exam, maxPoints: 20))
        return list
    }
}

// MARK: - Настройки

enum StipendTarget: String, Codable, CaseIterable, Identifiable {
    case good        // оценки «хорошо» и «отлично»
    case excellent   // только «отлично»

    var id: String { rawValue }

    var title: String {
        switch self {
        case .good: return "Обычная"
        case .excellent: return "Повышенная"
        }
    }

    var explanation: String {
        switch self {
        case .good:
            return "Обычная: по всем предметам оценки «хорошо» и «отлично», без «удовлетворительно» и задолженностей."
        case .excellent:
            return "Повышенная: по всем предметам только «отлично»."
        }
    }
}

struct AppSettings: Codable, Hashable {
    var stipendTarget: StipendTarget = .good
    var notificationsEnabled: Bool = true
    var reminderHour: Int = 9
    var defaultScale = GradeScale()
}

/// Всё, что сохраняется на устройстве одним файлом
struct Snapshot: Codable {
    var subjects: [Subject]
    var settings: AppSettings
}
