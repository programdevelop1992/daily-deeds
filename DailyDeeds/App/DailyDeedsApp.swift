import SwiftData
import SwiftUI

@main
struct DailyDeedsApp: App {
    let container: ModelContainer

    init() {
        Typeface.registerBundledFonts()
        do {
            // Stored only on this device: no CloudKit, nothing uploaded.
            let config = ModelConfiguration(cloudKitDatabase: .none)
            container = try ModelContainer(for: Deed.self, DayRecord.self, configurations: config)
        } catch {
            fatalError("Could not open the deeds store: \(error)")
        }
        DeedStore.seedIfNeeded(container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            LockGate {
                RootView()
            }
            .preferredColorScheme(.light)
            .tint(Palette.brass)
        }
        .modelContainer(container)
    }
}

/// Settings kept in UserDefaults on this device.
enum SettingsKey {
    static let lockEnabled = "lockEnabled"
    static let remindAfterPrayer = "remindAfterPrayer"
    static let nightReflection = "nightReflection"
    static let ramadanMode = "ramadanMode"
    static let hijjahMode = "hijjahMode"
    static let nightReflectionMinutes = "nightReflectionMinutes"
    static func prayerMinutes(_ key: String) -> String { "prayerMinutes.\(key)" }
}
