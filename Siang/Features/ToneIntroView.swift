import SwiftUI
import SiangKit

/// First run: hear the five tones, then pick out six words that differ only in tone, then see what comes next.
struct ToneIntroView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    var done: () -> Void

    private enum Phase: Hashable { case listen, pair(Int), result }

    @State private var phase: Phase = .listen
    @State private var picked: Bool?
    @State private var results: [Bool] = []

    private let pairs = ToneIntro.pairs
    private var looped: Bool { model.progress.loopedFont }

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            SoundRings(color: Palette.indigoLight, center: UnitPoint(x: 0.5, y: 0.25), count: 6, step: 36, opacity: 0.1)
                .ignoresSafeArea()
            FitScroll {
                switch phase {
                case .listen: listen
                case .pair(let i): pairPage(pairs[i], index: i)
                case .result: result
                }
            }
            .id(phase)
        }
        .animation(.easeInOut(duration: 0.2), value: phase)
    }

    // MARK: Listen

    private var listen: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(tr("Thai has 5 tones")).font(Face.display(30)).foregroundStyle(Palette.cream)
                Text(tr("The same sound with a new tone is a new word. Tap each one."))
                    .font(Face.ui(16)).foregroundStyle(Palette.lavender)
            }
            .padding(.top, 20)
            ToneKeyList(dark: true)
            Spacer(minLength: 0)
            Button(tr("Can you hear the difference?")) { withAnimation { phase = .pair(0) } }
                .buttonStyle(ChunkyStyle(fill: Palette.cream, shadow: Palette.lavender, text: Palette.ink))
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
    }

    // MARK: Pairs

    private func pairPage(_ p: ToneIntro.Pair, index: Int) -> some View {
        VStack(spacing: 18) {
            HStack(spacing: 4) {
                ForEach(pairs.indices, id: \.self) { i in
                    Capsule()
                        .fill(i < results.count ? (results[i] ? Palette.jadeLight : Palette.saffron) : i == index ? Palette.indigo : Palette.nightLine)
                        .frame(height: 10)
                }
            }
            .padding(.top, 12)

            Text(tr("Which word did you hear?")).font(Face.display(26)).foregroundStyle(Palette.cream)

            ZStack {
                PulseRings(color: Palette.indigoLight).frame(width: 104, height: 104)
                Button { speech.speak(p.answer.thai, speaker: index) } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 36, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 104, height: 104)
                        .background(Circle().fill(Palette.indigo))
                        .background(Circle().fill(Palette.indigoShadow).offset(y: 6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Play again"))
            }
            .frame(height: 118)

            HStack(spacing: 12) {
                option(p.a, isAnswer: p.answerIsA, pickedThis: picked == true, index: index)
                option(p.b, isAnswer: !p.answerIsA, pickedThis: picked == false, index: index)
            }

            Group {
                if let picked {
                    let right = picked == p.answerIsA
                    Text(tr(right ? "Yes! Only the tone is different." : "Close. Tap both to hear the difference."))
                        .font(Face.ui(16, heavy: true))
                        .foregroundStyle(right ? Palette.jadeLight : Palette.saffronLight)
                        .multilineTextAlignment(.center)
                } else {
                    Color.clear
                }
            }
            .frame(height: 44)

            Spacer(minLength: 0)

            if picked != nil {
                Button(tr("Continue")) { next(index) }
                    .buttonStyle(ChunkyStyle(fill: Palette.cream, shadow: Palette.lavender, text: Palette.ink))
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { speech.speak(p.answer.thai, speaker: index) }
        }
        .id(index)
    }

    private func option(_ w: Word, isAnswer: Bool, pickedThis: Bool, index: Int) -> some View {
        let answered = picked != nil
        let border: Color = answered && isAnswer ? Color(hex: 0x3DD6A6) : answered && pickedThis ? Palette.saffron : Palette.nightLine
        let bg: Color = answered && isAnswer ? Color(hex: 0x103F37) : answered && pickedThis ? Color(hex: 0x3F2C12) : Palette.nightCard
        return Button {
            if picked == nil {
                let choseA = w == pairs[index].a
                picked = choseA
                let ok = choseA == pairs[index].answerIsA
                results.append(ok)
                model.progress.record(tone: pairs[index].answer.tone, correct: ok)
            }
            speech.speak(w.thai, speaker: index)
        } label: {
            VStack(spacing: 6) {
                Text(w.thai).font(Face.thai(44, looped: looped)).foregroundStyle(Palette.cream)
                Text(tr(w.meaning)).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.lavender)
                if answered {
                    ToneGlyph(tone: w.tone, color: Palette.saffronLight, guide: Palette.nightLine, lineWidth: 2.8)
                        .frame(width: 46, height: 30)
                    Text(tr(w.tone.title)).font(Face.ui(13)).foregroundStyle(Palette.lavender)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .slab(bg, shadow: Palette.nightShadow, radius: 22, border: border)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr(w.meaning))
    }

    private func next(_ index: Int) {
        picked = nil
        if index + 1 < pairs.count {
            withAnimation { phase = .pair(index + 1) }
        } else {
            let score = results.filter { $0 }.count
            model.progress.placementScore = score
            Track.placement(score: score)
            var byTone: [Tone: Int] = [:]
            for (i, p) in pairs.enumerated() where i < results.count && results[i] { byTone[p.answer.tone, default: 0] += 1 }
            model.progress.placementByTone = byTone
            withAnimation { phase = .result }
        }
    }

    // MARK: Result

    private var result: some View {
        let score = results.filter { $0 }.count
        let first = Course.lessons[0]
        return VStack(spacing: 18) {
            Spacer(minLength: 12)
            Gecko(headphones: true).frame(width: 140)
            Text("\(score) / \(pairs.count)").font(Face.display(46)).foregroundStyle(Palette.cream)
            Text(tr(score >= 5 ? "Sharp ear. Let's put it to work." : "Every ear starts here. Ten minutes a day trains it."))
                .font(Face.ui(17)).foregroundStyle(Palette.lavender).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Text(tr("YOUR PLAN")).font(Face.ui(12, heavy: true)).tracking(0.6).foregroundStyle(Palette.lavender)
                planLine("1", tr("Lesson 1: %@", first.letters.joined(separator: " ")), tr("Your first letters"))
                planLine("2", tr("Tone Ear"), tr("3 minutes, new words every day"))
                planLine("3", tr("Review"), tr("Words come back before you forget"))
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .slab(Palette.nightCard, shadow: Palette.nightShadow, radius: 22)
            Spacer(minLength: 12)
            Button(tr("Continue")) { done() }
                .buttonStyle(ChunkyStyle(fill: Palette.cream, shadow: Palette.lavender, text: Palette.ink))
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
    }

    private func planLine(_ n: String, _ title: String, _ sub: String) -> some View {
        HStack(spacing: 12) {
            Text(n).font(Face.display(16)).foregroundStyle(Palette.ink)
                .frame(width: 30, height: 30).background(Circle().fill(Palette.saffron))
            VStack(alignment: .leading, spacing: 0) {
                Text(tr(title)).font(Face.ui(16, heavy: true)).foregroundStyle(Palette.cream)
                Text(tr(sub)).font(Face.ui(13)).foregroundStyle(Palette.lavender)
            }
        }
    }
}

/// The five tones, each with its shape, name and one example word to tap. Used on first run and as the drill's key.
struct ToneKeyList: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    var dark: Bool

    /// "Mittel", "Hoch" at 17 pt; "Steigend" at 15; "Descendant", "Восходящий" at 13.
    static func nameSize(_ name: String) -> CGFloat {
        name.count <= 7 ? 17 : name.count <= 9 ? 15 : 13
    }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Array(ToneIntro.examples.enumerated()), id: \.offset) { i, w in
                Button { speech.speak(w.thai, speaker: i) } label: {
                    HStack(spacing: 10) {
                        ToneGlyph(tone: w.tone, color: dark ? Palette.saffronLight : Palette.indigo,
                                  guide: dark ? Palette.nightLine : Palette.creamLine, lineWidth: 3)
                            .frame(width: 44, height: 34)
                        // Size by length: minimumScaleFactor in this fixed-width slot shrank every name to its minimum.
                        Text(w.tone.title).font(Face.ui(Self.nameSize(w.tone.title), heavy: true))
                            .foregroundStyle(dark ? Palette.cream : Palette.ink)
                            .lineLimit(1)
                            .frame(width: 86, alignment: .leading)
                        Text(w.thai).font(Face.thai(26, looped: model.progress.loopedFont))
                            .foregroundStyle(dark ? Palette.cream : Palette.ink)
                            .fixedSize()
                        VStack(alignment: .leading, spacing: 0) {
                            Text(w.rom).font(Face.ui(14, heavy: true)).foregroundStyle(dark ? Palette.lavender : Palette.ink)
                                .lineLimit(1)
                            Text(tr(w.meaning)).font(Face.ui(12)).foregroundStyle(dark ? Palette.lavender : Palette.muted)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "play.fill").font(.system(size: 13, weight: .bold))
                            .foregroundStyle(dark ? Palette.cream : Palette.indigo)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(dark ? Palette.indigo : Palette.indigoTint))
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .slab(dark ? Palette.nightCard : Palette.card, shadow: dark ? Palette.nightShadow : Palette.creamShadow, radius: 18)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("%@ tone: %@", w.tone.title, tr(w.meaning)))
            }
        }
    }
}
