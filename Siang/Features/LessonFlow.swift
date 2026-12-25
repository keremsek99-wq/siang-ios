import SwiftUI
import StoreKit
import SiangKit

/// One lesson: each letter with its picture word and example words, then a short check, then done.
struct LessonFlow: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    let lesson: Lesson
    var close: () -> Void

    @State private var index = 0
    @State private var finished = false
    @State private var checking = false
    @State private var checkIndex = 0
    @State private var checkPick: Int?

    private var looped: Bool { model.progress.loopedFont }

    var body: some View {
        Group {
            if finished {
                LessonCompleteView(lesson: lesson, close: close)
            } else if lesson.kind == .concept {
                if let content = Concepts.lesson(lesson.id) {
                    ConceptLessonView(lesson: lesson, content: content, close: close) {
                        withAnimation { finished = true }
                    }
                }
            } else if checking, questions.indices.contains(checkIndex) {
                FitScroll { checkPage(questions[checkIndex]) }.id("check\(checkIndex)")
            } else if let c = ThaiScript.consonant(lesson.letters[index]) {
                FitScroll { letterPage(c) }.id(c.letter)
            }
        }
        .background(Palette.cream.ignoresSafeArea())
    }

    private var questions: [LetterQuestion] { LetterCheck.questions(for: lesson) }

    private func advance() {
        if index + 1 < lesson.letters.count {
            withAnimation { index += 1 }
        } else if !questions.isEmpty && !checking {
            withAnimation { checking = true; checkIndex = 0 }
        } else {
            finish()
        }
    }

    private func finish() {
        model.progress.complete(lesson, now: Date())
        model.markDone(.lesson)
        Track.lessonDone(lesson.id)
        withAnimation { finished = true }
    }

    private func nextCheck() {
        checkPick = nil
        if checkIndex + 1 < questions.count {
            withAnimation { checkIndex += 1 }
        } else {
            finish()
        }
    }

    private func sayName(_ letter: String) {
        if let c = ThaiScript.consonant(letter) { speech.speak("\(c.letter) \(c.keyWord)") }
    }

    /// Hear a letter's name, pick the letter. One question per letter in the lesson.
    private func checkPage(_ q: LetterQuestion) -> some View {
        let total = lesson.letters.count + questions.count
        return VStack(spacing: 22) {
            topBar(Double(lesson.letters.count + checkIndex + 1) / Double(total + 1))
            Text(tr("Which letter?")).font(Face.display(28)).foregroundStyle(Palette.ink)
            Button { sayName(q.letter) } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 34, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 96, height: 96)
                    .background(Circle().fill(Palette.indigo))
                    .background(Circle().fill(Palette.indigoShadow).offset(y: 6))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("Play the letter name again"))
            HStack(spacing: 12) {
                ForEach(q.options.indices, id: \.self) { i in
                    letterOption(q, i)
                }
            }
            Group {
                if checkPick != nil, let c = ThaiScript.consonant(q.letter) {
                    Text("\(c.letter) \(c.keyWord) · \(model.progress.showRomanization ? c.name + " · " : "")\(tr(c.meaning))")
                        .font(Face.ui(16, heavy: true)).foregroundStyle(Palette.muted)
                } else {
                    Color.clear
                }
            }
            .frame(height: 24)
            Spacer(minLength: 0)
            if let checkPick {
                Button(tr(checkPick == q.answer ? "Correct! Continue" : "Continue")) { nextCheck() }
                    .buttonStyle(ChunkyStyle(fill: checkPick == q.answer ? Palette.jade : Palette.indigo,
                                             shadow: checkPick == q.answer ? Palette.jadeShadow : Palette.indigoShadow))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 20)
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { sayName(q.letter) } }
        .id("check\(checkIndex)")
    }

    private func letterOption(_ q: LetterQuestion, _ i: Int) -> some View {
        let letter = q.options[i]
        let cls = ThaiScript.consonant(letter)?.cls ?? .mid
        let answered = checkPick != nil
        let isAnswer = answered && i == q.answer
        let isWrong = answered && i == checkPick && i != q.answer
        let bg: Color = isAnswer ? Palette.jadeTint : isWrong ? Palette.saffronTint : Palette.card
        let border: Color? = isAnswer ? Palette.jade : isWrong ? Palette.saffron : nil
        return Button {
            guard checkPick == nil else { return }
            checkPick = i
            if i != q.answer { sayName(q.letter) }
        } label: {
            Text(letter)
                .font(Face.thai(64, looped: looped))
                .foregroundStyle(Palette.text(cls))
                .frame(maxWidth: .infinity)
                .frame(height: 120)
                .slab(bg, radius: 24, border: border)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr("Letter %@", letter))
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
                    .accessibilityLabel(tr("Letter %@", c.letter))
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(c.letter) \(c.keyWord)").font(Face.thai(22, looped: looped)).foregroundStyle(Palette.ink)
                        Text("\(model.progress.showRomanization ? c.name + " · " : "")\(tr(c.meaning))").font(Face.ui(15, heavy: true)).foregroundStyle(Palette.muted)
                    }
                    Button { speech.speak("\(c.letter) \(c.keyWord)") } label: {
                        Image(systemName: "play.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(Palette.ink)
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(Palette.fill(c.cls)))
                            .background(Circle().fill(Palette.shadow(c.cls)).offset(y: 4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tr("Play letter name"))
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
                ForEach(Array(words)) { w in WordRow(word: w) }
            }
            Spacer(minLength: 0)
            Button(tr("Continue")) { advance() }.buttonStyle(ChunkyStyle())
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 20)
        .onAppear { speech.speak("\(c.letter) \(c.keyWord)") }
        .id(c.letter)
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
    @Environment(\.requestReview) private var requestReview
    let lesson: Lesson
    var close: () -> Void

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            Confetti().ignoresSafeArea()
            FitScroll {
            VStack(spacing: 20) {
                ZStack {
                    Circle().fill(Palette.nightCard).frame(width: 156, height: 156)
                    Circle().fill(Palette.nightLine).frame(width: 116, height: 116)
                    Gecko().frame(width: 150).offset(y: 6)
                }
                .padding(.top, 12)
                VStack(spacing: 4) {
                    Text(tr("Lesson %ld done!", lesson.id)).font(Face.display(34)).foregroundStyle(Palette.cream)
                    Text(lesson.letters.isEmpty ? tr(lesson.title) : trp("%ld new letters", lesson.letters.count)).font(Face.ui(15)).foregroundStyle(Palette.lavender)
                }
                HStack(spacing: 12) {
                    ForEach(lesson.letters.prefix(5), id: \.self) { l in
                        LetterTile(letter: l, cls: ThaiScript.consonant(l)?.cls ?? .mid, state: .done, size: 58)
                    }
                }
                HStack(spacing: 10) {
                    if lesson.letters.isEmpty {
                        stat("+\(Concepts.lesson(lesson.id)?.itemCount ?? 0)", tr("words"), Palette.saffronLight)
                    } else {
                        stat("+\(lesson.letters.count)", tr("letters"), Palette.saffronLight)
                    }
                    stat("\(model.progress.cards.count)", tr("review cards"), Palette.jadeLight)
                    stat("\(lesson.minutes)", tr("minutes"), Palette.indigoLight)
                }
                HStack {
                    Text(trp("%ld days", model.streak)).font(Face.ui(14, heavy: true)).foregroundStyle(Palette.cream)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 6)
                    HStack(spacing: 4) {
                        ForEach(Array(model.week.enumerated()), id: \.offset) { _, d in
                            Text(d.label).font(Face.ui(12, heavy: true))
                                .foregroundStyle(d.today ? Palette.ink : d.practised ? .white : Palette.muted)
                                .lineLimit(1).minimumScaleFactor(0.6)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(d.today ? Palette.saffron : d.practised ? Palette.indigo : Palette.nightCard))
                        }
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 20).fill(Palette.nightCard))
                Spacer(minLength: 12)
                Button(tr("Continue")) {
                    // A finished lesson is a good moment to ask for a rating; ReviewPrompt keeps it rare.
                    if ReviewPrompt.shouldAsk(model.progress, now: Date()) {
                        ReviewPrompt.recordAsk(&model.progress, now: Date())
                        Track.ratingPrompt()
                        requestReview()
                    }
                    close()
                }
                .buttonStyle(ChunkyStyle(fill: Palette.cream, shadow: Palette.lavender, text: Palette.ink))
            }
            .padding(20)
            }
        }
    }

    private func stat(_ big: String, _ small: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(big).font(Face.display(26)).foregroundStyle(color)
            Text(tr(small)).font(Face.ui(13)).foregroundStyle(Palette.lavender)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 6)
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
