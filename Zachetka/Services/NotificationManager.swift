import Foundation
import UserNotifications

/// Что нужно хранилищу от планировщика уведомлений. Благодаря протоколу в тестах
/// можно подставить заглушку и не обращаться к настоящему центру уведомлений.
protocol NotificationScheduling: AnyObject {
    func reschedule(subjects: [Subject], settings: AppSettings)
    func requestAuthorization(completion: ((Bool) -> Void)?)
}

/// Локальные уведомления о ближайших сдачах. Интернет не нужен.
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate, NotificationScheduling {
    static let shared = NotificationManager()

    /// iOS хранит не больше 64 ожидающих уведомлений, поэтому планируем ближайшие 60
    static let maxScheduled = 60

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.setLocalizedDateFormatFromTemplate("d MMMM")
        return f
    }()

    /// Показывать уведомления, даже когда приложение открыто
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    /// Спрашивает разрешение. Система покажет вопрос только один раз.
    func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    /// Пересоздаёт все напоминания по текущим данным
    func reschedule(subjects: [Subject], settings: AppSettings) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for request in requests(subjects: subjects, settings: settings) {
            center.add(request, withCompletionHandler: nil)
        }
    }

    /// Какие уведомления нужно запланировать. Чистая функция без обращения к системе,
    /// поэтому её удобно проверять тестами.
    func requests(subjects: [Subject],
                  settings: AppSettings,
                  now: Date = Date(),
                  calendar cal: Calendar = Calendar.current) -> [UNNotificationRequest] {
        guard settings.notificationsEnabled else { return [] }

        var items: [(Date, UNNotificationRequest)] = []

        for subject in subjects {
            for work in subject.works {
                guard work.earnedPoints == nil,
                      let deadline = work.deadline,
                      let days = work.reminderDaysBefore else { continue }

                let deadlineDay = cal.startOfDay(for: deadline)
                guard let baseDay = cal.date(byAdding: .day, value: -days, to: deadlineDay),
                      let fireDate = cal.date(bySettingHour: settings.reminderHour, minute: 0, second: 0, of: baseDay),
                      fireDate > now else { continue }

                let content = UNMutableNotificationContent()
                if days == 0 {
                    content.title = "Сегодня сдача: \(subject.name)"
                } else if days == 1 {
                    content.title = "Завтра сдача: \(subject.name)"
                } else {
                    content.title = "Скоро сдача: \(subject.name)"
                }
                content.body = "\(work.title). Срок: \(dateFormatter.string(from: deadline))."
                content.sound = .default

                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let request = UNNotificationRequest(identifier: work.id.uuidString, content: content, trigger: trigger)
                items.append((fireDate, request))
            }
        }

        items.sort { $0.0 < $1.0 }
        return items.prefix(NotificationManager.maxScheduled).map { $0.1 }
    }

    /// Тестовое уведомление через 5 секунд, чтобы проверить, что всё работает
    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Зачётка"
        content.body = "Так будут выглядеть напоминания о сдачах."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(identifier: "zachetka-test", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
