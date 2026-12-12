import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.lockEnabled) private var lockEnabled = true
    @AppStorage(SettingsKey.remindAfterPrayer) private var remindAfterPrayer = true
    @AppStorage(SettingsKey.nightReflection) private var nightReflection = true
    @AppStorage(SettingsKey.ramadanMode) private var ramadanMode = false
    @AppStorage(SettingsKey.hijjahMode) private var hijjahMode = false

    var body: some View {
        ScreenScroll {
            BackButton(title: "Today") { dismiss() }
            ScreenHeader(eyebrow: "Daily deeds", title: "Settings")

            group("Privacy") {
                toggleRow("Lock with Face ID", "Passcode as a backup", isOn: $lockEnabled)
                HStack(spacing: 12) {
                    RowLabel(title: "Your data stays on this phone", detail: "Nothing is shared or uploaded")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "iphone")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(Palette.muted)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 64)
                Hairline()
            }

            group("Reminders") {
                toggleRow("After each prayer", "A quiet nudge to log your deeds", isOn: $remindAfterPrayer)
                toggleRow("Night reflection", "After Isha", isOn: $nightReflection)
                linkRow("Prayer times", "Set roughly when you pray, for reminders") { PrayerTimesView() }
            }

            group("Seasons") {
                toggleRow("Ramadan mode", "Adds fasting, taraweeh and extra Quran", isOn: $ramadanMode)
                toggleRow("First ten days of Dhul Hijjah", "Adds fasting, takbir and sadaqah", isOn: $hijjahMode)
            }

            group("Deeds") {
                linkRow("Edit my deeds", "Reorder, hide or add your own") { EditDeedsView() }
                linkRow("Sources", "The ayah or hadith behind each deed") { SourcesView() }
            }
        }
        .onChange(of: remindAfterPrayer) { _, on in Task { await Reminders.scheduleAfterPrayer(enabled: on) } }
        .onChange(of: nightReflection) { _, on in Task { await Reminders.scheduleNightReflection(enabled: on) } }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title)
            VStack(spacing: 0) {
                Hairline()
                content()
            }
        }
    }

    private func toggleRow(_ title: String, _ detail: String, isOn: Binding<Bool>) -> some View {
        VStack(spacing: 0) {
            Toggle(isOn: isOn) { RowLabel(title: title, detail: detail) }
                .toggleStyle(LanternToggleStyle())
                .frame(minHeight: 64)
            Hairline()
        }
    }

    private func linkRow<Destination: View>(_ title: String, _ detail: String, @ViewBuilder destination: () -> Destination) -> some View {
        VStack(spacing: 0) {
            NavigationLink(destination: destination) {
                HStack(spacing: 12) {
                    RowLabel(title: title, detail: detail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.muted)
                }
                .frame(minHeight: 64)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Hairline()
        }
    }
}

struct BackButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left").font(.system(size: 14, weight: .medium))
                Text(title).font(Typeface.sans(15, .medium))
            }
            .foregroundStyle(Palette.ink)
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }
}

// MARK: Prayer times

struct PrayerTimesView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.remindAfterPrayer) private var remindAfterPrayer = true
    @Query(sort: \Deed.sortOrder) private var allDeeds: [Deed]

    var body: some View {
        ScreenScroll {
            BackButton(title: "Settings") { dismiss() }
            ScreenHeader(eyebrow: "Reminders", title: "Prayer times")
            Text("Set roughly when you usually pray. Reminders come about 20 minutes after.")
                .font(Typeface.sans(14))
                .foregroundStyle(Palette.muted)
            VStack(spacing: 0) {
                Hairline()
                ForEach(Reminders.prayerKeys, id: \.self) { key in
                    PrayerTimeRow(key: key, name: Catalog.prayers.first { $0.key == key }?.name ?? key)
                    Hairline()
                }
                NightTimeRow()
                Hairline()
            }
        }
        .onDisappear {
            Task {
                await Reminders.scheduleAfterPrayer(enabled: remindAfterPrayer)
                await Reminders.scheduleNightReflection(enabled: UserDefaults.standard.object(forKey: SettingsKey.nightReflection) as? Bool ?? true)
                for deed in allDeeds where deed.remindAfterAsr && deed.frequency != .justOnce && !deed.isHidden {
                    await Reminders.scheduleDeedReminder(for: deed.key, name: deed.name)
                }
            }
        }
    }
}

private struct PrayerTimeRow: View {
    let key: String
    let name: String
    @State private var time = Date()

    var body: some View {
        DatePicker(selection: $time, displayedComponents: .hourAndMinute) {
            Text(name).font(Typeface.sans(15, .medium)).foregroundStyle(Palette.ink)
        }
        .frame(minHeight: 56)
        .onAppear { time = Self.date(fromMinutes: Reminders.prayerMinutes(key)) }
        .onChange(of: time) { _, new in
            UserDefaults.standard.set(Self.minutes(from: new), forKey: SettingsKey.prayerMinutes(key))
        }
    }

    static func date(fromMinutes minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }

    static func minutes(from date: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}

private struct NightTimeRow: View {
    @State private var time = Date()

    var body: some View {
        DatePicker(selection: $time, displayedComponents: .hourAndMinute) {
            Text("Night reflection").font(Typeface.sans(15, .medium)).foregroundStyle(Palette.ink)
        }
        .frame(minHeight: 56)
        .onAppear { time = PrayerTimeRow.date(fromMinutes: Reminders.nightMinutes()) }
        .onChange(of: time) { _, new in
            UserDefaults.standard.set(PrayerTimeRow.minutes(from: new), forKey: SettingsKey.nightReflectionMinutes)
        }
    }
}

// MARK: Edit my deeds

struct EditDeedsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Deed.sortOrder) private var allDeeds: [Deed]

    private var editable: [Deed] { allDeeds.filter { !$0.isPrayer && $0.season == nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 20) {
                BackButton(title: "Settings") { dismiss() }
                ScreenHeader(eyebrow: "Deeds", title: "Edit my deeds")
                Text("Drag to reorder. Hide a deed to keep it off Today. Your own deeds can be removed.")
                    .font(Typeface.sans(14))
                    .foregroundStyle(Palette.muted)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            List {
                ForEach(editable) { deed in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(deed.name)
                                .font(Typeface.sans(16))
                                .foregroundStyle(deed.isHidden ? Palette.muted : Palette.ink)
                            Text(deed.isBuiltIn ? deed.kind.rawValue : "\(deed.kind.rawValue) · \(deed.frequency.rawValue)")
                                .font(Typeface.sans(12))
                                .foregroundStyle(Palette.muted)
                        }
                        Spacer()
                        Button(deed.isHidden ? "Show" : "Hide") {
                            deed.isHidden.toggle()
                            if deed.isHidden { Reminders.cancelDeedReminder(for: deed.key) }
                        }
                        .font(Typeface.sans(14, .medium))
                        .foregroundStyle(Palette.brass)
                        .buttonStyle(.borderless)
                    }
                    .frame(minHeight: 48)
                    .listRowBackground(Palette.ivory)
                    .deleteDisabled(deed.isBuiltIn)
                }
                .onMove(perform: move)
                .onDelete(perform: delete)

                NavigationLink {
                    AddDeedView(backTitle: "My deeds")
                } label: {
                    Label("Add a deed", systemImage: "plus")
                        .font(Typeface.sans(15, .medium))
                        .foregroundStyle(Palette.brass)
                }
                .listRowBackground(Palette.ivory)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.editMode, .constant(.active))
        }
        .background(Palette.ivory.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func move(from source: IndexSet, to destination: Int) {
        var items = editable
        items.move(fromOffsets: source, toOffset: destination)
        for (index, deed) in items.enumerated() {
            deed.sortOrder = 100 + index
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let deed = editable[index]
            guard !deed.isBuiltIn else { continue }
            Reminders.cancelDeedReminder(for: deed.key)
            context.delete(deed)
        }
    }
}

// MARK: Sources

struct SourcesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScreenScroll {
            BackButton(title: "Settings") { dismiss() }
            ScreenHeader(eyebrow: "Deeds", title: "Sources")
            Text("Each deed will show the ayah or hadith behind it. These references are being gathered and checked by someone with knowledge before they appear here, so nothing is shown that hasn’t been verified.")
                .font(Typeface.sans(15))
                .foregroundStyle(Palette.muted)
                .lineSpacing(4)
        }
    }
}
