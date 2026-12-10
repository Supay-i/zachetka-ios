import SwiftUI

struct DeadlineEntry: Identifiable {
    let subject: Subject
    let work: Work

    var id: UUID { return work.id }
    var date: Date { return work.deadline ?? Date() }
}

/// Все ближайшие сдачи всех предметов в одном списке
struct DeadlinesView: View {
    @EnvironmentObject private var store: AppStore

    private var entries: [DeadlineEntry] {
        var result: [DeadlineEntry] = []
        for subject in store.subjects {
            for work in subject.works where work.deadline != nil && work.earnedPoints == nil {
                result.append(DeadlineEntry(subject: subject, work: work))
            }
        }
        return result.sorted { $0.date < $1.date }
    }

    var body: some View {
        NavigationStack {
            let all = entries
            let overdue = all.filter { Fmt.daysFromToday($0.date) < 0 }
            let soon = all.filter { (0...7).contains(Fmt.daysFromToday($0.date)) }
            let later = all.filter { Fmt.daysFromToday($0.date) > 7 }

            Group {
                if all.isEmpty {
                    EmptyStateView(
                        systemImage: "calendar.badge.clock",
                        title: "Нет ближайших сдач",
                        message: "Когда вы добавите работам срок сдачи, они появятся здесь, а приложение заранее напомнит о них."
                    )
                } else {
                    List {
                        group("Просрочено", overdue)
                        group("Ближайшие 7 дней", soon)
                        group("Позже", later)
                    }
                }
            }
            .navigationTitle("Ближайшие сдачи")
            .navigationDestination(for: UUID.self) { id in
                SubjectDetailView(subjectID: id)
            }
        }
    }

    @ViewBuilder
    private func group(_ title: String, _ items: [DeadlineEntry]) -> some View {
        if !items.isEmpty {
            Section(header: Text(title)) {
                ForEach(items) { entry in
                    NavigationLink(value: entry.subject.id) {
                        DeadlineRow(entry: entry)
                    }
                }
            }
        }
    }
}

struct DeadlineRow: View {
    let entry: DeadlineEntry

    var body: some View {
        let days = Fmt.daysFromToday(entry.date)

        HStack(spacing: 12) {
            Circle()
                .fill(Palette.color(entry.subject.colorIndex))
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.work.title)
                    .font(.body)
                Text(entry.subject.name)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.day(entry.date))
                    .font(.subheadline.weight(.semibold))
                Text(Fmt.relative(entry.date))
                    .font(.caption)
                    .foregroundColor(days < 0 ? .red : (days <= 2 ? .orange : .secondary))
            }

            if entry.work.reminderDaysBefore != nil {
                Image(systemName: "bell.fill")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .padding(.vertical, 2)
    }
}
