import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var confirmErase = false
    @State private var testSent = false

    private var notificationsBinding: Binding<Bool> {
        Binding(
            get: { store.settings.notificationsEnabled },
            set: { newValue in
                store.settings.notificationsEnabled = newValue
                if newValue {
                    NotificationManager.shared.requestAuthorization()
                }
            }
        )
    }

    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return version
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Стипендия"),
                        footer: Text(store.settings.stipendTarget.explanation)) {
                    Picker("Какую считаем", selection: $store.settings.stipendTarget) {
                        ForEach(StipendTarget.allCases) { target in
                            Text(target.title).tag(target)
                        }
                    }
                }

                Section(header: Text("Уведомления"),
                        footer: Text("Напоминания приходят без интернета. Если они не появляются, проверьте разрешения в настройках iPhone.")) {
                    Toggle("Напоминать о сдачах", isOn: notificationsBinding)

                    Picker("Время напоминаний", selection: $store.settings.reminderHour) {
                        ForEach(7..<23) { hour in
                            Text(String(format: "%02d:00", hour)).tag(hour)
                        }
                    }

                    Button(testSent ? "Отправлено, придёт через 5 секунд" : "Отправить тестовое уведомление") {
                        NotificationManager.shared.requestAuthorization { _ in
                            NotificationManager.shared.sendTestNotification()
                        }
                        testSent = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                            testSent = false
                        }
                    }

                    Button("Открыть настройки iPhone") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                Section(header: Text("Пороги для новых предметов"),
                        footer: Text("Эти значения подставляются при создании предмета. Для каждого предмета их можно изменить отдельно.")) {
                    Stepper(value: $store.settings.defaultScale.automatic, in: 1...100, step: 1) {
                        Text("Автомат: \(Fmt.number(store.settings.defaultScale.automatic))")
                    }
                    Stepper(value: $store.settings.defaultScale.satisfactory, in: 1...100, step: 1) {
                        Text("Оценка «3»: \(Fmt.number(store.settings.defaultScale.satisfactory))")
                    }
                    Stepper(value: $store.settings.defaultScale.good, in: 1...100, step: 1) {
                        Text("Оценка «4»: \(Fmt.number(store.settings.defaultScale.good))")
                    }
                    Stepper(value: $store.settings.defaultScale.excellent, in: 1...100, step: 1) {
                        Text("Оценка «5»: \(Fmt.number(store.settings.defaultScale.excellent))")
                    }
                }

                Section(header: Text("Данные")) {
                    Button("Добавить пример данных") {
                        store.addDemoData()
                    }
                    Button("Удалить все данные", role: .destructive) {
                        confirmErase = true
                    }
                }

                Section(header: Text("О приложении")) {
                    HStack {
                        Text("Версия")
                        Spacer()
                        Text(versionText)
                            .foregroundColor(.secondary)
                    }
                    Text("«Зачётка» хранит все данные только на этом iPhone. Регистрация и интернет не нужны, рекламы нет.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Настройки")
            .confirmationDialog("Удалить все предметы и баллы?",
                                isPresented: $confirmErase,
                                titleVisibility: .visible) {
                Button("Удалить всё", role: .destructive) {
                    store.eraseAll()
                }
                Button("Отмена", role: .cancel) {}
            }
        }
    }
}
