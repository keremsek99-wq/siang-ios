import SwiftUI
import SiangKit

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    var done: () -> Void
    @State private var step = 0

    private let bubbles: [(String, String)] = [("สวัสดี!", "sà-wàt-dii"), ("ครับ / ค่ะ", "khráp / khâ"), ("ไปกัน!", "bpai gan · " + tr("let's go"))]
    private let titles = [tr("Why Thai?"), tr("You speak as"), tr("Daily goal")]

    var body: some View {
        FitScroll {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if step > 0 {
                    RoundIconButton(systemName: "chevron.left", tint: Palette.ink, label: "Back") {
                        withAnimation { step -= 1 }
                    }
                }
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule().fill(i <= step ? Palette.indigo : Palette.creamLine).frame(height: 10)
                    }
                }
            }
            .frame(height: 40)

            ZStack(alignment: .topTrailing) {
                ZStack {
                    Circle().fill(Palette.saffronTint).frame(width: 172, height: 172)
                    Gecko().frame(width: 150, height: 150).offset(y: 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 24)
                VStack(alignment: .leading, spacing: 0) {
                    Text(bubbles[step].0).font(Face.thai(24))
                    Text(bubbles[step].1).font(Face.ui(13)).foregroundStyle(Palette.muted)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .slab(radius: 20)
                .padding(.top, 14)
            }
            .frame(height: 196)

            Text(titles[step]).font(Face.display(32)).foregroundStyle(Palette.ink).padding(.vertical, 2)

            Group {
                switch step {
                case 0: reasons
                case 1: voices
                default: goals
                }
            }
            .transition(.opacity)

            Spacer()

            if step == 2 {
                Button(tr("Hear the 5 tones")) {
                    done()
                }
                .buttonStyle(ChunkyStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 20)
        }
        .background(Palette.cream.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.2), value: step)
    }

    private var reasons: some View {
        VStack(spacing: 12) {
            ForEach(Reason.allCases, id: \.self) { r in
                choice(selected: model.progress.reason == r) {
                    model.progress.reason = r
                    step = 1
                } content: {
                    HStack(spacing: 14) {
                        Image(systemName: r == .live ? "house.fill" : r == .partner ? "heart.fill" : "suitcase.rolling.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(r == .live ? Palette.saffronShadow : r == .partner ? Palette.coral : Palette.indigo)
                            .frame(width: 50, height: 50)
                            .background(RoundedRectangle(cornerRadius: 15).fill(r == .live ? Palette.saffronTint : r == .partner ? Color(hex: 0xFFE6DC) : Palette.indigoTint))
                        Text(tr(r.title)).font(Face.ui(17, heavy: true)).foregroundStyle(Palette.ink)
                        Spacer()
                    }
                    .padding(12)
                }
            }
        }
    }

    private var voices: some View {
        HStack(spacing: 12) {
            ForEach(Voice.allCases, id: \.self) { v in
                choice(selected: model.progress.voice == v) {
                    model.progress.voice = v
                    step = 2
                } content: {
                    VStack(spacing: 10) {
                        Text(v.particle.thai)
                            .font(Face.thai(30))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18).padding(.vertical, 6)
                            .background(UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 6, bottomTrailingRadius: 18, topTrailingRadius: 18)
                                .fill(v == .male ? Palette.indigo : Palette.coral))
                        Text(tr(v == .male ? "Male" : "Female")).font(Face.ui(17, heavy: true)).foregroundStyle(Palette.ink)
                        Text(tr("ends with %@", v.particle.rom)).font(Face.ui(13)).foregroundStyle(Palette.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                }
            }
        }
    }

    private var goals: some View {
        HStack(alignment: .bottom, spacing: 12) {
            ForEach([5, 10, 15], id: \.self) { m in
                choice(selected: model.progress.dailyMinutes == m) {
                    model.progress.dailyMinutes = m
                } content: {
                    VStack(spacing: 10) {
                        Spacer(minLength: 0)
                        TeaGlass().frame(height: CGFloat(40 + m * 4))
                        Text(tr("%ld min", m)).font(Face.ui(16, heavy: true)).foregroundStyle(Palette.ink)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
                    .padding(.bottom, 14)
                }
            }
        }
    }

    private func choice<C: View>(selected: Bool, action: @escaping () -> Void, @ViewBuilder content: () -> C) -> some View {
        Button(action: action) {
            content()
                .slab(selected ? Palette.indigoTint : Palette.card,
                      shadow: selected ? Palette.indigo : Palette.creamShadow,
                      radius: 20,
                      border: selected ? Palette.indigo : nil)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A glass of Thai iced tea; its size stands for the daily goal.
struct TeaGlass: View {
    var body: some View {
        Canvas { ctx, size in
            let sx = size.width / 40, sy = size.height / 60
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }
            var straw = Path(); straw.move(to: p(27, 2)); straw.addLine(to: p(23, 40))
            ctx.stroke(straw, with: .color(Palette.indigo), style: StrokeStyle(lineWidth: 3 * sx, lineCap: .round))
            var glass = Path()
            glass.move(to: p(6, 10)); glass.addLine(to: p(34, 10)); glass.addLine(to: p(31, 54))
            glass.addQuadCurve(to: p(27, 57), control: p(30.6, 57)); glass.addLine(to: p(13, 57))
            glass.addQuadCurve(to: p(9, 54), control: p(9.4, 57)); glass.closeSubpath()
            ctx.fill(glass, with: .color(.white))
            ctx.stroke(glass, with: .color(Palette.creamShadow), lineWidth: 2 * sx)
            var tea = Path()
            tea.move(to: p(8.3, 22)); tea.addLine(to: p(31.7, 22)); tea.addLine(to: p(30, 53.5))
            tea.addLine(to: p(10, 53.5)); tea.closeSubpath()
            ctx.fill(tea, with: .color(Color(hex: 0xF2913D)))
            ctx.fill(Path(CGRect(x: 8.5 * sx, y: 22 * sy, width: 23 * sx, height: 6 * sy)), with: .color(Color(hex: 0xFFF1DD)))
            ctx.fill(Path(roundedRect: CGRect(x: 12 * sx, y: 33 * sy, width: 7 * sx, height: 7 * sy), cornerRadius: 2 * sx), with: .color(.white.opacity(0.55)))
        }
        .aspectRatio(40 / 60, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
