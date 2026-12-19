import SwiftData
import SwiftUI

/// Sirat al-mustaqeem: a straight brass line, and the person's trail beside it. Slips make
/// the trail drift off; good deeds and forgiveness bring it back. Pinch to see weeks,
/// months or a year. There are no numbers here, only the line.
struct PathView: View {
    @Query(sort: \DayRecord.day) private var records: [DayRecord]

    @State private var spanDays: Double = 7
    @State private var pinchStart: Double?

    private static let stops: [(label: String, days: Double)] = [("Week", 7), ("Month", 30), ("Year", 365)]

    private var trail: [PathTrail.Point] { PathTrail.trail(records: records) }
    private var currentOffset: Double { trail.last?.offset ?? 0 }

    var body: some View {
        let status = PathTrail.status(for: currentOffset)
        ScreenScroll {
            ScreenHeader(eyebrow: "Sirat al-mustaqeem", title: "The straight path")

            HStack(spacing: 8) {
                ForEach(Self.stops, id: \.days) { stop in
                    ChoiceChip(title: stop.label, isOn: nearestStop == stop.days) {
                        withAnimation(.easeInOut(duration: 0.5)) { spanDays = stop.days }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                PathCanvas(points: trail, spanDays: spanDays)
                    .frame(height: 300)
                    .background(Palette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(alignment: .topLeading) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(status.title)
                                .font(Typeface.serif(20, relativeTo: .headline))
                                .foregroundStyle(Palette.cardText)
                            Text(status.note)
                                .font(Typeface.serifItalic(14))
                                .foregroundStyle(Palette.cardSoft)
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 20)
                        .animation(.easeInOut(duration: 0.6), value: status.title)
                    }
                    .gesture(pinch)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(status.title). \(status.note)")
                    .accessibilityHint("Pinch, or use the Week, Month and Year buttons, to change how far back you see.")

                PathAxis(spanDays: spanDays)
                    .frame(height: 18)
                    .padding(.horizontal, PathCanvas.inset)
            }

            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("How the path moves")
                Text("Each slip takes your line a little off the path. A good deed brings it most of the way back, and seeking forgiveness brings you home. Only you can see this, and it never counts your slips.")
                    .font(Typeface.sans(14))
                    .foregroundStyle(Palette.muted)
                    .lineSpacing(4)
            }

            ayahCard
        }
    }

    private var nearestStop: Double {
        Self.stops.min { abs(log($0.days / spanDays)) < abs(log($1.days / spanDays)) }?.days ?? 7
    }

    /// Pinch in to see closer (a week), out to see further back (a month, a year).
    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStart ?? spanDays
                if pinchStart == nil { pinchStart = start }
                spanDays = min(max(start / value.magnification, 5), 400)
            }
            .onEnded { _ in
                pinchStart = nil
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { spanDays = nearestStop }
            }
    }

    private var ayahCard: some View {
        VStack(spacing: 10) {
            Text("اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ")
                .font(.system(size: 26))
                .foregroundStyle(Palette.ink)
                .environment(\.layoutDirection, .rightToLeft)
            Text("Ihdinas-siratal-mustaqeem")
                .font(Typeface.serifItalic(16))
                .foregroundStyle(Palette.ink)
            Text("Guide us to the straight path. Al-Fatihah 1:6")
                .font(Typeface.sans(13))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) { Hairline() }
        .overlay(alignment: .bottom) { Hairline() }
    }
}

/// Draws the straight path and the trail for the last `spanDays` days, ending now.
struct PathCanvas: View, Animatable {
    let points: [PathTrail.Point]
    var spanDays: Double

    var animatableData: Double {
        get { spanDays }
        set { spanDays = newValue }
    }

    static let inset: CGFloat = 22

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            Canvas { context, size in
                draw(in: &context, size: size, now: timeline.date)
            }
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, now: Date) {
        let left = Self.inset
        let right = size.width - Self.inset - 14
        let centerY = size.height * 0.62
        let amplitude = min(size.height * 0.30, 90)
        let start = now.addingTimeInterval(-spanDays * 86_400)
        let span = now.timeIntervalSince(start)

        func x(_ date: Date) -> CGFloat { left + (right - left) * CGFloat(date.timeIntervalSince(start) / span) }
        func y(_ offset: Double) -> CGFloat { centerY - CGFloat(offset) * amplitude }

        // The straight path: solid up to now, dashed ahead.
        var path = Path()
        path.move(to: CGPoint(x: 0, y: centerY))
        path.addLine(to: CGPoint(x: right, y: centerY))
        context.stroke(path, with: .color(Palette.lanternLine.opacity(0.85)), lineWidth: 1.25)
        var ahead = Path()
        ahead.move(to: CGPoint(x: right, y: centerY))
        ahead.addLine(to: CGPoint(x: size.width, y: centerY))
        context.stroke(ahead, with: .color(Palette.lanternLine.opacity(0.45)), style: StrokeStyle(lineWidth: 1.25, dash: [3, 4]))

        // The trail inside the window, carried in from before it and out to now.
        let detail = PathTrail.detail(forSpanDays: spanDays)
        let simplified = PathTrail.simplified(points, detail: detail, now: now)
        let before = simplified.last { $0.date <= start }?.offset ?? 0
        var visible = [PathTrail.Point(date: start, offset: before)]
        visible += simplified.filter { $0.date > start && $0.date <= now }
        visible.append(PathTrail.Point(date: now, offset: visible.last?.offset ?? 0))

        let screen = visible.map { CGPoint(x: x($0.date), y: y($0.offset)) }
        guard let first = screen.first, let last = screen.last else { return }

        // Smooth, never looping back: each step eases across with level tangents.
        var trail = Path()
        trail.move(to: CGPoint(x: 0, y: first.y))
        trail.addLine(to: first)
        for (a, b) in zip(screen, screen.dropFirst()) {
            let mid = (a.x + b.x) / 2
            trail.addCurve(to: b, control1: CGPoint(x: mid, y: a.y), control2: CGPoint(x: mid, y: b.y))
        }

        // Soft wash between the trail and the path, so drifting reads at a glance.
        var wash = trail
        wash.addLine(to: CGPoint(x: last.x, y: centerY))
        wash.addLine(to: CGPoint(x: 0, y: centerY))
        wash.closeSubpath()
        context.fill(wash, with: .color(Palette.glowEdge.opacity(0.14)))

        // The trail itself, with a faint glow beneath.
        var glow = context
        glow.addFilter(.blur(radius: 6))
        glow.stroke(trail, with: .color(Palette.glowMid.opacity(0.55)), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
        context.stroke(trail, with: .color(Palette.flame), style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))

        // Where you are now: a small flame of light.
        let radius: CGFloat = 26
        context.fill(
            Path(ellipseIn: CGRect(x: last.x - radius, y: last.y - radius, width: radius * 2, height: radius * 2)),
            with: .radialGradient(
                Gradient(colors: [Palette.flame.opacity(0.9), Palette.glowEdge.opacity(0)]),
                center: last, startRadius: 0, endRadius: radius
            )
        )
        context.fill(Path(ellipseIn: CGRect(x: last.x - 3.5, y: last.y - 3.5, width: 7, height: 7)), with: .color(Palette.flameCore))
    }
}

/// Quiet date labels under the card.
struct PathAxis: View, Animatable {
    var spanDays: Double

    var animatableData: Double {
        get { spanDays }
        set { spanDays = newValue }
    }

    var body: some View {
        GeometryReader { geo in
            let now = Date.now
            let start = now.addingTimeInterval(-spanDays * 86_400)
            let width = geo.size.width - 14
            ForEach(ticks(from: start, to: now), id: \.date) { tick in
                let fraction = tick.date.timeIntervalSince(start) / now.timeIntervalSince(start)
                Text(tick.label)
                    .font(Typeface.sans(11, .medium, relativeTo: .caption))
                    .foregroundStyle(Palette.muted)
                    .fixedSize()
                    .position(x: width * fraction, y: geo.size.height / 2)
            }
        }
        .accessibilityHidden(true)
    }

    private struct Tick { let date: Date; let label: String }

    private func ticks(from start: Date, to end: Date) -> [Tick] {
        let calendar = Calendar.current
        let component: Calendar.Component
        let step: Int
        let format: Date.FormatStyle
        switch PathTrail.detail(forSpanDays: spanDays) {
        case .moments:
            component = .day; step = 1; format = .dateTime.weekday(.narrow)
        case .days:
            component = .day; step = 7; format = .dateTime.day().month(.abbreviated)
        case .weeks:
            component = .month; step = spanDays > 200 ? 2 : 1; format = .dateTime.month(.abbreviated)
        }
        var ticks: [Tick] = []
        var date = calendar.dateInterval(of: component == .day ? .day : .month, for: start)?.end ?? start
        while date < end {
            // Label each day, week or month at its middle, so it sits under its own stretch.
            let mid = component == .day && step == 1 ? date.addingTimeInterval(43_200) : date
            if mid < end { ticks.append(Tick(date: mid, label: mid.formatted(format))) }
            guard let next = calendar.date(byAdding: component, value: step, to: date) else { break }
            date = next
        }
        return ticks
    }
}

#Preview {
    PathView()
        .modelContainer(for: [Deed.self, DayRecord.self], inMemory: true)
}
