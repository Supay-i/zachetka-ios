import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        TabView {
            SubjectsView()
                .tabItem { Label("Предметы", systemImage: "books.vertical") }

            DeadlinesView()
                .tabItem { Label("Сдачи", systemImage: "calendar.badge.clock") }

            StatsView()
                .tabItem { Label("Статистика", systemImage: "chart.bar.xaxis") }

            SettingsView()
                .tabItem { Label("Настройки", systemImage: "gearshape") }
        }
        .onAppear {
            store.rescheduleNotifications()
        }
    }
}
