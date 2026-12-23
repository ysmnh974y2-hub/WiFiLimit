import SwiftUI

@main
struct WiFiLimitApp: App {
    @StateObject private var store = UsageStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task { await store.start() }
        }
    }
}
