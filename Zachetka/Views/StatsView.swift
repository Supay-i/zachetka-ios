import SwiftUI
import Charts

private struct BarItem: Identifiable {
    let id: String
    let name: String
    let kind: String
    let value: Double
}

private struct ProgressPoint: Identifiable {
    let id: String
    let subject: String
    let date: Date
    let total: Double
}

/// Графики прогресса за семестр
struct StatsView: View {
    @EnvironmentObject private var store: AppStore

    private let kindEarned = "Набрано"
    private let kindLost = "Потеряно"
    private let kindRemaining = "Можно получить"

    var body: some View {
        NavigationStack {
            ScrollView {
                if store.subjects.isEmpty {
                    EmptyStateView(
                        systemImage: "chart.bar.xaxis",
                        title: "Пока нечего показывать",
                        message: "Добавьте предметы и внесите первые баллы, тогда здесь появятся графики прогресса."
                    )
                    .frame(minHeight: 400)
                } else {
                    VStack(spacing: 16) {
                        tiles
                        barCard
                        lineCard
                    }
                    .padding(16)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Статистика")
        }
    }

    // MARK: Плитки

    private var tiles: some View {
        let all = store.subjects
        let totalEarned = all.map { $0.stats.earned }.reduce(0, +)
        let gradedWorks = all.map { $0.stats.gradedCount }.reduce(0, +)
        let autoReached = all.filter { $0.automaticGoal?.status == .reached }.count

        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            StatTile(title: "Баллов набрано всего", value: Fmt.number(totalEarned))
            StatTile(title: "Работ оценено", value: "\(gradedWorks)")
            StatTile(title: "«Автомат» получен", value: "\(autoReached) из \(all.count)")
            StatTile(title: "Ближайших сдач", value: "\(upcomingCount)")
        }
    }

    private var upcomingCount: Int {
        var count = 0
        for subject in store.subjects {
            for work in subject.works where work.deadline != nil && work.earnedPoints == nil {
                if let d = work.deadline, Fmt.daysFromToday(d) >= 0 {
                    count += 1
                }
            }
        }
        return count
    }

    // MARK: Баллы по предметам

    private var bars: [BarItem] {
        var items: [BarItem] = []
        for (index, subject) in store.subjects.enumerated() {
            let s = subject.stats
            items.append(BarItem(id: "\(index)-e", name: subject.name, kind: kindEarned, value: s.earned))
            items.append(BarItem(id: "\(index)-l", name: subject.name, kind: kindLost, value: s.lost))
            items.append(BarItem(id: "\(index)-r", name: subject.name, kind: kindRemaining, value: s.remaining))
        }
        return items
    }

    private var barCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Баллы по предметам")
                .font(.headline)
            Text("Зелёным показано набранное, красным потерянное, синим то, что ещё можно получить.")
                .font(.caption)
                .foregroundColor(.secondary)

            Chart(bars) { item in
                BarMark(
                    x: .value("Баллы", item.value),
                    y: .value("Предмет", item.name)
                )
                .foregroundStyle(by: .value("Тип", item.kind))
            }
            .chartForegroundStyleScale([
                kindEarned: Color.green,
                kindLost: Color.red.opacity(0.6),
                kindRemaining: Color.blue.opacity(0.35)
            ])
            .chartLegend(position: .bottom)
            .frame(height: max(170, CGFloat(store.subjects.count) * 58))
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(14)
    }

    // MARK: Рост баллов во времени

    private var progressPoints: [ProgressPoint] {
        var result: [ProgressPoint] = []
        for (si, subject) in store.subjects.enumerated() {
            var graded: [(Date, Double)] = []
            for work in subject.works {
                if let date = work.earnedDate, let points = work.earnedPoints {
                    graded.append((date, points))
                }
            }
            graded.sort { $0.0 < $1.0 }

            var total = 0.0
            for (i, item) in graded.enumerated() {
                total += item.1
                result.append(ProgressPoint(id: "\(si)-\(i)", subject: subject.name, date: item.0, total: total))
            }
        }
        return result
    }

    private var subjectNames: [String] {
        var names: [String] = []
        for subject in store.subjects where !names.contains(subject.name) {
            names.append(subject.name)
        }
        return names
    }

    private var subjectColors: [Color] {
        return subjectNames.map { name -> Color in
            let found = store.subjects.first { $0.name == name }
            return Palette.color(found?.colorIndex ?? 0)
        }
    }

    private var lineCard: some View {
        let points = progressPoints
        let names = subjectNames
        let colors = subjectColors

        return VStack(alignment: .leading, spacing: 10) {
            Text("Прогресс за семестр")
                .font(.headline)
            Text("Как росла сумма баллов по каждому предмету.")
                .font(.caption)
                .foregroundColor(.secondary)

            if points.isEmpty {
                Text("Пока нет оценённых работ. Внесите баллы, и здесь появится график.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 20)
            } else {
                Chart(points) { point in
                    LineMark(
                        x: .value("Дата", point.date),
                        y: .value("Баллы", point.total)
                    )
                    .foregroundStyle(by: .value("Предмет", point.subject))

                    PointMark(
                        x: .value("Дата", point.date),
                        y: .value("Баллы", point.total)
                    )
                    .foregroundStyle(by: .value("Предмет", point.subject))
                }
                .chartForegroundStyleScale(domain: names, range: colors)
                .chartLegend(position: .bottom)
                .frame(height: 260)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}
