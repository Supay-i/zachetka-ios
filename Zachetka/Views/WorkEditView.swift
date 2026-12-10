import SwiftUI

/// Создание и редактирование работы
struct WorkEditView: View {
    let initial: Work?
    let onSave: (Work) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var kind: WorkKind
    @State private var maxText: String
    @State private var hasDeadline: Bool
    @State private var deadline: Date
    @State private var reminder: Int   // -1 = не напоминать

    init(initial: Work?, onSave: @escaping (Work) -> Void) {
        self.initial = initial
        self.onSave = onSave
        let weekLater = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
        _title = State(initialValue: initial?.title ?? "")
        _kind = State(initialValue: initial?.kind ?? .lab)
        _maxText = State(initialValue: initial.map { Fmt.number($0.maxPoints) } ?? "10")
        _hasDeadline = State(initialValue: initial?.deadline != nil)
        _deadline = State(initialValue: initial?.deadline ?? weekLater)
        if let initial = initial {
            _reminder = State(initialValue: initial.reminderDaysBefore ?? -1)
        } else {
            _reminder = State(initialValue: 1)
        }
    }

    private var maxValue: Double? {
        return Fmt.parse(maxText)
    }

    private var isValid: Bool {
        guard let m = maxValue else { return false }
        return m > 0 && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Работа")) {
                    TextField("Название, например «Лабораторная 5»", text: $title)

                    Picker("Тип", selection: $kind) {
                        ForEach(WorkKind.allCases) { k in
                            Text(k.title).tag(k)
                        }
                    }

                    HStack {
                        Text("Максимум баллов")
                        Spacer()
                        TextField("10", text: $maxText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                    }
                }

                Section(header: Text("Срок сдачи"),
                        footer: Text("Напоминание придёт в выбранное в настройках время, интернет для этого не нужен.")) {
                    Toggle("Есть срок сдачи", isOn: $hasDeadline)

                    if hasDeadline {
                        DatePicker("Дата", selection: $deadline, displayedComponents: .date)

                        Picker("Напоминание", selection: $reminder) {
                            Text("Не напоминать").tag(-1)
                            Text("В день сдачи").tag(0)
                            Text("За 1 день").tag(1)
                            Text("За 3 дня").tag(3)
                            Text("За неделю").tag(7)
                        }
                    }
                }
            }
            .navigationTitle(initial == nil ? "Новая работа" : "Работа")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") { save() }
                        .disabled(!isValid)
                }
            }
        }
    }

    private func save() {
        guard let m = maxValue, isValid else { return }
        var work = initial ?? Work(title: "", kind: kind, maxPoints: m)
        work.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        work.kind = kind
        work.maxPoints = m
        if let earned = work.earnedPoints, earned > m {
            work.earnedPoints = m
        }
        work.deadline = hasDeadline ? deadline : nil
        work.reminderDaysBefore = (hasDeadline && reminder >= 0) ? reminder : nil
        if work.reminderDaysBefore != nil {
            NotificationManager.shared.requestAuthorization()
        }
        onSave(work)
        dismiss()
    }
}
