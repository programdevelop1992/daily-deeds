import Foundation

/// How brightly the lantern burns. Good deeds and prayers raise it; each unforgiven slip
/// dims it a step (never fully dark) until the person seeks forgiveness.
/// Slips change the light only; they never become a number shown to the person.
struct LanternLight: Equatable {
    /// Number of prayers and good deeds done today.
    let goodCount: Int
    /// How many items were on today's list, used to scale the glow.
    let possible: Int
    /// Unforgiven slips. Only used to dim; never displayed.
    let unforgiven: Int

    static let dimStep = 0.25
    static let dimFloor = 0.30

    var dimFactor: Double {
        max(Self.dimFloor, 1 - Self.dimStep * Double(unforgiven))
    }

    /// Overall brightness from 0 to 1.
    var level: Double {
        guard possible > 0 else { return 0 }
        return min(Double(goodCount) / Double(possible), 1) * dimFactor
    }

    var isLit: Bool { goodCount > 0 }

    // Layer opacities, matching the Lantern design.
    var glow: Double { isLit ? 0.15 + 0.85 * level : 0 }
    var core: Double { isLit ? 0.20 + 0.80 * level : 0 }
    var wash: Double { 0.35 * level }
    var line: Double { 0.50 + 0.50 * level }
    var flame: Double { isLit ? 0.55 + 0.45 * level : 0.15 }

    // Small lanterns in This week.
    var miniGlow: Double { isLit ? 0.15 + 0.40 * level : 0.06 }
    var miniFlame: Double { isLit ? 0.55 + 0.45 * level : 0.15 }

    var mood: String {
        if unforgiven > 0 { return "Dimmed for now" }
        let share = possible > 0 ? Double(goodCount) / Double(possible) : 0
        switch share {
        case 0.8...: return "Shining brightly"
        case 0.35...: return "A steady glow"
        case let s where s > 0: return "The lamp is lit"
        default: return "Waiting to be lit"
        }
    }
}
