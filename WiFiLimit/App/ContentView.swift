import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: UsageStore

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Огляд", systemImage: "gauge.with.dots.needle.67percent") }

            HistoryView()
                .tabItem { Label("Історія", systemImage: "chart.bar") }

            SettingsView()
                .tabItem { Label("Налаштування", systemImage: "gearshape") }
        }
        .tint(.green)
    }
}
