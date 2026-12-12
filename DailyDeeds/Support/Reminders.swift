import Foundation
import UserNotifications

/// Local notifications only. Nothing leaves the phone.
///
/// Prayer times change through the year and by place. Until a prayer-time calculation is
/// added, the person sets an approximate time for each prayer in Settings, and reminders
/// fire shortly after it.
enum Reminders {
    static let prayerKeys = ["fajr", "dhuhr", "asr", "maghrib", "isha"]

    /// Rough defaults in minutes after midnight, used until the person adjusts them.
    static let defaultPrayerMinutes: [String: Int] = [
        "fajr": 5 * 60 + 30, "dhuhr": 12 * 60 + 30, "asr": 15 * 60 + 30, "maghrib": 18 * 60, "isha": 19 * 60 + 30,
    ]
    static let defaultNightMinutes = 21 * 60 + 30

    static func prayerMinutes(_ key: String, defaults: UserDefaults = .standard) -> Int {
        let stored = defaults.object(forKey: SettingsKey.prayerMinutes(key)) as? Int
        return stored ?? defaultPrayerMinutes[key] ?? 12 * 60
    }

    static func nightMinutes(defaults: UserDefaults = .standard) -> Int {
        (defaults.object(forKey: SettingsKey.nightReflectionMinutes) as? Int) ?? defaultNightMinutes
    }

    @discardableResult
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func scheduleAfterPrayer(enabled: Bool) async {
        let center = UNUserNotificationCenter.current()
        let ids = prayerKeys.map { "prayer.\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard enabled, await requestPermission() else { return }
        for key in prayerKeys {
            let content = UNMutableNotificationContent()
            content.title = "A quiet nudge"
            content.body = "Take a moment to log your deeds."
            await add(id: "prayer.\(key)", minutes: prayerMinutes(key) + 20, content: content)
        }
    }

    static func scheduleNightReflection(enabled: Bool) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["night"])
        guard enabled, await requestPermission() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Tonight"
        content.body = "One win, one thing to do better. Close the day gently."
        await add(id: "night", minutes: nightMinutes(), content: content)
    }

    static func scheduleDeedReminder(for key: String, name: String) async {
        guard await requestPermission() else { return }
        let content = UNMutableNotificationContent()
        content.title = name
        content.body = "A gentle reminder, if you have the chance today."
        await add(id: "deed.\(key)", minutes: prayerMinutes("asr") + 30, content: content)
    }

    static func cancelDeedReminder(for key: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["deed.\(key)"])
    }

    private static func add(id: String, minutes: Int, content: UNMutableNotificationContent) async {
        var components = DateComponents()
        components.hour = (minutes / 60) % 24
        components.minute = minutes % 60
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
