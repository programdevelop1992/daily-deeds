import SwiftUI
import CoreText

/// The Lantern look: ivory page, ink text, one brass accent, a dark card for the lantern.
enum Palette {
    static let ivory = Color(hex: 0xF7F3EC)
    static let ink = Color(hex: 0x1F1B16)
    static let muted = Color(hex: 0x6B6157)
    static let hairline = Color(hex: 0xE4DDD1)
    static let chipBorder = Color(hex: 0xCFC5B5)
    static let ring = Color(hex: 0xA39888)
    static let track = Color(hex: 0xD6CDBF)
    static let field = Color(hex: 0xFFFDF8)
    static let fieldBorder = Color(hex: 0xDDD4C6)
    static let brass = Color(hex: 0x85622A)

    // On the dark lantern card
    static let card = Color(hex: 0x1C1915)
    static let cardText = Color(hex: 0xF3E6CC)
    static let cardMuted = Color(hex: 0xB5A68C)
    static let cardSoft = Color(hex: 0xD9C9A8)
    static let lanternLine = Color(hex: 0xD9B878)
    static let flame = Color(hex: 0xFFD98F)
    static let flameCore = Color(hex: 0xFFF6DC)
    static let glowMid = Color(hex: 0xF0B860)
    static let glowEdge = Color(hex: 0xC98A3A)
    static let wash = Color(hex: 0x5A3A1A)

    // Slip chips
    static let slipOn = Color(hex: 0xECE6DC)
    static let slipBorderOn = Color(hex: 0x8C8174)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Typeface {
    /// Fraunces for headings and the large numbers.
    static func serif(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("Fraunces-Regular", size: size, relativeTo: style)
    }

    static func serifItalic(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Fraunces-Italic", size: size, relativeTo: style)
    }

    /// Inter for everything else.
    static func sans(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Inter", size: size, relativeTo: style).weight(weight)
    }

    /// Registers the bundled fonts once at launch.
    static func registerBundledFonts() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

/// The small uppercase label used above every section ("PRAYERS", "GOOD DEEDS").
struct SectionLabel: View {
    let text: String
    var color: Color = Palette.muted

    init(_ text: String, color: Color = Palette.muted) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(Typeface.sans(12, .medium, relativeTo: .caption))
            .tracking(1.6)
            .foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Header block used at the top of each screen: small label over a serif title.
struct ScreenHeader: View {
    let eyebrow: String
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionLabel(eyebrow)
            Text(title)
                .font(Typeface.serif(34, relativeTo: .largeTitle))
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Hairline: View {
    var body: some View {
        Rectangle().fill(Palette.hairline).frame(height: 1)
    }
}

/// A full-width dark pill button ("Save deed", "Close the day", "Done").
struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.sans(15, .semibold))
                .foregroundStyle(Palette.ivory)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Palette.ink, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// The Lantern-styled toggle: ink track when on, sand when off.
struct LanternToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { configuration.isOn.toggle() }
        } label: {
            HStack(spacing: 12) {
                configuration.label
                    .frame(maxWidth: .infinity, alignment: .leading)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(configuration.isOn ? Palette.ink : Palette.track)
                        .frame(width: 46, height: 26)
                    Circle()
                        .fill(Palette.ivory)
                        .frame(width: 22, height: 22)
                        .padding(2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

/// Two-line row label used in Settings and toggles.
struct RowLabel: View {
    let title: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(Typeface.sans(15, .medium))
                .foregroundStyle(Palette.ink)
            if let detail {
                Text(detail)
                    .font(Typeface.sans(13))
                    .foregroundStyle(Palette.muted)
            }
        }
    }
}

/// Selectable chip used in Add a deed.
struct ChoiceChip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.sans(14, .medium))
                .foregroundStyle(isOn ? Palette.ivory : Palette.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(isOn ? Palette.ink : Color.clear, in: Capsule())
                .overlay(Capsule().stroke(isOn ? Palette.ink : Palette.chipBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(maxX, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
