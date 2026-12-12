import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Deed.sortOrder) private var allDeeds: [Deed]
    @AppStorage(SettingsKey.ramadanMode) private var ramadanMode = false
    @AppStorage(SettingsKey.hijjahMode) private var hijjahMode = false

    @State private var record: DayRecord?
    @State private var showQuietMoment = false

    private var seasons: Set<Season> {
        var set = Set<Season>()
        if ramadanMode { set.insert(.ramadan) }
        if hijjahMode { set.insert(.dhulHijjah) }
        return set
    }

    private var prayers: [Deed] { DeedStore.prayers(allDeeds) }
    private var deeds: [Deed] { DeedStore.visibleDeeds(allDeeds, on: .now, seasons: seasons) }

    private var light: LanternLight {
        let keys = Set((prayers + deeds).map(\.key))
        let done = record?.completedKeys.filter { keys.contains($0) }.count ?? 0
        return LanternLight(goodCount: done, possible: keys.count, unforgiven: record?.unforgivenSlips.count ?? 0)
    }

    var body: some View {
        ScreenScroll {
            HStack(alignment: .bottom) {
                ScreenHeader(eyebrow: Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)), title: "Today")
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "lock")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Settings and privacy")
            }

            lanternCard

            prayersSection
            deedsSection
            slipsSection
        }
        .onAppear(perform: load)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { load() }
        }
        .sheet(isPresented: $showQuietMoment) {
            QuietMomentView()
        }
    }

    private func load() {
        let today = DeedStore.startOfDay()
        if record?.day != today {
            record = DeedStore.record(for: today, in: context)
        }
    }

    // MARK: Lantern

    private var lanternCard: some View {
        ZStack(alignment: .bottom) {
            LanternView(light: light)
            LinearGradient(colors: [Palette.card.opacity(0), Palette.card.opacity(0.85)], startPoint: .top, endPoint: .bottom)
                .frame(height: 110)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(light.goodCount)")
                        .font(Typeface.serif(44))
                        .foregroundStyle(Palette.cardText)
                        .contentTransition(.numericText())
                    Text("GOOD DEEDS TODAY")
                        .font(Typeface.sans(11, .medium, relativeTo: .caption))
                        .tracking(1.4)
                        .foregroundStyle(Palette.cardMuted)
                }
                Spacer()
                Text(light.mood)
                    .font(Typeface.serifItalic(15))
                    .foregroundStyle(Palette.cardSoft)
                    .multilineTextAlignment(.trailing)
                    .animation(.easeInOut(duration: 0.6), value: light.mood)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 22)
        }
        .frame(height: 360)
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(light.goodCount) good deeds today. \(light.mood).")
    }

    // MARK: Prayers

    private var prayersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Prayers")
            VStack(spacing: 0) {
                Hairline()
                HStack(spacing: 0) {
                    ForEach(prayers) { prayer in
                        let on = record?.isDone(prayer.key) ?? false
                        Button {
                            toggle(prayer.key)
                        } label: {
                            VStack(spacing: 8) {
                                Circle()
                                    .fill(on ? Palette.brass : .clear)
                                    .overlay(Circle().stroke(on ? Palette.brass : Palette.ring, lineWidth: 1.25))
                                    .frame(width: 14, height: 14)
                                Text(prayer.name)
                                    .font(Typeface.sans(13, .medium))
                                    .foregroundStyle(on ? Palette.ink : Palette.muted)
                            }
                            .frame(maxWidth: .infinity, minHeight: 64)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                        .accessibilityHint(on ? "Prayed" : "Not yet")
                    }
                }
                Hairline()
            }
        }
    }

    // MARK: Good deeds

    private var deedsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Good deeds")
            VStack(spacing: 0) {
                Hairline()
                ForEach(deeds) { deed in
                    let on = record?.isDone(deed.key) ?? false
                    Button {
                        toggle(deed.key)
                    } label: {
                        HStack(spacing: 14) {
                            Text(deed.name)
                                .font(Typeface.sans(16))
                                .foregroundStyle(Palette.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            ZStack {
                                Circle()
                                    .fill(on ? Palette.ink : .clear)
                                    .overlay(Circle().stroke(on ? Palette.ink : Palette.ring, lineWidth: 1.25))
                                if on {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Palette.ivory)
                                }
                            }
                            .frame(width: 24, height: 24)
                        }
                        .frame(minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                    Hairline()
                }
                NavigationLink {
                    AddDeedView()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus").font(.system(size: 14, weight: .medium))
                        Text("Add a deed").font(Typeface.sans(15, .medium))
                    }
                    .foregroundStyle(Palette.brass)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                }
            }
        }
    }

    // MARK: Slips

    private var slipsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Slips")
                Spacer()
                Label("Only you can see these", systemImage: "lock")
                    .font(Typeface.sans(12))
                    .foregroundStyle(Palette.muted)
                    .labelStyle(.titleAndIcon)
            }
            Text("A slip dims your lantern a little. Seeking forgiveness brings the light back.")
                .font(Typeface.sans(13))
                .foregroundStyle(Palette.muted)
                .lineSpacing(3)

            FlowLayout(spacing: 8) {
                ForEach(SlipOption.quickChips) { slip in
                    let on = record?.notedSlips.contains(slip.rawValue) ?? false
                    Button {
                        record?.toggleSlip(slip)
                    } label: {
                        HStack(spacing: 8) {
                            Circle().fill(on ? Palette.muted : Palette.track).frame(width: 6, height: 6)
                            Text(slip.label).font(Typeface.sans(14, .medium)).foregroundStyle(Palette.ink)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(on ? Palette.slipOn : .clear, in: Capsule())
                        .overlay(Capsule().stroke(on ? Palette.slipBorderOn : Palette.track, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
                Button {
                    showQuietMoment = true
                } label: {
                    Text("Something else")
                        .font(Typeface.sans(14, .medium))
                        .foregroundStyle(Palette.muted)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .overlay(Capsule().stroke(Palette.chipBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)

            if let record, !record.notedSlips.isEmpty {
                forgivenessCard(record)
                    .padding(.top, 6)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: record?.notedSlips.isEmpty)
    }

    private func forgivenessCard(_ record: DayRecord) -> some View {
        let open = record.hasUnforgivenSlips
        return VStack(alignment: .leading, spacing: 12) {
            Text(open ? "Your lantern has dimmed" : "Your light is back")
                .font(Typeface.serif(16, relativeTo: .headline))
                .foregroundStyle(Palette.cardText)
            Text(open
                 ? "Say astaghfirullah sincerely and resolve to do better. Allah’s mercy is wider than any slip."
                 : "Alhamdulillah. Keep going, one good deed at a time.")
                .font(Typeface.sans(13))
                .foregroundStyle(Palette.cardMuted)
                .lineSpacing(3)
            HStack(spacing: 12) {
                Button {
                    record.seekForgiveness()
                } label: {
                    Text(open ? "I sought forgiveness" : "Forgiveness sought")
                        .font(Typeface.sans(14, .medium))
                        .foregroundStyle(open ? Palette.card : Palette.cardSoft)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 44)
                        .background(open ? Palette.lanternLine : .clear, in: Capsule())
                        .overlay(Capsule().stroke(Palette.lanternLine, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(!open)

                Button("Take a quiet moment") { showQuietMoment = true }
                    .font(Typeface.sans(13))
                    .foregroundStyle(Palette.cardSoft)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func toggle(_ key: String) {
        withAnimation(.easeInOut(duration: 0.25)) {
            record?.toggle(key)
        }
    }
}
