import Foundation
import UserNotifications

enum NotificationManager {
    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func sendThreshold(_ threshold: Int, usedGB: String) {
        let content = UNMutableNotificationContent()
        content.title = "Ліміт Wi-Fi трафіку"
        content.body = "Використано \(threshold)% денного ліміту (\(usedGB))."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "wifi-limit-\(threshold)-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}
