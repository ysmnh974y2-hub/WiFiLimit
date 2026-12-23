import SwiftUI
import Charts

struct HistoryView: View {
    @EnvironmentObject private var store: UsageStore

    private var records: [DailyUsage] {
        let combined = [store.today] + store.history.filter { $0.dayKey != store.today.dayKey }
        return Array(combined.sorted { $0.date < $1.date }.suffix(14))
    }

    var body: some View {
        NavigationStack {
            List {
                if !records.isEmpty {
                    Section("Використання за дні") {
                        Chart(records) { record in
                            BarMark(
                                x: .value("День", record.date, unit: .day),
                                y: .value("GB", Double(record.totalBytes) / 1_000_000_000)
                            )
                            .foregroundStyle(.green.gradient)
                        }
                        .frame(height: 190)
                        .chartYAxisLabel("GB")
                    }
                }

                Section("Історія") {
                    ForEach(records.reversed()) { record in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(record.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.headline)
                                Text("↓ \(format(record.downloadedBytes))  ↑ \(format(record.uploadedBytes))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(format(record.totalBytes))
                                .font(.headline.monospacedDigit())
                        }
                    }
                }
            }
            .navigationTitle("Історія")
            .overlay {
                if records.isEmpty {
                    ContentUnavailableView("Історії ще немає",
                                           systemImage: "chart.bar",
                                           description: Text("Дані з'являться після вимірювань."))
                }
            }
        }
    }

    private func format(_ bytes: Int64) -> String {
        String(format: "%.2f GB", Double(max(0, bytes)) / 1_000_000_000)
    }
}
