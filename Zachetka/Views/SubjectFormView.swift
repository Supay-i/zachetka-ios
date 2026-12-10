import SwiftUI

/// Создание и редактирование предмета, включая пороги баллов
struct SubjectFormView: View {
    let initial: Subject?
    let onSave: (Subject, Bool) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var colorIndex: Int
    @State private var automatic: String
    @State private var satisfactory: String
    @State private var good: String
    @State private var excellent: String
    @State private var useTemplate = true

    init(initial: Subject?, defaultScale: GradeScale, onSave: @escaping (Subject, Bool) -> Void) {
        self.initial = initial
        self.onSave = onSave
        let scale = initial?.scale ?? defaultScale
        _name = State(initialValue: initial?.name ?? "")
        _colorIndex = State(initialValue: initial?.colorIndex ?? 0)
        _automatic = State(initialValue: Fmt.number(scale.automatic))
        _satisfactory = State(initialValue: Fmt.number(scale.satisfactory))
        _good = State(initialValue: Fmt.number(scale.good))
        _excellent = State(initialValue: Fmt.number(scale.excellent))
    }

    private var parsedScale: GradeScale? {
        guard let a = Fmt.parse(automatic),
              let s = Fmt.parse(satisfactory),
              let g = Fmt.parse(good),
              let e = Fmt.parse(excellent) else { return nil }
        let scale = GradeScale(satisfactory: s, good: g, excellent: e, automatic: a)
        return scale.isValid ? scale : nil
    }

    private var isValid: Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && parsedScale != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Предмет")) {
                    TextField("Название, например «Математика»", text: $name)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 12) {
                        ForEach(0..<Palette.colors.count, id: \.self) { index in
                            Circle()
                                .fill(Palette.color(index))
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: colorIndex == index ? 3 : 0)
                                        .padding(-4)
                                )
                                .onTapGesture {
                                    colorIndex = index
                                }
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section(header: Text("Баллы для «автомата» и оценок"),
                        footer: Text("Пороги задаёт преподаватель, поэтому для каждого предмета их можно настроить отдельно. Значения должны расти: 3 < 4 < 5.")) {
                    thresholdRow("Автомат", text: $automatic)
                    thresholdRow("Оценка «3» от", text: $satisfactory)
                    thresholdRow("Оценка «4» от", text: $good)
                    thresholdRow("Оценка «5» от", text: $excellent)

                    if parsedScale == nil {
                        Text("Проверьте числа: пороги оценок должны возрастать.")
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }

                if initial == nil {
                    Section(footer: Text("Создаст типичный набор работ на 100 баллов: 4 лабораторные, 2 контрольные, посещаемость и экзамен. Всё можно изменить.")) {
                        Toggle("Заполнить по шаблону", isOn: $useTemplate)
                    }
                }
            }
            .navigationTitle(initial == nil ? "Новый предмет" : "Предмет")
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

    private func thresholdRow(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
        }
    }

    private func save() {
        guard let scale = parsedScale, isValid else { return }
        var subject = initial ?? Subject(name: "")
        subject.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        subject.colorIndex = colorIndex
        subject.scale = scale
        onSave(subject, initial == nil && useTemplate)
        dismiss()
    }
}
