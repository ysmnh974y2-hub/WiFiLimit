import Foundation

struct DailyUsage: Codable, Identifiable {
    var id: String { dayKey }
    let dayKey: String
    var date: Date
    var downloadedBytes: Int64
    var uploadedBytes: Int64
    var lastUpdated: Date?
    var notifiedThresholds: [Int]

    var totalBytes: Int64 {
        max(0, downloadedBytes) + max(0, uploadedBytes)
    }

    init(date: Date = .now) {
        self.date = date
        self.dayKey = Self.key(for: date)
        self.downloadedBytes = 0
        self.uploadedBytes = 0
        self.lastUpdated = nil
        self.notifiedThresholds = []
    }

    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d",
                      parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
