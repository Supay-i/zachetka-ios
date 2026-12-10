import Foundation

/// Форматирование чисел и дат по-русски
enum Fmt {
    private static let numberFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 1
        return f
    }()

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.setLocalizedDateFormatFromTemplate("d MMMM")
        return f
    }()

    /// 7 -> "7", 7.5 -> "7,5"
    static func number(_ value: Double) -> String {
        return numberFormatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    /// Правильная форма слова «балл»
    static func ballsWord(_ value: Double) -> String {
        if value != value.rounded() { return "балла" }
        let n = Int(abs(value)) % 100
        let d = n % 10
        if n >= 11 && n <= 14 { return "баллов" }
        if d == 1 { return "балл" }
        if d >= 2 && d <= 4 { return "балла" }
        return "баллов"
    }

    /// 4 -> "4 балла"
    static func points(_ value: Double) -> String {
        return "\(number(value)) \(ballsWord(value))"
    }

    static func daysWord(_ n: Int) -> String {
        let a = abs(n) % 100
        let d = a % 10
        if a >= 11 && a <= 14 { return "дней" }
        if d == 1 { return "день" }
        if d >= 2 && d <= 4 { return "дня" }
        return "дней"
    }

    /// Разбирает число, которое ввёл пользователь ("7,5" или "7.5")
    static func parse(_ text: String) -> Double? {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        t = t.replacingOccurrences(of: ",", with: ".")
        t = t.replacingOccurrences(of: " ", with: "")
        t = t.replacingOccurrences(of: "\u{00A0}", with: "")
        guard !t.isEmpty, let v = Double(t), v.isFinite else { return nil }
        return v
    }

    static func day(_ date: Date) -> String {
        return dayFormatter.string(from: date)
    }

    /// Сколько дней от сегодняшнего дня до даты (отрицательное, если прошла)
    static func daysFromToday(_ date: Date, now: Date = Date()) -> Int {
        let cal = Calendar.current
        let from = cal.startOfDay(for: now)
        let to = cal.startOfDay(for: date)
        return cal.dateComponents([.day], from: from, to: to).day ?? 0
    }

    static func relative(_ date: Date, now: Date = Date()) -> String {
        let n = daysFromToday(date, now: now)
        switch n {
        case 0: return "сегодня"
        case 1: return "завтра"
        case -1: return "вчера"
        case 2...: return "через \(n) \(daysWord(n))"
        default: return "просрочено на \(-n) \(daysWord(-n))"
        }
    }
}
