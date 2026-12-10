import SwiftUI

/// Быстрый ввод баллов за работу
struct PointsEntryView: View {
    let subjectID: UUID
    let workID: UUID

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var didLoad = false
    @FocusState private var focused: Bool

    private var subject: Subject? {
        return store.subject(subjectID)
    }

    private var work: Work? {
        return subject?.works.first { $0.id == workID }
    }

    private var value: Double? {
        return Fmt.parse(text)
    }

    private var isValid: Bool {
        guard let v = value, let w = work else { return false }
        return v >= 0 && v <= w.maxPoints
    }

    var body: some View {
        NavigationStack {
            Form {
                if let work = work {
                    Section(header: Text(work.title),
                            footer: Text("Максимум за работу: \(Fmt.points(work.maxPoints)).")) {
                        TextField("Сколько баллов получено", text: $text)
                            .keyboardType(.decimalPad)
                            .focused($focused)

                        HStack(spacing: 10) {
                            quickButton("0", 0)
                            quickButton("Половина", work.maxPoints / 2)
                            quickButton("Максимум", work.maxPoints)
                        }
                    }

                    if !text.isEmpty && !isValid {
                        Section {
                            Text("Введите число от 0 до \(Fmt.number(work.maxPoints)).")
                                .font(.footnote)
                                .foregroundColor(.red)
                        }
                    }

                    if let subject = subject, let v = value, isValid {
                        let before = subject.stats.earned
                        let after = before - (work.earnedPoints ?? 0) + v
                        Section {
                            HStack {
                                Text("Баллов по предмету")
                                Spacer()
                                Text("\(Fmt.number(before)) → \(Fmt.number(after))")
                                    .font(.body.weight(.semibold))
                            }
                        }
                    }

                    if work.earnedPoints != nil {
                        Section {
                            Button(role: .destructive) {
                                store.setPoints(subjectID: subjectID, workID: workID, points: nil)
                                dismiss()
                            } label: {
                                Text("Убрать баллы")
                            }
                        }
                    }
                } else {
                    Text("Работа не найдена")
                }
            }
            .navigationTitle("Внести баллы")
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
            .onAppear {
                if !didLoad {
                    didLoad = true
                    if let earned = work?.earnedPoints {
                        text = Fmt.number(earned)
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        focused = true
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func quickButton(_ title: String, _ points: Double) -> some View {
        Button(title) {
            text = Fmt.number(points)
        }
        .buttonStyle(.bordered)
        .frame(maxWidth: .infinity)
    }

    private func save() {
        guard let v = value, isValid else { return }
        store.setPoints(subjectID: subjectID, workID: workID, points: v)
        dismiss()
    }
}
