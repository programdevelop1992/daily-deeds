import Foundation
import SwiftData

enum DeedKind: String, CaseIterable, Codable, Identifiable {
    case prayer = "Prayer"
    case worship = "Worship"
    case family = "Family"
    case charity = "Charity"
    case kindness = "Kindness"
    case knowledge = "Knowledge"

    var id: String { rawValue }

    /// Kinds a person can pick when adding their own deed.
    static var userChoices: [DeedKind] { [.worship, .family, .charity, .kindness, .knowledge] }
}

enum DeedFrequency: String, CaseIterable, Codable, Identifiable {
    case everyDay = "Every day"
    case someDays = "Some days"
    case justOnce = "Just once"

    var id: String { rawValue }
}

enum Season: String, Codable {
    case ramadan
    case dhulHijjah
}

/// A deed the person can tick off: a prayer, a built-in good deed, or one of their own.
@Model
final class Deed {
    @Attribute(.unique) var key: String
    var name: String
    var kindRaw: String
    var frequencyRaw: String
    var sortOrder: Int
    var isHidden: Bool
    var isBuiltIn: Bool
    var seasonRaw: String?
    var remindAfterAsr: Bool
    /// For "Just once" deeds: the day it was added, so it only shows that day.
    var onceDay: Date?
    var createdAt: Date

    init(
        key: String = UUID().uuidString,
        name: String,
        kind: DeedKind,
        frequency: DeedFrequency = .everyDay,
        sortOrder: Int,
        isBuiltIn: Bool = false,
        season: Season? = nil,
        remindAfterAsr: Bool = false,
        onceDay: Date? = nil
    ) {
        self.key = key
        self.name = name
        self.kindRaw = kind.rawValue
        self.frequencyRaw = frequency.rawValue
        self.sortOrder = sortOrder
        self.isHidden = false
        self.isBuiltIn = isBuiltIn
        self.seasonRaw = season?.rawValue
        self.remindAfterAsr = remindAfterAsr
        self.onceDay = onceDay
        self.createdAt = .now
    }

    var kind: DeedKind { DeedKind(rawValue: kindRaw) ?? .worship }
    var frequency: DeedFrequency { DeedFrequency(rawValue: frequencyRaw) ?? .everyDay }
    var season: Season? { seasonRaw.flatMap(Season.init(rawValue:)) }
    var isPrayer: Bool { kind == .prayer }
}

/// One calendar day. Slips are stored only as which quick options were tapped and
/// which are still waiting for forgiveness. They are never counted or totalled.
@Model
final class DayRecord {
    @Attribute(.unique) var day: Date
    var completedKeys: [String]
    /// Slip options the person tapped today (so the chips show as pressed).
    var notedSlips: [String]
    /// Slips still dimming the lantern. Cleared by "I sought forgiveness".
    var unforgivenSlips: [String]
    /// Private notes from "A quiet moment", kept only when the person turns off "Erase".
    var privateNotes: [String]
    var win: String
    var improve: String
    var closedAt: Date?
    /// When each good deed, slip and act of forgiveness happened, so the Path tab can show
    /// drifting and returning through the day. Stays on the device like everything else.
    var moments: [PathMoment] = []

    init(day: Date) {
        self.day = day
        self.completedKeys = []
        self.notedSlips = []
        self.unforgivenSlips = []
        self.privateNotes = []
        self.win = ""
        self.improve = ""
        self.closedAt = nil
    }

    func isDone(_ key: String) -> Bool { completedKeys.contains(key) }

    func toggle(_ key: String) {
        if let index = completedKeys.firstIndex(of: key) {
            completedKeys.remove(at: index)
            removeLastMoment(.good, key: key)
        } else {
            completedKeys.append(key)
            moments.append(PathMoment(kind: .good, key: key))
        }
    }

    private func removeLastMoment(_ kind: PathMoment.Kind, key: String) {
        if let index = moments.lastIndex(where: { $0.kind == kind && $0.key == key }) {
            moments.remove(at: index)
        }
    }

    func toggleSlip(_ slip: SlipOption) {
        let id = slip.rawValue
        if let index = notedSlips.firstIndex(of: id) {
            notedSlips.remove(at: index)
            unforgivenSlips.removeAll { $0 == id }
            removeLastMoment(.slip, key: id)
        } else {
            notedSlips.append(id)
            if !unforgivenSlips.contains(id) { unforgivenSlips.append(id) }
            moments.append(PathMoment(kind: .slip, key: id))
        }
    }

    func noteSlip(_ slip: SlipOption) {
        let id = slip.rawValue
        if !notedSlips.contains(id) { notedSlips.append(id) }
        if !unforgivenSlips.contains(id) { unforgivenSlips.append(id) }
        moments.append(PathMoment(kind: .slip, key: id))
    }

    func seekForgiveness() {
        guard !unforgivenSlips.isEmpty else { return }
        unforgivenSlips.removeAll()
        moments.append(PathMoment(kind: .forgiveness, key: ""))
    }

    var hasUnforgivenSlips: Bool { !unforgivenSlips.isEmpty }
}

enum SlipOption: String, CaseIterable, Identifiable {
    case missedPrayer
    case lostTemper
    case backbiting
    case lie
    case gaze
    case wastedTime
    case somethingElse

    var id: String { rawValue }

    var label: String {
        switch self {
        case .missedPrayer: "Missed a prayer"
        case .lostTemper: "Lost my temper"
        case .backbiting: "Backbiting"
        case .lie: "Told a lie"
        case .gaze: "Didn’t lower my gaze"
        case .wastedTime: "Wasted time"
        case .somethingElse: "Something else"
        }
    }

    /// The quick chips on Today. "Something else" opens A quiet moment instead.
    static var quickChips: [SlipOption] { allCases.filter { $0 != .somethingElse } }
}

/// One moment on the path. Never shown as a count; only used to draw the trail.
struct PathMoment: Codable, Hashable {
    enum Kind: String, Codable {
        case good
        case slip
        case forgiveness
    }

    var at: Date
    var kind: Kind
    var key: String

    init(at: Date = .now, kind: Kind, key: String) {
        self.at = at
        self.kind = kind
        self.key = key
    }
}
