import SwiftUI
import SiangKit

/// Tukkae, the tokay gecko mascot, drawn in a 120 x 120 box.
struct Gecko: View {
    var headphones = false

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height) / 120
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: (cx - rx) * s, y: (cy - ry) * s, width: rx * 2 * s, height: ry * 2 * s))
            }
            func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ellipse(cx, cy, r, r) }
            let body = Color(hex: 0x8A97F0), limb = Color(hex: 0x7683E0), belly = Color(hex: 0xC3CBFA)
            let ink = Palette.night, spot = Palette.coral

            var tail = Path()
            tail.move(to: p(82, 96))
            tail.addCurve(to: p(101, 71), control1: p(106, 102), control2: p(114, 80))
            tail.addCurve(to: p(92, 79), control1: p(94, 66), control2: p(85, 73))
            ctx.stroke(tail, with: .color(body), style: StrokeStyle(lineWidth: 10 * s, lineCap: .round))

            ctx.fill(ellipse(38, 100, 12, 7), with: .color(limb))
            ctx.fill(ellipse(82, 100, 12, 7), with: .color(limb))
            ctx.fill(ellipse(60, 81, 25, 22), with: .color(body))
            ctx.fill(ellipse(60, 87, 14, 12), with: .color(belly))
            for (cx, angle) in [(33.0, -25.0), (87.0, 25.0)] {
                var c = ctx
                c.translateBy(x: cx * s, y: 73 * s)
                c.rotate(by: .degrees(angle))
                c.fill(Path(ellipseIn: CGRect(x: -9 * s, y: -6.5 * s, width: 18 * s, height: 13 * s)), with: .color(limb))
            }
            ctx.fill(ellipse(60, 47, 32, 25), with: .color(body))
            ctx.fill(circle(45, 41, 11), with: .color(Color(hex: 0xFFD86B)))
            ctx.fill(circle(75, 41, 11), with: .color(Color(hex: 0xFFD86B)))
            ctx.fill(Path(roundedRect: CGRect(x: 42.75 * s, y: 34 * s, width: 4.5 * s, height: 14 * s), cornerRadius: 2.25 * s), with: .color(ink))
            ctx.fill(Path(roundedRect: CGRect(x: 72.75 * s, y: 34 * s, width: 4.5 * s, height: 14 * s), cornerRadius: 2.25 * s), with: .color(ink))
            ctx.fill(circle(48.5, 37, 2), with: .color(.white))
            ctx.fill(circle(78.5, 37, 2), with: .color(.white))
            var smile = Path()
            smile.move(to: p(50, 58))
            smile.addQuadCurve(to: p(70, 58), control: p(60, 64))
            ctx.stroke(smile, with: .color(ink), style: StrokeStyle(lineWidth: 2.6 * s, lineCap: .round))
            ctx.fill(circle(35, 55, 4), with: .color(spot.opacity(0.5)))
            ctx.fill(circle(85, 55, 4), with: .color(spot.opacity(0.5)))
            ctx.fill(circle(60, 26, 3.2), with: .color(spot))
            ctx.fill(circle(49, 74, 3.4), with: .color(spot))
            ctx.fill(circle(71, 79, 3), with: .color(spot))

            if headphones {
                var band = Path()
                band.move(to: p(26, 44))
                band.addQuadCurve(to: p(60, 10), control: p(26, 10))
                band.addQuadCurve(to: p(94, 44), control: p(94, 10))
                ctx.stroke(band, with: .color(Palette.indigo), style: StrokeStyle(lineWidth: 6 * s, lineCap: .round))
                ctx.fill(Path(roundedRect: CGRect(x: 17 * s, y: 36 * s, width: 14 * s, height: 22 * s), cornerRadius: 7 * s), with: .color(Palette.indigo))
                ctx.fill(Path(roundedRect: CGRect(x: 89 * s, y: 36 * s, width: 14 * s, height: 22 * s), cornerRadius: 7 * s), with: .color(Palette.indigo))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// The pitch shape of a tone on a three-line staff.
struct ToneGlyph: View {
    var tone: Tone
    var color: Color = Palette.ink
    var guide: Color = Palette.creamLine
    var lineWidth: CGFloat = 2.6

    static func path(_ tone: Tone, in r: CGRect) -> Path {
        let sx = r.width / 28, sy = r.height / 20
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var path = Path()
        switch tone {
        case .mid:
            path.move(to: p(2, 10)); path.addLine(to: p(26, 10))
        case .low:
            path.move(to: p(2, 14)); path.addQuadCurve(to: p(26, 17), control: p(14, 15))
        case .falling:
            path.move(to: p(2, 6)); path.addQuadCurve(to: p(26, 16), control: p(14, 4))
        case .high:
            path.move(to: p(2, 8)); path.addQuadCurve(to: p(26, 3), control: p(14, 8))
        case .rising:
            path.move(to: p(2, 13)); path.addQuadCurve(to: p(26, 4), control: p(12, 17))
        }
        return path
    }

    var body: some View {
        Canvas { ctx, size in
            let r = CGRect(origin: .zero, size: size)
            var g = Path()
            for y in [3.0, 10.0, 17.0] {
                g.move(to: CGPoint(x: size.width / 28, y: y * size.height / 20))
                g.addLine(to: CGPoint(x: size.width * 27 / 28, y: y * size.height / 20))
            }
            ctx.stroke(g, with: .color(guide), lineWidth: 1)
            ctx.stroke(Self.path(tone, in: r), with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
        .aspectRatio(28 / 20, contentMode: .fit)
        .accessibilityLabel(tr("%@ tone", tone.title))
    }
}

/// Faint concentric rings, the "sound" motif behind hero areas.
struct SoundRings: View {
    var color: Color = Palette.indigoLight
    var center: UnitPoint = .bottomTrailing
    var count = 7
    var step: CGFloat = 34
    var opacity: Double = 0.16

    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width * center.x, y: size.height * center.y)
            for i in 0..<count {
                let r = 40 + CGFloat(i) * step
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                           with: .color(color.opacity(opacity)), lineWidth: 1.5)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Rings that pulse out from a round button.
struct PulseRings: View {
    var color: Color = Palette.indigoLight
    @State private var go = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(color, lineWidth: 2)
                    .scaleEffect(go ? 1.75 : 1)
                    .opacity(go ? 0 : 0.55)
                    .animation(reduceMotion ? nil : .easeOut(duration: 2.4).repeatForever(autoreverses: false).delay(Double(i) * 0.8), value: go)
            }
        }
        .onAppear { go = true }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A Thai letter tile coloured by consonant class.
struct LetterTile: View {
    enum Status { case done, current, locked }
    var letter: String
    var cls: ConsonantClass
    var state: Status
    var size: CGFloat = 40
    @AppStorage("loopedFont") private var looped = true

    var body: some View {
        Text(letter)
            .font(Face.thai(size * 0.5, looped: looped))
            .foregroundStyle(state == .done ? .white : state == .current ? Palette.text(cls) : Color(hex: 0xC9BFAE))
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(state == .done ? Palette.fill(cls) : state == .current ? .white : Color(hex: 0xF3ECE1)))
            .overlay {
                if state == .current {
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).strokeBorder(Palette.fill(cls), lineWidth: 3)
                }
            }
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(state == .locked ? .clear : Palette.shadow(cls)).offset(y: 3))
            .accessibilityLabel("\(letter), \(cls.title), \(tr(state == .done ? "learned" : state == .current ? "in progress" : "locked"))")
    }
}
