import SwiftData
import SwiftUI

/// The night reflection: today's light, one win, one thing to do better, then close the day.
struct ReflectView: View {
    var onClose: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Query(sort: \Deed.sortOrder) private var allDeeds: [Deed]
    @AppStorage(SettingsKey.ramadanMode) private var ramadanMode = false
    @AppStorage(SettingsKey.hijjahMode) private var hijjahMode = false

    @State private var record: DayRecord?
    @State private var showQuietMoment = false
    @FocusState private var focused: Bool

    private var seasons: Set<Season> {
        var set = Set<Season>()
        if ramadanMode { set.insert(.ramadan) }
        if hijjahMode { set.insert(.dhulHijjah) }
        return set
    }

    private var prayers: [Deed] { DeedStore.prayers(allDeeds) }

    private var light: LanternLight {
        let items = prayers + DeedStore.visibleDeeds(allDeeds, on: .now, seasons: seasons)
        let keys = Set(items.map(\.key))
        let done = record?.completedKeys.filter { keys.contains($0) }.count ?? 0
        return LanternLight(goodCount: done, possible: keys.count, unforgiven: record?.unforgivenSlips.count ?? 0)
    }

    private var prayersDone: Int {
        prayers.filter { record?.isDone($0.key) ?? false }.count
    }

    private var encouragement: String {
        switch (prayersDone, light.goodCount) {
        case (5, _): return "All five prayers. Alhamdulillah."
        case (_, 0): return "Tomorrow is a fresh page."
        case (let p, _) where p >= 3: return "A good day. Keep it steady."
        default: return "Every deed counts with Allah."
        }
    }

    var body: some View {
        ScreenScroll {
            ScreenHeader(
                eyebrow: Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)) + " · After Isha",
                title: "Tonight"
            )

            ZStack(alignment: .leading) {
                LanternView(light: light, anchorX: 0.77, zoom: 0.55)
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(light.goodCount)")
                        .font(Typeface.serif(44))
                        .foregroundStyle(Palette.cardText)
                    Text("GOOD DEEDS TODAY")
                        .font(Typeface.sans(11, .medium, relativeTo: .caption))
                        .tracking(1.4)
                        .foregroundStyle(Palette.cardMuted)
                    Text(encouragement)
                        .font(Typeface.serifItalic(15))
                        .foregroundStyle(Palette.cardSoft)
                }
                .frame(maxWidth: 180, alignment: .leading)
                .padding(.leading, 24)
            }
            .frame(height: 200)
            .background(Palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .accessibilityElement(children: .combine)

            VStack(alignment: .leading, spacing: 16) {
                SectionLabel("Looking back")
                reflectionField("One win today", placeholder: "Prayed Isha on time with my family", text: binding(\.win))
                reflectionField("One thing to do better tomorrow", placeholder: "Read Quran after Fajr", text: binding(\.improve))
            }

            VStack(spacing: 0) {
                Hairline()
                Button {
                    showQuietMoment = true
                } label: {
                    HStack(spacing: 12) {
                        RowLabel(title: "A quiet moment", detail: "Note a slip privately and seek forgiveness")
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

            PrimaryButton(title: record?.closedAt == nil ? "Close the day" : "Day closed. Update") {
                focused = false
                record?.closedAt = .now
                try? context.save()
                onClose()
            }
        }
        .onAppear {
            record = DeedStore.record(for: .now, in: context)
        }
        .sheet(isPresented: $showQuietMoment) {
            QuietMomentView()
        }
    }

    private func binding(_ keyPath: ReferenceWritableKeyPath<DayRecord, String>) -> Binding<String> {
        Binding(
            get: { record?[keyPath: keyPath] ?? "" },
            set: { record?[keyPath: keyPath] = $0 }
        )
    }

    private func reflectionField(_ title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(Typeface.serif(18, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
            TextField(placeholder, text: text, axis: .vertical)
                .lineLimit(2...4)
                .focused($focused)
                .font(Typeface.sans(15))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Palette.field, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.fieldBorder, lineWidth: 1))
                .accessibilityLabel(title)
        }
    }
}
