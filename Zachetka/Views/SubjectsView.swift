import SwiftUI

struct SubjectsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showAddSubject = false

    var body: some View {
        NavigationStack {
            Group {
                if store.subjects.isEmpty {
                    EmptyStateView(
                        systemImage: "books.vertical",
                        title: "Пока нет предметов",
                        message: "Добавьте предмет и вносите баллы после каждой пары. Приложение посчитает, сколько осталось до «автомата», оценки и стипендии.",
                        primaryTitle: "Добавить предмет",
                        primaryAction: { showAddSubject = true },
                        secondaryTitle: "Посмотреть на примере",
                        secondaryAction: { store.addDemoData() }
                    )
                } else {
                    subjectList
                }
            }
            .navigationTitle("Мой семестр")
            .navigationDestination(for: UUID.self) { id in
                SubjectDetailView(subjectID: id)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddSubject = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Добавить предмет")
                }
            }
            .sheet(isPresented: $showAddSubject) {
                SubjectFormView(initial: nil, defaultScale: store.settings.defaultScale) { subject, useTemplate in
                    var newSubject = subject
                    newSubject.colorIndex = store.subjects.count
                    if useTemplate {
                        newSubject.works = Subject.templateWorks()
                    }
                    store.addSubject(newSubject)
                }
            }
        }
    }

    private var subjectList: some View {
        List {
            Section {
                SummaryHeader(subjects: store.subjects)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)

            Section {
                NavigationLink {
                    StipendView()
                } label: {
                    StipendCard(report: StipendReport(subjects: store.subjects,
                                                      target: store.settings.stipendTarget))
                }
            }

            Section(header: Text("Предметы")) {
                ForEach(store.subjects) { subject in
                    NavigationLink(value: subject.id) {
                        SubjectRow(subject: subject)
                    }
                }
                .onDelete { offsets in
                    store.deleteSubjects(at: offsets)
                }
            }
        }
    }
}

// MARK: - Сводка сверху

struct SummaryHeader: View {
    let subjects: [Subject]

    var body: some View {
        let autoReached = subjects.filter { $0.automaticGoal?.status == .reached }.count
        let total = subjects.map { $0.stats.earned }.reduce(0, +)
        let average = subjects.isEmpty ? 0 : total / Double(subjects.count)

        HStack(spacing: 10) {
            StatTile(title: "Предметов", value: "\(subjects.count)")
            StatTile(title: "«Автомат»", value: "\(autoReached) из \(subjects.count)")
            StatTile(title: "Баллов в среднем", value: Fmt.number(average))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }
}

// MARK: - Карточка стипендии

struct StipendCard: View {
    let report: StipendReport

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: report.overall.icon)
                .font(.title2)
                .foregroundColor(report.overall.color)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 3) {
                Text("Стипендия")
                    .font(.headline)
                Text(report.headline)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Строка предмета

struct SubjectRow: View {
    let subject: Subject

    var body: some View {
        let stats = subject.stats
        let color = Palette.color(subject.colorIndex)
        let total = max(stats.maxTotal, 1)

        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 5, height: 52)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(subject.name)
                        .font(.headline)
                    Spacer()
                    Text("\(Fmt.number(stats.earned)) / \(Fmt.number(stats.maxTotal))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                ProgressView(value: min(stats.earned, total), total: total)
                    .tint(color)
                if let auto = subject.automaticGoal {
                    Label(autoText(auto), systemImage: auto.status.icon)
                        .font(.caption)
                        .foregroundColor(auto.status.color)
                }
            }

            GradeBadge(grade: subject.currentGrade)
        }
        .padding(.vertical, 4)
    }

    private func autoText(_ goal: Goal) -> String {
        switch goal.status {
        case .reached: return "Автомат получен"
        case .possible: return "До автомата: ещё \(Fmt.points(goal.need))"
        case .impossible: return "Автомат недостижим"
        }
    }
}
