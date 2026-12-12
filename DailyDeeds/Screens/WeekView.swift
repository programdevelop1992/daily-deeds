import SwiftData
import SwiftUI

/// This week: a small lantern for each day, the prayer grid, gentle patterns and the wins
/// the person wrote. Slips never appear here.
struct WeekView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Deed.sortOrder) private var allDeeds: [Deed]
    @AppStorage(SettingsKey.ramadanMode) private var ramadanMode = false
    @AppStorage(SettingsKey.hijjahMode) private var hijjahMode = false

    @State private var records: [Date: DayRecord] = [:]

    private let calendar = Calendar.current

    private var days: [Date] {
        let today = DeedStore.startOfDay()
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private var today: Date { DeedStore.startOfDay() }

    private var seasons: Set<Season> {
        var set = Set<Season>()
        if ramadanMode { set.insert(.ramadan) }
        if hijjahMode { set.insert(.dhulHijjah) }
        return set
    }

    private var prayers: [Deed] { DeedStore.prayers(allDeeds) }

    private func items(on day: Date) -> [Deed] {
        prayers + DeedStore.visibleDeeds(allDeeds, on: day, seasons: seasons)
    }

    /// Good deeds only. Past slips do not dim the week view.
    private func light(on day: Date) -> LanternLight {
        let keys = Set(items(on: day).map(\.key))
        let done = records[day]?.completedKeys.filter { keys.contains($0) }.count ?? 0
        return LanternLight(goodCount: done, possible: keys.count, unforgiven: 0)
    }

    private var rangeLabel: String {
        guard let first = days.first, let last = days.last else { return "" }
        let sameMonth = calendar.isDate(first, equalTo: last, toGranularity: .month)
        let start = sameMonth ? first.formatted(.dateTime.day()) : first.formatted(.dateTime.day().month(.wide))
        return "\(start) – \(last.formatted(.dateTime.day().month(.wide)))"
    }

    private var brightestLine: String {
        let elapsed = days.filter { $0 <= today }
        guard let best = elapsed.max(by: { light(on: $0).level < light(on: $1).level }),
              light(on: best).goodCount > 0 else {
            return "Your lantern is waiting for its first light"
        }
        let name = calendar.isDate(best, inSameDayAs: today) ? "today" : "on " + best.formatted(.dateTime.weekday(.wide))
        return "Your lantern was brightest \(name)"
    }

    var body: some View {
        ScreenScroll {
            ScreenHeader(eyebrow: rangeLabel, title: "This week")
            lanternsCard
            prayerGrid
            patterns
            wins
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard let first = days.first, let last = days.last else { return }
        let found = DeedStore.records(from: first, to: last, in: context)
        records = Dictionary(found.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a })
    }

    // MARK: Lanterns

    private var lanternsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(brightestLine)
                .font(Typeface.serifItalic(16))
                .foregroundStyle(Palette.cardSoft)
                .padding(.horizontal, 8)
            HStack(spacing: 0) {
                ForEach(days, id: \.self) { day in
                    let isToday = calendar.isDate(day, inSameDayAs: today)
                    VStack(spacing: 8) {
                        MiniLantern(light: day > today ? LanternLight(goodCount: 0, possible: 1, unforgiven: 0) : light(on: day))
                            .opacity(day > today ? 0.35 : 1)
                        Text(day.formatted(.dateTime.weekday(.narrow)))
                            .font(Typeface.sans(11, .medium))
                            .foregroundStyle(Palette.cardMuted)
                        Text(day.formatted(.dateTime.day()))
                            .font(Typeface.sans(13, isToday ? .semibold : .regular))
                            .foregroundStyle(isToday ? Palette.cardText : Palette.cardMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide))): \(light(on: day).goodCount) good deeds")
                }
            }
        }
        .padding(.top, 20)
        .padding(.horizontal, 12)
        .padding(.bottom, 16)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: Prayer grid

    private var prayerGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Prayers")
            VStack(spacing: 0) {
                Hairline()
                ForEach(prayers) { prayer in
                    HStack(spacing: 0) {
                        Text(prayer.name)
                            .font(Typeface.sans(14, .medium))
                            .foregroundStyle(Palette.ink)
                            .frame(width: 80, alignment: .leading)
                        ForEach(days, id: \.self) { day in
                            PrayerMark(state: markState(prayer.key, on: day))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(minHeight: 40)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(prayer.name): prayed on \(days.filter { records[$0]?.isDone(prayer.key) ?? false }.count) days this week")
                    Hairline()
                }
            }
            Text("Filled: prayed. Outline: missed. Dashed: still to come today.")
                .font(Typeface.sans(12))
                .foregroundStyle(Palette.muted)
        }
    }

    private func markState(_ key: String, on day: Date) -> PrayerMark.State {
        if records[day]?.isDone(key) ?? false { return .done }
        if day >= today { return .upcoming }
        return .missed
    }

    // MARK: Patterns

    private struct Pattern {
        let name: String
        let done: Int
        let of: Int
    }

    private var patternPair: (steady: Pattern?, grow: Pattern?) {
        let elapsed = days.filter { $0 <= today }
        guard elapsed.count >= 2 else { return (nil, nil) }
        let daily = items(on: today).filter { $0.isPrayer || $0.frequency == .everyDay }
        let stats = daily.map { deed in
            Pattern(name: deed.name, done: elapsed.filter { records[$0]?.isDone(deed.key) ?? false }.count, of: elapsed.count)
        }
        let steady = stats.filter { $0.done > 0 }.max { $0.done < $1.done }
        let grow = stats.filter { $0.done < $0.of && $0.name != steady?.name }.min { $0.done < $1.done }
        return (steady, grow)
    }

    @ViewBuilder
    private var patterns: some View {
        let pair = patternPair
        if pair.steady != nil || pair.grow != nil {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("Patterns")
                VStack(spacing: 0) {
                    Hairline()
                    if let steady = pair.steady {
                        patternRow("Most steady", steady)
                        Hairline()
                    }
                    if let grow = pair.grow {
                        patternRow("Room to grow", grow)
                        Hairline()
                    }
                }
            }
        }
    }

    private func patternRow(_ title: String, _ pattern: Pattern) -> some View {
        HStack {
            Text(title)
                .font(Typeface.sans(13))
                .foregroundStyle(Palette.muted)
                .frame(width: 110, alignment: .leading)
            Text("\(pattern.name) · \(pattern.done) of \(pattern.of) days")
                .font(Typeface.sans(15, .medium))
                .foregroundStyle(Palette.ink)
            Spacer()
        }
        .frame(minHeight: 52)
    }

    // MARK: Wins

    private struct WrittenWin: Identifiable {
        let day: Date
        let text: String
        var id: Date { day }
    }

    @ViewBuilder
    private var wins: some View {
        let written = days.reversed().compactMap { day -> WrittenWin? in
            guard let win = records[day]?.win.trimmingCharacters(in: .whitespacesAndNewlines), !win.isEmpty else { return nil }
            return WrittenWin(day: day, text: win)
        }
        if !written.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel("Wins you wrote")
                ForEach(written) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("“\(item.text)”")
                            .font(Typeface.serifItalic(17))
                            .foregroundStyle(Palette.ink)
                        Text(item.day.formatted(.dateTime.weekday(.wide)))
                            .font(Typeface.sans(12))
                            .foregroundStyle(Palette.muted)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

struct PrayerMark: View {
    enum State { case done, missed, upcoming }
    let state: State

    var body: some View {
        Group {
            switch state {
            case .done:
                Circle().fill(Palette.brass)
            case .missed:
                Circle().stroke(Palette.ring, lineWidth: 1.25)
            case .upcoming:
                Circle().stroke(Palette.ring, style: StrokeStyle(lineWidth: 1.25, dash: [2, 2]))
            }
        }
        .frame(width: 12, height: 12)
    }
}
