import Foundation
import SwiftUI
import WidgetKit
import WidgetKit

@MainActor
final class UsageStore: ObservableObject {
    @Published var settings = AppSettings.defaults
    @Published private(set) var today = DailyUsage()
    @Published private(set) var history: [DailyUsage] = []
    @Published private(set) var isWiFiActive = false
    @Published private(set) var statusMessage = "Очікування перевірки Wi-Fi"
    @Published private(set) var lastSample: Date?

    private let monitor = WiFiInterfaceMonitor()
    private let defaults = UserDefaults.standard
    private let appGroupDefaults = UserDefaults(suiteName: "group.com.example.WiFiLimit")
    private let settingsKey = "wifiLimit.settings.v1"
    private let historyKey = "wifiLimit.history.v1"
    private let previousDownloadKey = "wifiLimit.previous.download"
    private let previousUploadKey = "wifiLimit.previous.upload"
    private let previousSampleDateKey = "wifiLimit.previous.date"

    func start() async {
        load()
        await refresh()
    }

    func load() {
        if let data = defaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = decoded
        }
        if let data = defaults.data(forKey: historyKey),
           let decoded = try? JSONDecoder().decode([DailyUsage].self, from: data) {
            history = decoded.sorted { $0.date > $1.date }
        }
        rollToCurrentDayIfNeeded()
        publishWidgetData()
    }

    func refresh() async {
        do {
            let snapshot = try monitor.readSnapshot()
            isWiFiActive = true
            statusMessage = "Wi-Fi активний · вимірювання приблизне"
            process(snapshot)
        } catch {
            isWiFiActive = false
            statusMessage = error.localizedDescription
            lastSample = .now
        }
    }

    func updateSettings(_ newSettings: AppSettings) {
        settings = newSettings
        persist()
    }

    func requestNotifications() async {
        _ = await NotificationManager.requestPermission()
    }

    private func process(_ snapshot: WiFiTrafficSnapshot) {
        rollToCurrentDayIfNeeded()

        let oldDownload = defaults.object(forKey: previousDownloadKey) as? Int64
        let oldUpload = defaults.object(forKey: previousUploadKey) as? Int64
        let previousDate = defaults.object(forKey: previousSampleDateKey) as? Date

        let currentDownload = Int64(clamping: snapshot.receivedBytes)
        let currentUpload = Int64(clamping: snapshot.sentBytes)

        guard let oldDownload, let oldUpload, let previousDate else {
            saveBaseline(download: currentDownload, upload: currentUpload, date: snapshot.timestamp)
            today.lastUpdated = snapshot.timestamp
            lastSample = snapshot.timestamp
            persist()
            return
        }

        // A sample gap spanning the configured reset time cannot be split reliably.
        if calendarDayChanged(previousDate, snapshot.timestamp) {
            saveBaseline(download: currentDownload, upload: currentUpload, date: snapshot.timestamp)
            today.lastUpdated = snapshot.timestamp
            lastSample = snapshot.timestamp
            statusMessage = "Новий день: початковий рівень встановлено; пропущений трафік не розподілено."
            persist()
            return
        }

        guard currentDownload >= oldDownload, currentUpload >= oldUpload else {
            saveBaseline(download: currentDownload, upload: currentUpload, date: snapshot.timestamp)
            statusMessage = "Системні лічильники скинулися; створено нову точку відліку."
            persist()
            return
        }

        let oldTotal = today.totalBytes
        today.downloadedBytes += currentDownload - oldDownload
        today.uploadedBytes += currentUpload - oldUpload
        today.lastUpdated = snapshot.timestamp
        lastSample = snapshot.timestamp

        let calculator = TrafficCalculator(limitBytes: settings.dailyLimitBytes)
        let crossed = calculator.crossedThresholds(
            previous: oldTotal,
            current: today.totalBytes,
            thresholds: settings.alertThresholds,
            alreadyNotified: today.notifiedThresholds
        )

        for threshold in crossed {
            today.notifiedThresholds.append(threshold)
            if settings.notificationsEnabled {
                NotificationManager.sendThreshold(
                    threshold,
                    usedGB: calculator.gigabytes(today.totalBytes)
                )
            }
        }

        saveBaseline(download: currentDownload, upload: currentUpload, date: snapshot.timestamp)
        persist()
    }

    private var calendar: Calendar {
        var value = Calendar.current
        value.timeZone = .current
        return value
    }

    private func calendarDayChanged(_ first: Date, _ second: Date) -> Bool {
        let a = calendar.dateComponents([.year, .month, .day], from: first)
        let b = calendar.dateComponents([.year, .month, .day], from: second)
        return a != b
    }

    private func rollToCurrentDayIfNeeded() {
        let key = DailyUsage.key(for: .now)
        guard today.dayKey != key else { return }

        if today.totalBytes > 0 || today.lastUpdated != nil {
            history.removeAll { $0.dayKey == today.dayKey }
            history.insert(today, at: 0)
        }
        today = DailyUsage()
        history = Array(history.prefix(14))
        persist()
    }

    private func saveBaseline(download: Int64, upload: Int64, date: Date) {
        defaults.set(download, forKey: previousDownloadKey)
        defaults.set(upload, forKey: previousUploadKey)
        defaults.set(date, forKey: previousSampleDateKey)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: settingsKey)
        }
        var all = history
        all.removeAll { $0.dayKey == today.dayKey }
        all.insert(today, at: 0)
        history = Array(all.sorted { $0.date > $1.date }.prefix(14))
        if let data = try? JSONEncoder().encode(history) {
            defaults.set(data, forKey: historyKey)
        }
        publishWidgetData()
    }

    private func publishWidgetData() {
        let suite = appGroupDefaults ?? defaults
        suite.set(today.totalBytes, forKey: "widget.usedBytes")
        suite.set(settings.dailyLimitBytes, forKey: "widget.limitBytes")
        suite.set(today.lastUpdated, forKey: "widget.lastUpdated")
        WidgetCenter.shared.reloadAllTimelines()
    }
}
