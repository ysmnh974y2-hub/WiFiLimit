import WidgetKit
import SwiftUI

private let appGroupID = "group.com.example.WiFiLimit"

struct WiFiLimitEntry: TimelineEntry {
    let date: Date
    let usedBytes: Int64
    let limitBytes: Int64
    let lastUpdated: Date?
}

struct WiFiLimitProvider: TimelineProvider {
    func placeholder(in context: Context) -> WiFiLimitEntry {
        WiFiLimitEntry(date: .now, usedBytes: 650_000_000,
                       limitBytes: 2_000_000_000, lastUpdated: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (WiFiLimitEntry) -> Void) {
        completion(readEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WiFiLimitEntry>) -> Void) {
        let entry = readEntry()
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(30 * 60))))
    }

    private func readEntry() -> WiFiLimitEntry {
        let defaults = UserDefaults(suiteName: appGroupID)
        let used = defaults?.object(forKey: "widget.usedBytes") as? Int64 ?? 0
        let limit = defaults?.object(forKey: "widget.limitBytes") as? Int64 ?? 2_000_000_000
        let updated = defaults?.object(forKey: "widget.lastUpdated") as? Date
        return WiFiLimitEntry(date: .now, usedBytes: used, limitBytes: limit, lastUpdated: updated)
    }
}

struct WiFiLimitWidgetView: View {
    let entry: WiFiLimitEntry

    private var remaining: Int64 {
        max(0, entry.limitBytes - entry.usedBytes)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("WiFi Limit")
                .font(.headline)
            Text(String(format: "%.2f GB", Double(remaining) / 1_000_000_000))
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.7)
            Text("залишилось")
                .font(.caption)
                .foregroundStyle(.secondary)
            ProgressView(value: entry.limitBytes > 0
                         ? min(1, Double(entry.usedBytes) / Double(entry.limitBytes)) : 0)
                .tint(.green)
            Text("Дані можуть бути неповними")
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

@main
struct WiFiLimitWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WiFiLimitWidget", provider: WiFiLimitProvider()) { entry in
            WiFiLimitWidgetView(entry: entry)
        }
        .configurationDisplayName("WiFi Limit")
        .description("Показує приблизний залишок денного ліміту.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
