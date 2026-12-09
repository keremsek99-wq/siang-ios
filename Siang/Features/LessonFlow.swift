import SwiftUI
import SiangKit

/// One lesson: each letter with its picture word and example words, then a short check, then done.
struct LessonFlow: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    let lesson: Lesson
    var close: () -> Void

    @State private var index = 0
    @State private var finished = false

    private var looped: Bool { model.progress.loopedFont }

    var body: some View {
        Group {
            if finished {
                LessonCompleteView(lesson: lesson, close: close)
            } else if lesson.kind == .concept {
                concept
            } else if let c = ThaiScript.consonant(lesson.letters[index]) {
                letterPage(c)
            }
        }
        .background(Palette.cream.ignoresSafeArea())
    }

    private func advance() {
        if index + 1 < lesson.letters.count {
            withAnimation { index += 1 }
        } else {
            model.progress.complete(lesson, now: Date())
            withAnimation { finished = true }
        }
    }

    private func topBar(_ value: Double) -> some View {
        HStack(spacing: 14) {
            RoundIconButton(systemName: "xmark", label: "Close lesson") { close() }
            ChunkyBar(value: value)
        }
    }

    private func letterPage(_ c: Consonant) -> some View {
        let words = Lexicon.examples(for: c.letter).prefix(3)
        return VStack(spacing: 18) {
            topBar(Double(index + 1) / Double(lesson.letters.count + 1))
            VStack(spacing: 10) {
                Text(c.letter)
                    .font(Face.thai(150, looped: looped))
                    .foregroundStyle(Palette.text(c.cls))
                    .accessibilityLabel("Letter \(c.letter)")
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(c.letter) \(c.keyWord)").font(Face.thai(22, looped: looped)).foregroundStyle(Palette.ink)
                        Text("\(model.progress.showRomanization ? c.name + " · " : "")\(c.meaning)").font(Face.ui(15, heavy: true)).foregroundStyle(Palette.muted)
                    }
                    Button { speech.speak("\(c.letter) \(c.keyWord)") } label: {
                        Image(systemName: "play.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(Palette.ink)
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(Palette.fill(c.cls)))
                            .background(Circle().fill(Palette.shadow(c.cls)).offset(y: 4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play letter name")
                }
                Text("\(c.cls.title) · \(c.initial)")
                    .font(Face.ui(13, heavy: true))
                    .foregroundStyle(Palette.saffronLight)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Capsule().fill(Palette.night))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .slab(Palette.tint(c.cls), shadow: Palette.creamShadow, radius: 28, depth: 5)
            .overlay(alignment: .topTrailing) {
                PictureWord(meaning: c.meaning).frame(width: 84, height: 84).rotationEffect(.degrees(8)).padding(10)
            }

            VStack(spacing: 12) {
                ForEach(Array(words)) { w in
                    HStack(spacing: 14) {
                        Text(w.thai).font(Face.thai(28, looped: looped)).foregroundStyle(Palette.text(c.cls)).frame(width: 76, alignment: .leading)
                        VStack(alignment: .leading, spacing: 0) {
                            if model.progress.showRomanization { Text(w.rom).font(Face.ui(17, heavy: true)).foregroundStyle(Palette.ink) }
                            Text(w.meaning).font(Face.ui(13)).foregroundStyle(Palette.muted)
                        }
                        Spacer()
                        ToneGlyph(tone: w.tone).frame(width: 40, height: 28)
                        Button { speech.speak(w.thai) } label: {
                            Image(systemName: "play.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.text(c.cls))
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Palette.tint(c.cls)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Play \(w.rom)")
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .slab(radius: 20)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint(ToneRules.explain(w.shape))
                }
            }
            Spacer(minLength: 0)
            Button("Continue") { advance() }.buttonStyle(ChunkyStyle())
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 20)
        .onAppear { speech.speak("\(c.letter) \(c.keyWord)") }
        .id(c.letter)
    }

    private var concept: some View {
        VStack(spacing: 20) {
            topBar(0.5)
            Spacer()
            Gecko().frame(width: 150)
            Text(lesson.title).font(Face.display(28)).multilineTextAlignment(.center).foregroundStyle(Palette.ink)
            Text("This reading lesson arrives in the next update. Mark it done to keep going.")
                .font(Face.ui(16)).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
            Spacer()
            Button("Mark as done") {
                model.progress.complete(lesson, now: Date())
                close()
            }
            .buttonStyle(ChunkyStyle())
        }
        .padding(20)
    }
}

/// Small pictures for the key words the letters are named after. Letters without a drawing yet show none.
struct PictureWord: View {
    var meaning: String

    var body: some View {
        Group {
            switch meaning {
            case "bag": BagArt()
            default: EmptyView()
            }
        }
        .accessibilityHidden(true)
    }
}

struct BagArt: View {
    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 80
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            var handle = Path(); handle.move(to: p(29, 27)); handle.addCurve(to: p(51, 27), control1: p(29, 11), control2: p(51, 11))
            ctx.stroke(handle, with: .color(Palette.saffronText), style: StrokeStyle(lineWidth: 4.5 * s, lineCap: .round))
            var bag = Path()
            bag.move(to: p(15, 25)); bag.addLine(to: p(65, 25)); bag.addLine(to: p(61, 70))
            bag.addQuadCurve(to: p(55.5, 75), control: p(60.5, 75)); bag.addLine(to: p(24.5, 75))
            bag.addQuadCurve(to: p(19, 70), control: p(19.5, 75)); bag.closeSubpath()
            ctx.fill(bag, with: .color(Palette.saffron))
            ctx.fill(Path(CGRect(x: 15.5 * s, y: 25 * s, width: 49 * s, height: 8 * s)), with: .color(Color(hex: 0xE08E0B)))
            var smile = Path(); smile.move(to: p(30, 52)); smile.addQuadCurve(to: p(50, 52), control: p(40, 58))
            ctx.stroke(smile, with: .color(Color(hex: 0xFFD9A0)), style: StrokeStyle(lineWidth: 3 * s, lineCap: .round))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct LessonCompleteView: View {
    @EnvironmentObject private var model: AppModel
    let lesson: Lesson
    var close: () -> Void

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            Confetti().ignoresSafeArea()
            VStack(spacing: 20) {
                ZStack {
                    Circle().fill(Palette.nightCard).frame(width: 156, height: 156)
                    Circle().fill(Palette.nightLine).frame(width: 116, height: 116)
                    Gecko().frame(width: 150).offset(y: 6)
                }
                .padding(.top, 40)
                VStack(spacing: 4) {
                    Text("Lesson \(lesson.id) done!").font(Face.display(34)).foregroundStyle(Palette.cream)
                    Text(lesson.letters.isEmpty ? lesson.title : "\(lesson.letters.count) new letters").font(Face.ui(15)).foregroundStyle(Palette.lavender)
                }
                HStack(spacing: 12) {
                    ForEach(lesson.letters.prefix(5), id: \.self) { l in
                        LetterTile(letter: l, cls: ThaiScript.consonant(l)?.cls ?? .mid, state: .done, size: 58)
                    }
                }
                HStack(spacing: 10) {
                    stat("+\(lesson.letters.count)", "letters", Palette.saffronLight)
                    stat("\(model.progress.cards.count)", "review cards", Palette.jadeLight)
                    stat("\(lesson.minutes)", "minutes", Palette.indigoLight)
                }
                HStack {
                    Text("\(model.streak) days").font(Face.ui(14, heavy: true)).foregroundStyle(Palette.cream)
                    Spacer()
                    ForEach(Array(model.week.enumerated()), id: \.offset) { _, d in
                        Text(d.label).font(Face.ui(12, heavy: true))
                            .foregroundStyle(d.today ? Palette.ink : d.practised ? .white : Palette.muted)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(d.today ? Palette.saffron : d.practised ? Palette.indigo : Palette.nightCard))
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 20).fill(Palette.nightCard))
                Spacer()
                Button("Continue") { close() }
                    .buttonStyle(ChunkyStyle(fill: Palette.cream, shadow: Palette.lavender, text: Palette.ink))
            }
            .padding(20)
        }
    }

    private func stat(_ big: String, _ small: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(big).font(Face.display(26)).foregroundStyle(color)
            Text(small).font(Face.ui(13)).foregroundStyle(Palette.lavender)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .slab(Palette.nightCard, shadow: Palette.nightShadow, radius: 20)
    }
}

struct Confetti: View {
    @State private var drift = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let bits: [(CGFloat, CGFloat, CGFloat, CGFloat, Color, Double)] = [
        (0.08, 0.08, 14, 8, Palette.saffron, 20), (0.78, 0.11, 10, 10, Palette.jade, 0), (0.21, 0.18, 9, 16, Palette.indigoLight, -30),
        (0.87, 0.22, 16, 8, Palette.coral, 35), (0.04, 0.36, 10, 10, Palette.coral, 0), (0.93, 0.31, 12, 7, Palette.saffron, -20),
        (0.38, 0.07, 8, 8, Palette.jadeLight, 0), (0.64, 0.17, 14, 7, Color(hex: 0xFFD86B), 50),
    ]

    var body: some View {
        GeometryReader { g in
            ForEach(bits.indices, id: \.self) { i in
                let b = bits[i]
                RoundedRectangle(cornerRadius: 3)
                    .fill(b.4)
                    .frame(width: b.2, height: b.3)
                    .rotationEffect(.degrees(b.5))
                    .position(x: g.size.width * b.0, y: g.size.height * b.1 + (drift ? 8 : -6))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 3.2).repeatForever().delay(Double(i) * 0.3), value: drift)
            }
        }
        .onAppear { drift = true }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
