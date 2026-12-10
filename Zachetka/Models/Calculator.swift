import Foundation

// MARK: - Сводка по предмету

struct SubjectStats {
    let earned: Double        // набрано баллов
    let maxTotal: Double      // сумма максимумов всех работ
    let gradedMax: Double     // сумма максимумов уже оценённых работ
    let remaining: Double     // сколько ещё можно получить (максимумы неоценённых работ)
    let gradedCount: Int
    let totalCount: Int

    /// Потеряно баллов на уже оценённых работах
    var lost: Double { return max(0, gradedMax - earned) }
    /// Максимум, который ещё реально набрать по предмету
    var bestPossible: Double { return earned + remaining }
    /// Доля набранного от максимума, от 0 до 1
    var percent: Double { return maxTotal > 0 ? min(1, earned / maxTotal) : 0 }
}

// MARK: - Цель (автомат, оценка)

enum GoalStatus {
    case reached      // уже достигнуто
    case possible     // ещё можно набрать
    case impossible   // даже с максимумом за все оставшиеся работы не хватит
}

struct Goal: Identifiable {
    let id: String
    let title: String
    let points: Double       // нужный порог
    let need: Double         // сколько ещё нужно набрать
    let status: GoalStatus
    let share: Double?       // какую долю оставшихся баллов нужно взять (0...1), если цель возможна

    var statusText: String {
        switch status {
        case .reached: return "Достигнуто"
        case .possible: return "Ещё \(Fmt.points(need))"
        case .impossible: return "Недостижимо"
        }
    }
}

extension Subject {
    var stats: SubjectStats {
        var earned = 0.0
        var gradedMax = 0.0
        var remaining = 0.0
        var total = 0.0
        var graded = 0
        for w in works {
            total += w.maxPoints
            if let p = w.earnedPoints {
                earned += p
                gradedMax += w.maxPoints
                graded += 1
            } else {
                remaining += w.maxPoints
            }
        }
        return SubjectStats(earned: earned, maxTotal: total, gradedMax: gradedMax,
                            remaining: remaining, gradedCount: graded, totalCount: works.count)
    }

    /// Оценка, если бы семестр закончился сейчас
    var currentGrade: Int? {
        let s = stats
        return s.gradedCount > 0 ? scale.grade(for: s.earned) : nil
    }

    /// Прогноз итоговых баллов, если и дальше получать столько же процентов, сколько сейчас
    var forecastPoints: Double? {
        let s = stats
        guard s.gradedMax > 0, s.remaining > 0 else { return nil }
        return s.earned + s.remaining * (s.earned / s.gradedMax)
    }

    /// Цели по возрастанию порога: автомат и оценки 3, 4, 5
    var goals: [Goal] {
        let s = stats
        let raw: [(String, String, Double)] = [
            ("auto", "Автомат", scale.automatic),
            ("sat", "Оценка 3", scale.satisfactory),
            ("good", "Оценка 4", scale.good),
            ("exc", "Оценка 5", scale.excellent)
        ]
        let sorted = raw.sorted { $0.2 < $1.2 }
        return sorted.map { (item: (String, String, Double)) -> Goal in
            let need = max(0, item.2 - s.earned)
            let status: GoalStatus
            if need < 0.0001 {
                status = .reached
            } else if need <= s.remaining + 0.0001 {
                status = .possible
            } else {
                status = .impossible
            }
            var share: Double? = nil
            if status == .possible && s.remaining > 0 {
                share = need / s.remaining
            }
            return Goal(id: item.0, title: item.1, points: item.2, need: need, status: status, share: share)
        }
    }

    var automaticGoal: Goal? {
        return goals.first { $0.id == "auto" }
    }
}

// MARK: - Стипендия

struct StipendItem: Identifiable {
    let subject: Subject
    let threshold: Double
    let need: Double
    let status: GoalStatus
    let share: Double?

    var id: UUID { return subject.id }

    var detail: String {
        let s = subject.stats
        switch status {
        case .reached:
            return "Порог \(Fmt.number(threshold)) выполнен, набрано \(Fmt.number(s.earned))"
        case .possible:
            return "Нужно ещё \(Fmt.points(need)) из \(Fmt.number(s.remaining)) возможных"
        case .impossible:
            return "Не хватит даже при максимуме: можно набрать \(Fmt.number(s.bestPossible)), нужно \(Fmt.number(threshold))"
        }
    }
}

enum StipendOverall {
    case noData, achieved, possible, lost
}

struct StipendReport {
    let items: [StipendItem]

    init(subjects: [Subject], target: StipendTarget) {
        var result: [StipendItem] = []
        for subject in subjects where !subject.works.isEmpty {
            let s = subject.stats
            let threshold = (target == .good) ? subject.scale.good : subject.scale.excellent
            let need = max(0, threshold - s.earned)
            let status: GoalStatus
            if need < 0.0001 {
                status = .reached
            } else if need <= s.remaining + 0.0001 {
                status = .possible
            } else {
                status = .impossible
            }
            var share: Double? = nil
            if status == .possible && s.remaining > 0 {
                share = need / s.remaining
            }
            result.append(StipendItem(subject: subject, threshold: threshold, need: need, status: status, share: share))
        }
        items = result
    }

    var lostItems: [StipendItem] { return items.filter { $0.status == .impossible } }
    var possibleItems: [StipendItem] { return items.filter { $0.status == .possible } }

    var totalNeed: Double {
        return possibleItems.reduce(0) { $0 + $1.need }
    }

    var overall: StipendOverall {
        if items.isEmpty { return .noData }
        if !lostItems.isEmpty { return .lost }
        if possibleItems.isEmpty { return .achieved }
        return .possible
    }

    var headline: String {
        switch overall {
        case .noData:
            return "Добавьте предметы и работы, и приложение всё посчитает"
        case .achieved:
            return "Условия выполняются по всем предметам"
        case .possible:
            return "Возможна, нужно ещё \(Fmt.points(totalNeed)) (предметов: \(possibleItems.count))"
        case .lost:
            return "Под угрозой, не хватает баллов по предметам: \(lostItems.count)"
        }
    }
}
