import SwiftUI
import SiangKit

/// Hear a word, pick its tone. Used for the free placement test and the daily Tone Ear drill.
/// Each question is spoken by the next available Thai voice, so the ear learns more than one speaker.
struct ToneDrillView: View {
    enum Mode { case placement, daily }

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    var mode: Mode
    var done: () -> Void

    @State private var questions: [ToneQuestion] = []
    @State private var index = 0
    @State private var picked: Tone?
    @State private var results: [Bool] = []
    @State private var showSummary = false
    @State private var showKey = false

    private var current: ToneQuestion? { questions.indices.contains(index) ? questions[index] : nil }

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            SoundRings(color: Palette.indigoLight, center: UnitPoint(x: 0.5, y: 0.3), count: 6, step: 36, opacity: 0.12)
                .ignoresSafeArea()
            FitScroll {
                if showSummary {
                    summary
                } else if let q = current {
                    question(q)
                }
            }
            .id(showSummary ? -1 : index)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !showSummary, let q = current, let picked {
                    Button(tr(picked == q.answer ? "Correct! Continue" : "Continue")) { next() }
                        .buttonStyle(ChunkyStyle(fill: picked == q.answer ? Palette.jade : Palette.indigo,
                                                 shadow: picked == q.answer ? Palette.jadeShadow : Palette.indigoShadow))
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 20)
                }
            }
        }
        .onAppear(perform: start)
        .sheet(isPresented: $showKey) {
            FitScroll {
                VStack(alignment: .leading, spacing: 16) {
                    Text(tr("The 5 tones")).font(Face.display(26)).foregroundStyle(Palette.ink)
                    ToneKeyList(dark: false)
                    Spacer(minLength: 0)
                }
                .padding(20)
            }
            .background(Palette.cream.ignoresSafeArea())
            .presentationDetents([.medium, .large])
        }
    }

    private func start() {
        guard questions.isEmpty else { return }
        let seed = Streak.key(Date()).unicodeScalars.reduce(UInt64(17)) { $0 &* 31 &+ UInt64($1.value) }
        questions = mode == .placement
            ? ToneDrill.placementTest()
            : ToneDrill.daily(count: 10, missed: model.progress.missedByTone, seed: seed)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { play() }
    }

    private func play() {
        guard let q = current else { return }
        speech.speak(q.word.thai, speaker: index)
    }

    private func question(_ q: ToneQuestion) -> some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                RoundIconButton(systemName: "xmark", fill: Palette.nightCard, shadow: Palette.nightShadow, tint: Palette.lavender, label: "Close") { done() }
                HStack(spacing: 4) {
                    ForEach(questions.indices, id: \.self) { i in
                        Capsule()
                            .fill(i < results.count ? (results[i] ? Palette.jadeLight : Palette.saffron) : i == index ? Palette.indigo : Palette.nightLine)
                            .frame(height: 10)
                    }
                }
                RoundIconButton(systemName: "questionmark", fill: Palette.nightCard, shadow: Palette.nightShadow, tint: Palette.lavender, label: "Hear the 5 tones") { showKey = true }
            }

            Text(tr("Which tone?")).font(Face.display(28)).foregroundStyle(Palette.cream)

            ZStack {
                PulseRings(color: Palette.indigoLight).frame(width: 112, height: 112)
                Button(action: play) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 112, height: 112)
                        .background(Circle().fill(Palette.indigo))
                        .background(Circle().fill(Palette.indigoShadow).offset(y: 6))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Play the word again"))
                Gecko(headphones: true).frame(width: 78).offset(x: -130, y: 20)
            }
            .frame(height: 124)

            Group {
                if let picked {
                    VStack(spacing: 8) {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(q.word.thai).font(Face.thai(30, looped: model.progress.loopedFont))
                            if model.progress.showRomanization { Text(q.word.rom).font(Face.ui(17, heavy: true)) }
                            Text(tr(q.word.meaning)).font(Face.ui(15)).foregroundStyle(Palette.lavender)
                        }
                        .foregroundStyle(Palette.cream)
                        .padding(.horizontal, 16).padding(.vertical, 4)
                        .background(Capsule().fill(Palette.nightCard))
                        if picked != q.answer, let ex = ToneIntro.example(for: q.answer) {
                            Button { speech.speak(ex.thai) } label: {
                                HStack(spacing: 8) {
                                    Text(tr("%@ tone, like", q.answer.title)).font(Face.ui(15)).foregroundStyle(Palette.lavender)
                                    Text(ex.thai).font(Face.thai(20, looped: model.progress.loopedFont)).foregroundStyle(Palette.cream)
                                    Text(tr(ex.meaning)).font(Face.ui(15)).foregroundStyle(Palette.lavender)
                                    Image(systemName: "play.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Palette.saffronLight)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(tr("%@ tone, like %@. Play", q.answer.title, tr(ex.meaning)))
                        }
                    }
                } else {
                    Text(tr("Listen, then pick its shape. Tap ? to hear all five."))
                        .font(Face.ui(14)).foregroundStyle(Palette.lavender)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(height: 84)

            VStack(spacing: 10) {
                ForEach(Tone.allCases, id: \.self) { tone in
                    toneButton(tone, answer: q.answer)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }

    private func toneButton(_ tone: Tone, answer: Tone) -> some View {
        let answered = picked != nil
        let isAnswer = answered && tone == answer
        let isWrongPick = answered && tone == picked && tone != answer
        let fg: Color = isAnswer ? Palette.jadeLight : isWrongPick ? Palette.saffronLight : answered ? Palette.muted : Palette.cream
        let bg: Color = isAnswer ? Color(hex: 0x103F37) : isWrongPick ? Color(hex: 0x3F2C12) : Palette.nightCard
        let border: Color = isAnswer ? Color(hex: 0x3DD6A6) : isWrongPick ? Palette.saffron : Palette.nightLine
        return Button {
            guard picked == nil else { return }
            picked = tone
            let ok = tone == answer
            results.append(ok)
            model.progress.record(tone: answer, correct: ok)
            if !ok { speech.speak(current?.word.thai ?? "", speaker: index) }
        } label: {
            HStack(spacing: 16) {
                ToneGlyph(tone: tone, color: fg, guide: Palette.nightLine, lineWidth: 2.8).frame(width: 46, height: 32)
                Text(tr(tone.title)).font(Face.ui(18, heavy: true)).foregroundStyle(fg)
                Spacer()
            }
            .padding(.horizontal, 18)
            .frame(height: 56)
            .slab(bg, shadow: Palette.nightShadow, radius: 18, border: border)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr("%@ tone", tone.title))
    }

    private func next() {
        picked = nil
        if index + 1 < questions.count {
            index += 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { play() }
        } else {
            finish()
        }
    }

    private func finish() {
        let score = results.filter { $0 }.count
        if mode == .placement {
            model.progress.placementScore = score
            Track.placement(score: score)
            var byTone: [Tone: Int] = [:]
            for (i, q) in questions.enumerated() where i < results.count && results[i] { byTone[q.answer, default: 0] += 1 }
            model.progress.placementByTone = byTone
            done()
        } else {
            model.progress.markPractised(Date())
            model.markDone(.drill)
            showSummary = true
        }
    }

    private var summary: some View {
        let score = results.filter { $0 }.count
        return VStack(spacing: 20) {
            Spacer(minLength: 12)
            Gecko(headphones: true).frame(width: 150)
            Text("\(score) / \(results.count)").font(Face.display(44)).foregroundStyle(Palette.cream)
            Text(tr(score >= 8 ? "Sharp ear today." : "The misses come back tomorrow.")).font(Face.ui(17)).foregroundStyle(Palette.lavender)
            Spacer(minLength: 12)
            Button(tr("Done")) { done() }
                .buttonStyle(ChunkyStyle(fill: Palette.cream, shadow: Palette.lavender, text: Palette.ink))
        }
        .padding(20)
    }
}
