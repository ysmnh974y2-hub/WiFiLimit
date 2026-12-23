import Foundation

struct AppSettings: Codable {
    var dailyLimitBytes: Int64 = 2_000_000_000
    var resetHour: Int = 0
    var resetMinute: Int = 0
    var notificationsEnabled: Bool = true
    var alertThresholds: [Int] = [70, 90, 100]

    static let defaults = AppSettings()
}
