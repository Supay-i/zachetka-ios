import SwiftUI
import UserNotifications

@main
struct ZachetkaApp: App {
    @StateObject private var store = AppStore()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationManager.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environment(\.locale, Locale(identifier: "ru_RU"))
        }
    }
}
