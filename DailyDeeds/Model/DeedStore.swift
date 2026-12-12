import Foundation
import SwiftData

/// Built-in deeds. Keys are stable so day records keep pointing at them.
enum Catalog {
    struct Item {
        let key: String
        let name: String
        let kind: DeedKind
        var season: Season? = nil
    }

    static let prayers: [Item] = [
        Item(key: "fajr", name: "Fajr", kind: .prayer),
        Item(key: "dhuhr", name: "Dhuhr", kind: .prayer),
        Item(key: "asr", name: "Asr", kind: .prayer),
        Item(key: "maghrib", name: "Maghrib", kind: .prayer),
        Item(key: "isha", name: "Isha", kind: .prayer),
    ]

    static let deeds: [Item] = [
        Item(key: "adhkar", name: "Morning adhkar", kind: .worship),
        Item(key: "quran", name: "Read Quran", kind: .worship),
        Item(key: "sadaqah", name: "Gave sadaqah", kind: .charity),
        Item(key: "parents", name: "Called my parents", kind: .family),
        Item(key: "help", name: "Helped someone", kind: .kindness),
        Item(key: "smile", name: "Smiled at a stranger", kind: .kindness),
    ]

    static let seasonal: [Item] = [
        Item(key: "ramadan.fast", name: "Fasted today", kind: .worship, season: .ramadan),
        Item(key: "ramadan.taraweeh", name: "Prayed taraweeh", kind: .worship, season: .ramadan),
        Item(key: "ramadan.quran", name: "Extra Quran", kind: .worship, season: .ramadan),
        Item(key: "hijjah.fast", name: "Fasted today", kind: .worship, season: .dhulHijjah),
        Item(key: "hijjah.takbir", name: "Said the takbir", kind: .worship, season: .dhulHijjah),
        Item(key: "hijjah.sadaqah", name: "Gave sadaqah", kind: .charity, season: .dhulHijjah),
    ]
}

enum DeedStore {
    static func startOfDay(_ date: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// Adds the built-in deeds the first time the app runs, and any new built-ins later.
    static func seedIfNeeded(_ context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<Deed>())) ?? []
        let keys = Set(existing.map(\.key))
        var order = (existing.map(\.sortOrder).max() ?? -1) + 1
        for item in Catalog.prayers + Catalog.deeds + Catalog.seasonal where !keys.contains(item.key) {
            context.insert(Deed(key: item.key, name: item.name, kind: item.kind, sortOrder: order, isBuiltIn: true, season: item.season))
            order += 1
        }
        try? context.save()
    }

    static func record(for date: Date, in context: ModelContext) -> DayRecord {
        let day = startOfDay(date)
        var descriptor = FetchDescriptor<DayRecord>(predicate: #Predicate { $0.day == day })
        descriptor.fetchLimit = 1
        if let found = try? context.fetch(descriptor).first {
            return found
        }
        let record = DayRecord(day: day)
        context.insert(record)
        return record
    }

    static func records(from start: Date, to end: Date, in context: ModelContext) -> [DayRecord] {
        let descriptor = FetchDescriptor<DayRecord>(
            predicate: #Predicate { $0.day >= start && $0.day <= end },
            sortBy: [SortDescriptor(\.day)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// The good deeds (not prayers) that should show on a given day.
    static func visibleDeeds(_ all: [Deed], on date: Date, seasons: Set<Season>) -> [Deed] {
        let day = startOfDay(date)
        return all
            .filter { !$0.isPrayer && !$0.isHidden }
            .filter { deed in
                if let season = deed.season { return seasons.contains(season) }
                if deed.frequency == .justOnce { return deed.onceDay == day }
                return true
            }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    static func prayers(_ all: [Deed]) -> [Deed] {
        let order = Catalog.prayers.map(\.key)
        return all
            .filter(\.isPrayer)
            .sorted { (order.firstIndex(of: $0.key) ?? 0) < (order.firstIndex(of: $1.key) ?? 0) }
    }
}
