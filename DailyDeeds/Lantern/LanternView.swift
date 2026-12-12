import SwiftUI

/// The fine-line brass lantern on its dark card. Opacities fade over about 1.5 seconds
/// when the light changes; the glow breathes and the flame flickers gently.
struct LanternView: View {
    let light: LanternLight
    /// Where the lantern hangs inside the card, as a fraction of the card's width.
    var anchorX: CGFloat = 0.5
    /// Shrinks the drawing inside a shorter card (Reflect uses about 0.55).
    var zoom: CGFloat = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let fade = Animation.timingCurve(0.22, 0.61, 0.36, 1, duration: 1.5)

    var body: some View {
        GeometryReader { geo in
            let box = ViewBox(size: geo.size, base: CGSize(width: 350, height: 360), anchorX: anchorX, zoom: zoom)
            TimelineView(.animation(paused: reduceMotion)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let breath = reduceMotion ? 0.5 : (1 - cos(t * 2 * .pi / 4.5)) / 2
                let breathScale = 1 + 0.06 * breath
                let breathOpacity = 0.88 + 0.12 * breath
                let flicker: (CGFloat, CGFloat) = reduceMotion ? (1, 1) : Self.flicker(at: t)

                ZStack {
                    Palette.wash.opacity(light.wash)

                    RadialGradient(
                        stops: [
                            .init(color: Palette.flame, location: 0),
                            .init(color: Palette.glowMid.opacity(0.75), location: 0.3),
                            .init(color: Palette.glowEdge.opacity(0.25), location: 0.65),
                            .init(color: Palette.glowEdge.opacity(0), location: 1),
                        ],
                        center: .center, startRadius: 0, endRadius: box.scale * 230
                    )
                    .frame(width: box.scale * 460, height: box.scale * 460)
                    .scaleEffect(breathScale)
                    .position(box.point(175, 150))
                    .opacity(light.glow * breathOpacity)

                    RadialGradient(
                        colors: [Color(hex: 0xFFF3D1), Palette.flame.opacity(0)],
                        center: .center, startRadius: 0, endRadius: box.scale * 70
                    )
                    .frame(width: box.scale * 140, height: box.scale * 140)
                    .scaleEffect(breathScale)
                    .position(box.point(175, 150))
                    .opacity(light.core * breathOpacity)

                    LanternOutline(box: box)
                        .stroke(Palette.lanternLine, style: StrokeStyle(lineWidth: 1.25, lineCap: .round, lineJoin: .round))
                        .opacity(light.line)

                    ZStack {
                        FlameShape(box: box, inner: false).fill(Palette.flame)
                        FlameShape(box: box, inner: true).fill(Palette.flameCore)
                    }
                    .scaleEffect(x: flicker.0, y: flicker.1, anchor: UnitPoint(
                        x: box.point(175, 157).x / max(geo.size.width, 1),
                        y: box.point(175, 157).y / max(geo.size.height, 1)
                    ))
                    .opacity(light.flame)
                }
            }
        }
        .animation(Self.fade, value: light)
        .accessibilityHidden(true)
    }

    /// A soft flicker: a 2.2s loop through four gentle squashes, smoothly interpolated.
    static func flicker(at t: TimeInterval) -> (CGFloat, CGFloat) {
        let keys: [(CGFloat, CGFloat)] = [(1, 1), (0.94, 1.05), (1.04, 0.97), (0.97, 1.03), (1, 1)]
        let phase = (t.truncatingRemainder(dividingBy: 2.2)) / 2.2 * 4
        let i = min(Int(phase), 3)
        let f = CGFloat(phase - Double(i))
        let e = f * f * (3 - 2 * f)
        let a = keys[i], b = keys[i + 1]
        return (a.0 + (b.0 - a.0) * e, a.1 + (b.1 - a.1) * e)
    }
}

/// Maps the design's 350×360 drawing into the view, filling it like SVG "slice".
struct ViewBox {
    let size: CGSize
    let base: CGSize
    var anchorX: CGFloat = 0.5
    var zoom: CGFloat = 1

    var scale: CGFloat { max(size.width / base.width, size.height / base.height) * zoom }

    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let offsetX = size.width * anchorX - base.width / 2 * scale
        let offsetY = (size.height - base.height * scale) / 2
        return CGPoint(x: offsetX + x * scale, y: offsetY + y * scale)
    }

    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        let origin = point(x, y)
        return CGRect(x: origin.x, y: origin.y, width: w * scale, height: h * scale)
    }
}

struct LanternOutline: Shape {
    let box: ViewBox

    func path(in rect: CGRect) -> Path {
        let p = box.point
        var path = Path()
        // Chain and ring
        path.move(to: p(175, 0)); path.addLine(to: p(175, 54))
        path.addEllipse(in: box.rect(170, 54, 10, 10))
        // Handle
        path.move(to: p(159, 84)); path.addQuadCurve(to: p(191, 84), control: p(175, 62))
        // Cap
        path.addRoundedRect(in: box.rect(154, 84, 42, 6), cornerSize: CGSize(width: box.scale, height: box.scale))
        // Body
        path.move(to: p(156, 90))
        for point in [p(194, 90), p(206, 148), p(194, 206), p(156, 206), p(144, 148)] { path.addLine(to: point) }
        path.closeSubpath()
        // Ribs and waist
        path.move(to: p(165, 90)); path.addLine(to: p(165, 206))
        path.move(to: p(185, 90)); path.addLine(to: p(185, 206))
        path.move(to: p(144, 148)); path.addLine(to: p(206, 148))
        // Upper and lower chevrons
        path.move(to: p(156, 90)); path.addLine(to: p(175, 119)); path.addLine(to: p(194, 90))
        path.move(to: p(156, 206)); path.addLine(to: p(175, 177)); path.addLine(to: p(194, 206))
        // Base and finial
        path.addRoundedRect(in: box.rect(152, 206, 46, 6), cornerSize: CGSize(width: box.scale, height: box.scale))
        path.move(to: p(175, 212)); path.addLine(to: p(175, 224))
        path.addEllipse(in: box.rect(172.5, 224.5, 5, 5))
        return path
    }
}

struct FlameShape: Shape {
    let box: ViewBox
    let inner: Bool

    func path(in rect: CGRect) -> Path {
        let p = box.point
        var path = Path()
        if inner {
            path.move(to: p(175, 142))
            path.addCurve(to: p(179, 152), control1: p(177, 146), control2: p(179, 148))
            path.addArc(center: p(175, 152), radius: 4 * box.scale, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            path.addCurve(to: p(175, 142), control1: p(171, 148), control2: p(173, 146))
        } else {
            path.move(to: p(175, 132))
            path.addCurve(to: p(183, 151), control1: p(179, 140), control2: p(183, 144))
            path.addArc(center: p(175, 151), radius: 8 * box.scale, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            path.addCurve(to: p(175, 132), control1: p(167, 144), control2: p(171, 140))
        }
        path.closeSubpath()
        return path
    }
}

/// The small lantern used for each day in This week (drawn in a 40×64 box).
struct MiniLantern: View {
    let light: LanternLight

    var body: some View {
        Canvas { context, size in
            let s = min(size.width / 40, size.height / 64)
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }

            context.fill(
                Path(ellipseIn: CGRect(x: 0, y: 10 * s, width: 40 * s, height: 40 * s)),
                with: .color(Palette.glowMid.opacity(light.miniGlow))
            )

            var outline = Path()
            outline.move(to: p(20, 2)); outline.addLine(to: p(20, 10))
            outline.move(to: p(14, 16)); outline.addQuadCurve(to: p(26, 16), control: p(20, 9))
            outline.move(to: p(13, 17))
            for point in [p(27, 17), p(31, 32), p(27, 46), p(13, 46), p(9, 32)] { outline.addLine(to: point) }
            outline.closeSubpath()
            outline.move(to: p(20, 46)); outline.addLine(to: p(20, 52))
            context.stroke(outline, with: .color(Palette.lanternLine), style: StrokeStyle(lineWidth: 1.1, lineJoin: .round))

            var flame = Path()
            flame.move(to: p(20, 26))
            flame.addCurve(to: p(23, 34), control1: p(22, 30), control2: p(23, 32))
            flame.addArc(center: p(20, 34), radius: 3 * s, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            flame.addCurve(to: p(20, 26), control1: p(17, 32), control2: p(18, 30))
            flame.closeSubpath()
            context.fill(flame, with: .color(Palette.flame.opacity(light.miniFlame)))
        }
        .frame(width: 40, height: 64)
        .accessibilityHidden(true)
    }
}

#Preview {
    LanternView(light: LanternLight(goodCount: 7, possible: 11, unforgiven: 0))
        .frame(height: 360)
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding()
}
