import SwiftUI

struct IDBox: Identifiable {
    let id: UUID
}

struct WorkEditorTarget: Identifiable {
    let id = UUID()
    let work: Work?
}

struct SubjectDetailView: View {
    let subjectID: UUID

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var enteringWork: IDBox? = nil
    @State private var editorTarget: WorkEditorTarget? = nil
    @State private var showSubjectForm = false
    @State private var confirmDelete = false

    var body: some View {
        Group {
            if let subject = store.subject(subjectID) {
                content(for: subject)
            } else {
                Text("Предмет удалён")
                    .foregroundColor(.secondary)
            }
        }
    }

    @ViewBuilder
    private func content(for subject: Subject) -> some View {
        let stats = subject.stats
        let color = Palette.color(subject.colorIndex)

        List {
            // Сводка
            Section {
                HStack(spacing: 18) {
                    ZStack {
                        ProgressRing(progress: stats.percent, color: color, lineWidth: 12)
                        VStack(spacing: 0) {
                            Text(Fmt.number(stats.earned))
                                .font(.title.bold())
                            Text("из \(Fmt.number(stats.maxTotal))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(width: 112, height: 112)

                    VStack(alignment: .leading, spacing: 8) {
                        infoLine("Оценено работ", "\(stats.gradedCount) из \(stats.totalCount)")
                        infoLine("Осталось получить", Fmt.number(stats.remaining))
                        infoLine("Потеряно", Fmt.number(stats.lost))
                        HStack {
                            Text("Оценка сейчас")
                                .font(.footnote)
                                .foregroundColor(.secondary)
                            Spacer()
                            GradeBadge(grade: subject.currentGrade)
                        }
                    }
                }
                .padding(.vertical, 6)

                if let forecast = subject.forecastPoints {
                    Label("Прогноз при текущем темпе: \(Fmt.number((forecast * 10).rounded() / 10)) (оценка \(subject.scale.grade(for: forecast)))",
                          systemImage: "chart.line.uptrend.xyaxis")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }

            // Цели
            Section(header: Text("Сколько осталось до цели")) {
                ForEach(subject.goals) { goal in
                    GoalRow(goal: goal, earned: stats.earned)
                }
            }

            // Работы
            Section(header: Text("Работы"),
                    footer: Text("Нажмите на работу, чтобы внести баллы. Смахните влево, чтобы изменить или удалить.")) {
                ForEach(subject.works) { work in
                    Button {
                        enteringWork = IDBox(id: work.id)
                    } label: {
                        WorkRow(work: work)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            store.deleteWork(subjectID: subjectID, workID: work.id)
                        } label: {
                            Label("Удалить", systemImage: "trash")
                        }
                        Button {
                            editorTarget = WorkEditorTarget(work: work)
                        } label: {
                            Label("Изменить", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                    .contextMenu {
                        if work.earnedPoints != nil {
                            Button {
                                store.setPoints(subjectID: subjectID, workID: work.id, points: nil)
                            } label: {
                                Label("Убрать баллы", systemImage: "arrow.uturn.backward")
                            }
                        }
                        Button {
                            editorTarget = WorkEditorTarget(work: work)
                        } label: {
                            Label("Изменить работу", systemImage: "pencil")
                        }
                    }
                }

                Button {
                    editorTarget = WorkEditorTarget(work: nil)
                } label: {
                    Label("Добавить работу", systemImage: "plus.circle.fill")
                }
            }
        }
        .navigationTitle(subject.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showSubjectForm = true
                    } label: {
                        Label("Изменить предмет", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Label("Удалить предмет", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(item: $enteringWork) { box in
            PointsEntryView(subjectID: subjectID, workID: box.id)
        }
        .sheet(item: $editorTarget) { target in
            WorkEditView(initial: target.work) { work in
                store.upsertWork(subjectID: subjectID, work: work)
            }
        }
        .sheet(isPresented: $showSubjectForm) {
            SubjectFormView(initial: subject, defaultScale: subject.scale) { updated, _ in
                store.updateSubject(updated)
            }
        }
        .confirmationDialog("Удалить предмет и все его баллы?",
                            isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                store.deleteSubject(id: subjectID)
                dismiss()
            }
            Button("Отмена", role: .cancel) {}
        }
    }

    private func infoLine(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.footnote)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.footnote.weight(.semibold))
        }
    }
}

// MARK: - Цель

struct GoalRow: View {
    let goal: Goal
    let earned: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: goal.status.icon)
                    .foregroundColor(goal.status.color)
                Text(goal.title)
                    .font(.body)
                Text("(от \(Fmt.number(goal.points)))")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Spacer()
                Text(goal.statusText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(goal.status.color)
            }
            ProgressView(value: min(earned, goal.points), total: max(goal.points, 1))
                .tint(goal.status.color)
            if let share = goal.share {
                Text("Нужно набрать примерно \(Int((share * 100).rounded()))% от баллов оставшихся работ")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Строка работы

struct WorkRow: View {
    let work: Work

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: work.kind.icon)
                .frame(width: 28)
                .foregroundColor(.accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(work.title)
                    .font(.body)
                if work.earnedPoints == nil, let deadline = work.deadline {
                    Text("\(Fmt.day(deadline)), \(Fmt.relative(deadline))")
                        .font(.caption)
                        .foregroundColor(Fmt.daysFromToday(deadline) < 0 ? .red : .secondary)
                } else if let date = work.earnedDate {
                    Text("Оценено \(Fmt.day(date))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            if work.earnedPoints == nil, work.deadline != nil, work.reminderDaysBefore != nil {
                Image(systemName: "bell.fill")
                    .font(.caption)
                    .foregroundColor(.orange)
            }

            pointsLabel
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var pointsLabel: some View {
        if let earned = work.earnedPoints {
            let ratio = work.maxPoints > 0 ? earned / work.maxPoints : 0
            Text("\(Fmt.number(earned)) / \(Fmt.number(work.maxPoints))")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ratio >= 0.85 ? .green : (ratio >= 0.5 ? .primary : .orange))
        } else {
            Text("– / \(Fmt.number(work.maxPoints))")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
}
