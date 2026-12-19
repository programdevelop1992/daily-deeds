import Foundation

/// Works out how far the person's trail sits from the straight path over time.
///
/// A slip moves the trail off the path. A good deed pulls it most of the way back, and
/// seeking forgiveness brings it nearly home. Nothing here is ever shown as a number:
/// it only decides where the line is drawn.
enum PathTrail {
    struct Point: Equatable {
        let date: Date
        /// -1...1. Zero is on the straight path; the sign is just which side it drifts to.
        let offset: Double
    }

    enum Detail {
        /// Every good deed, slip and forgiveness (a week or so).
        case moments
        /// Grouped by day (about a month).
        case days
        /// Grouped by week (up to a year).
        case weeks
    }

    static let slipStep = 0.38
    static let goodPull = 0.45
    static let forgivenessPull = 0.25

    static func detail(forSpanDays span: Double) -> Detail {
        switch span {
        case ..<12: .moments
        case ..<75: .days
        default: .weeks
        }
    }

    /// Walks every moment in order and returns the trail, plus where it stands at the end.
    static func trail(records: [DayRecord], calendar: Calendar = .current) -> [Point] {
        var offset = 0.0
        var points: [Point] = []
        for record in records.sorted(by: { $0.day < $1.day }) {
            points.append(Point(date: record.day, offset: offset))
            for (index, moment) in moments(of: record, calendar: calendar).enumerated() {
                switch moment.kind {
                case .slip:
                    let side: Double
                    if offset != 0 {
                        side = offset > 0 ? 1 : -1
                    } else {
                        // Alternate sides so the trail weaves rather than always leaning one way.
                        let dayNumber = calendar.ordinality(of: .day, in: .era, for: record.day) ?? 0
                        side = (dayNumber + index) % 2 == 0 ? 1 : -1
                    }
                    offset = side * min(abs(offset) + slipStep, 1)
                case .good:
                    offset *= goodPull
                case .forgiveness:
                    offset *= forgivenessPull
                }
                if abs(offset) < 0.01 { offset = 0 }
                points.append(Point(date: moment.at, offset: offset))
            }
        }
        return points
    }

    /// Reduces the trail for wider views. Each bucket keeps its furthest drift and where it
    /// ended, so a slip that was put right the same day still shows as a small wobble.
    static func simplified(_ points: [Point], detail: Detail, now: Date = Date(), calendar: Calendar = .current) -> [Point] {
        let component: Calendar.Component
        switch detail {
        case .moments: return points
        case .days: component = .day
        case .weeks: component = .weekOfYear
        }
        var result: [Point] = []
        var bucketStart: Date?
        var bucket: [Point] = []

        func flush() {
            guard let start = bucketStart, let last = bucket.last,
                  let interval = calendar.dateInterval(of: component, for: start) else { return }
            let peak = bucket.max { abs($0.offset) < abs($1.offset) } ?? last
            // The current day or week isn't over yet: keep its points at or before now, or the
            // view drops them and shows a stale end (today's wobble missing, or still drifting
            // after forgiveness). Past buckets keep their usual 40% / 85% spots.
            let endDate = min(interval.start.addingTimeInterval(interval.duration * 0.85), now)
            let peakDate = min(interval.start.addingTimeInterval(interval.duration * 0.4),
                               interval.start.addingTimeInterval(endDate.timeIntervalSince(interval.start) * 0.5))
            if abs(peak.offset) > abs(last.offset) + 0.05 {
                result.append(Point(date: peakDate, offset: peak.offset))
            }
            result.append(Point(date: endDate, offset: last.offset))
        }

        for point in points {
            let start = calendar.dateInterval(of: component, for: point.date)?.start ?? point.date
            if start != bucketStart {
                flush()
                bucketStart = start
                bucket = []
            }
            bucket.append(point)
        }
        flush()
        return result
    }

    /// The moments of a day. Days saved before moments were recorded get a gentle stand-in.
    static func moments(of record: DayRecord, calendar: Calendar = .current) -> [PathMoment] {
        if !record.moments.isEmpty {
            return record.moments.sorted { $0.at < $1.at }
        }
        var made: [PathMoment] = []
        let noon = calendar.date(byAdding: .hour, value: 12, to: record.day) ?? record.day
        for (i, slip) in record.notedSlips.enumerated() {
            made.append(PathMoment(at: noon.addingTimeInterval(Double(i) * 60), kind: .slip, key: slip))
        }
        for (i, key) in record.completedKeys.enumerated() {
            made.append(PathMoment(at: noon.addingTimeInterval(Double(made.count + i) * 60), kind: .good, key: key))
        }
        if !record.notedSlips.isEmpty, record.unforgivenSlips.isEmpty {
            made.append(PathMoment(at: noon.addingTimeInterval(3600), kind: .forgiveness, key: ""))
        }
        return made
    }

    static func status(for offset: Double) -> (title: String, note: String) {
        switch abs(offset) {
        case ..<0.1:
            return ("On the straight path", "Keep going, one good deed at a time.")
        case ..<0.5:
            return ("Drifting a little", "A good deed or a moment of istighfar brings you back.")
        default:
            return ("Off the path for now", "Allah’s mercy is wider than any slip. Turn back gently.")
        }
    }
}
