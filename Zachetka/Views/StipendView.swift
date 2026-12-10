import SwiftUI

/// Расчёт, хватает ли баллов на стипендию
struct StipendView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let report = StipendReport(subjects: store.subjects, target: store.settings.stipendTarget)

        List {
            Section {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: report.overall.icon)
                        .font(.largeTitle)
                        .foregroundColor(report.overall.color)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(report.headline)
                            .font(.headline)
                        if report.overall == .lost {
                            Text("Проблемные предметы: " + report.lostItems.map { $0.subject.name }.joined(separator: ", "))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.vertical, 6)
            }

            Section(header: Text("Какую стипендию считаем"),
                    footer: Text(store.settings.stipendTarget.explanation + " Правила вашего вуза могут отличаться, пороги баллов можно поменять в настройках предметов.")) {
                Picker("Тип стипендии", selection: $store.settings.stipendTarget) {
                    ForEach(StipendTarget.allCases) { target in
                        Text(target.title).tag(target)
                    }
                }
                .pickerStyle(.segmented)
            }

            if !report.items.isEmpty {
                Section(header: Text("По предметам")) {
                    ForEach(report.items) { item in
                        NavigationLink {
                            SubjectDetailView(subjectID: item.subject.id)
                        } label: {
                            StipendRow(item: item)
                        }
                    }
                }
            }
        }
        .navigationTitle("Стипендия")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct StipendRow: View {
    let item: StipendItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.status.icon)
                .foregroundColor(item.status.color)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.subject.name)
                    .font(.body)
                Text(item.detail)
                    .font(.caption)
                    .foregroundColor(.secondary)
                if let share = item.share, share >= 0.75 {
                    Text("Сложно: нужно взять \(Int((share * 100).rounded()))% оставшихся баллов")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }
        }
        .padding(.vertical, 2)
    }
}
