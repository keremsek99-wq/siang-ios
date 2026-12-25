import SwiftUI
import SiangKit

/// The Tones tab: pick something to say and open the mirror.
struct ToneMirrorHome: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @State private var target: SceneLine?
    @State private var drill = false
    @State private var askPaywall = false

    private let sentence = SceneLine("ไม้ใหม่ไม่ไหม้ไหม", "mái mài mâi mâi mǎi", "Doesn't new wood burn?")

    private var picks: [Word] {
        let learned = Set(model.progress.learnedLetters)
        let mine = Lexicon.words.filter { learned.contains($0.key) && !$0.hasLeadingH }
        return Array((mine.isEmpty ? Lexicon.words : mine).prefix(12))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(tr("Tones")).font(Face.display(30)).foregroundStyle(Palette.ink)
                Button { open(sentence) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(tr("FIVE TONES, ONE SENTENCE")).font(Face.ui(12, heavy: true)).tracking(0.5).foregroundStyle(Palette.lavender)
                        Text(sentence.thai).font(Face.thai(30, looped: model.progress.loopedFont)).foregroundStyle(Palette.cream)
                        Text(sentence.rom).font(Face.ui(16, heavy: true)).foregroundStyle(Palette.lavender)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(alignment: .bottomTrailing) { SoundRings().clipShape(RoundedRectangle(cornerRadius: 24)) }
                    .slab(Palette.night, shadow: Color(hex: 0x120F26), radius: 24, depth: 6)
                }
                .buttonStyle(.plain)

                Button {
                    if store.hasAccess || model.freeDrillAvailable {
                        if !store.hasAccess { model.useFreeDrill() }
                        drill = true
                    } else { askPaywall = true }
                } label: {
                    HStack(spacing: 14) {
                        Gecko(headphones: true).frame(width: 56, height: 56)
                        VStack(alignment: .leading) {
                            Text(tr("Tone Ear drill")).font(Face.display(17)).foregroundStyle(Palette.ink)
                            Text(tr("10 words, several voices")).font(Face.ui(13)).foregroundStyle(Palette.muted)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .slab(Palette.indigoTint, shadow: Color(hex: 0xC9CBF6))
                }
                .buttonStyle(.plain)

                Text(tr("Say a word")).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink).padding(.top, 4)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 12) {
                    ForEach(picks) { w in
                        Button { open(SceneLine(w.thai, w.rom, w.meaning)) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(w.thai).font(Face.thai(22, looped: model.progress.loopedFont)).foregroundStyle(Palette.ink)
                                    Text(w.rom).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.muted)
                                }
                                Spacer()
                                ToneGlyph(tone: w.tone).frame(width: 34, height: 24)
                            }
                            .padding(12)
                            .slab(radius: 18)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .scrollIndicators(.hidden)
        .background(Palette.cream.ignoresSafeArea())
        .fullScreenCover(item: $target) { line in ToneMirrorView(target: line) { target = nil } }
        .fullScreenCover(isPresented: $drill) { ToneDrillView(mode: .daily) { drill = false } }
        .paywallGate($askPaywall, from: .tones)
    }

    private func open(_ line: SceneLine) {
        if store.hasAccess { target = line } else { askPaywall = true }
    }
}

/// Hold to record; the app draws your pitch over the model voice's pitch. No score, only the picture.
struct ToneMirrorView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    @StateObject private var recorder = Recorder()
    let target: SceneLine
    var close: () -> Void

    @State private var model_: [Double] = []
    @State private var mine: [Double] = []
    @State private var micDenied = false
    @State private var analysing = false

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            FitScroll {
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    RoundIconButton(systemName: "xmark", fill: Palette.nightCard, shadow: Palette.nightShadow, tint: Palette.lavender, label: "Close") { close() }
                    Text(tr("Tone Mirror")).font(Face.display(18)).foregroundStyle(Palette.cream)
                    Spacer()
                    Button(tr(speech.slow ? "0.65×" : "1×")) { speech.slow.toggle() }
                        .font(Face.ui(13, heavy: true)).foregroundStyle(Palette.lavender)
                        .padding(.horizontal, 12).frame(height: 36)
                        .background(Capsule().fill(Palette.nightCard))
                        .accessibilityLabel(tr(speech.slow ? "Slow speech on" : "Slow speech off"))
                }
                VStack(spacing: 2) {
                    Text(target.thai).font(Face.thai(32, looped: model.progress.loopedFont)).foregroundStyle(Palette.cream)
                        .multilineTextAlignment(.center)
                    if model.progress.showRomanization {
                        Text(target.rom).font(Face.ui(17, heavy: true)).foregroundStyle(Palette.lavender)
                    }
                    Text(tr(target.english)).font(Face.ui(14)).foregroundStyle(Color(hex: 0x8A84A3))
                }
                chart
                tip
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
            }
            // The hold-to-record button stays outside the scroll view so a drag never cancels a take.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                controls
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                    .background(Palette.night)
            }
        }
        .task {
            let r = await speech.render(target.thai)
            model_ = PitchTrace.contour(r.samples, rate: r.rate)
            speech.speak(target.thai)
        }
        .alert(tr("Microphone is off"), isPresented: $micDenied) {
            Button(tr("OK"), role: .cancel) {}
        } message: {
            Text(tr("Turn on the microphone for Siang in Settings to use Tone Mirror."))
        }
    }

    private var chart: some View {
        VStack(spacing: 12) {
            Canvas { ctx, size in
                for y in [0.15, 0.5, 0.85] {
                    var g = Path()
                    g.move(to: CGPoint(x: 8, y: size.height * y))
                    g.addLine(to: CGPoint(x: size.width - 8, y: size.height * y))
                    ctx.stroke(g, with: .color(Palette.nightLine), lineWidth: 1)
                }
                draw(model_, in: size, ctx: ctx, color: Palette.indigoLight, dashed: false)
                draw(mine, in: size, ctx: ctx, color: Palette.saffron, dashed: true)
            }
            .frame(height: 170)
            .overlay {
                if model_.isEmpty {
                    ProgressView().tint(Palette.lavender)
                }
            }
            .accessibilityLabel(tr(mine.isEmpty ? "Pitch of the model voice" : "Your pitch drawn over the model voice"))
            HStack(spacing: 18) {
                legend(Palette.indigoLight, tr("Model voice"), dashed: false)
                legend(Palette.saffron, tr("You"), dashed: true)
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 6)
        .slab(Palette.nightCard, shadow: Palette.nightShadow, radius: 26, depth: 6)
    }

    private func draw(_ v: [Double], in size: CGSize, ctx: GraphicsContext, color: Color, dashed: Bool) {
        guard v.count > 1 else { return }
        let range = 7.0
        var p = Path()
        for (i, s) in v.enumerated() {
            let x = 12 + (size.width - 24) * CGFloat(i) / CGFloat(v.count - 1)
            let clamped = max(-range, min(range, s))
            let y = size.height / 2 - CGFloat(clamped / range) * (size.height / 2 - 10)
            if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
        }
        ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: dashed ? 3.4 : 4, lineCap: .round, lineJoin: .round, dash: dashed ? [1, 7] : []))
    }

    private func legend(_ c: Color, _ title: String, dashed: Bool) -> some View {
        HStack(spacing: 6) {
            Capsule().fill(c).frame(width: 18, height: 4).opacity(dashed ? 0.7 : 1)
            Text(tr(title)).font(Face.ui(12)).foregroundStyle(Palette.lavender)
        }
    }

    @ViewBuilder private var tip: some View {
        if mine.isEmpty {
            Text(tr("Listen, then hold the mic and say it. Your voice draws the dotted line."))
                .font(Face.ui(15)).foregroundStyle(Palette.lavender)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        } else if let text = feedback {
            HStack(alignment: .bottom, spacing: 4) {
                Gecko().frame(width: 72, height: 72)
                Text(tr(text))
                    .font(Face.ui(15, heavy: true)).foregroundStyle(Palette.ink)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 6, bottomTrailingRadius: 18, topTrailingRadius: 18).fill(Palette.cream))
                    .padding(.bottom, 16)
                Spacer(minLength: 0)
            }
        }
    }

    /// A plain-words nudge from the overall shape. Shown only when there is a take to compare.
    private var feedback: String? {
        guard mine.count > 4, model_.count > 4 else { return mine.isEmpty ? nil : tr("Say it again, a little louder.") }
        func shape(_ v: [Double]) -> (start: Double, end: Double, peak: Double) {
            let n = v.count
            let head = v.prefix(max(1, n / 4)).reduce(0, +) / Double(max(1, n / 4))
            let tail = v.suffix(max(1, n / 4)).reduce(0, +) / Double(max(1, n / 4))
            return (head, tail, v.max() ?? 0)
        }
        let a = shape(model_), b = shape(mine)
        let modelMove = a.end - a.start, myMove = b.end - b.start
        if abs(modelMove) > 2, abs(myMove) < 1 { return tr(modelMove < 0 ? "Let your voice drop more." : "Let your voice climb more.") }
        if modelMove < -2, myMove > 1 { return tr("It should fall, not rise.") }
        if modelMove > 2, myMove < -1 { return tr("It should rise, not fall.") }
        return tr("Close to the model. Try once more.")
    }

    private var controls: some View {
        HStack {
            Spacer()
            Button { speech.speak(target.thai) } label: {
                Image(systemName: "play.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(Palette.indigoLight)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Palette.nightCard))
                    .background(Circle().fill(Palette.nightShadow).offset(y: 4))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("Play model voice"))
            Spacer()
            ZStack {
                if recorder.recording { PulseRings(color: Palette.saffron) }
                Image(systemName: "mic.fill").font(.system(size: 32, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 92, height: 92)
                    .background(Circle().fill(recorder.recording ? Palette.saffron : Palette.indigo))
                    .background(Circle().fill(recorder.recording ? Palette.saffronShadow : Palette.indigoShadow).offset(y: 6))
            }
            .frame(width: 92, height: 92)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !recorder.recording && !analysing { beginRecording() }
                    }
                    .onEnded { _ in endRecording() }
            )
            .accessibilityLabel(tr("Hold to record"))
            .accessibilityAddTraits(.isButton)
            Spacer()
            Button { recorder.playTake() } label: {
                Image(systemName: "play.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(Palette.saffron)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Palette.nightCard))
                    .background(Circle().fill(Palette.nightShadow).offset(y: 4))
            }
            .buttonStyle(.plain)
            .disabled(!recorder.hasTake)
            .opacity(recorder.hasTake ? 1 : 0.4)
            .accessibilityLabel(tr("Play my recording"))
            Spacer()
        }
    }

    private func beginRecording() {
        analysing = true
        Task {
            let ok = await recorder.permission()
            if ok {
                recorder.start()
                Track.mirrorTry()
            } else {
                micDenied = true
            }
            analysing = false
        }
    }

    private func endRecording() {
        guard recorder.recording else { return }
        let take = recorder.stop()
        analysing = true
        Task.detached(priority: .userInitiated) {
            let trace = PitchTrace.contour(take.samples, rate: take.rate)
            await MainActor.run {
                mine = trace
                analysing = false
                model.progress.markPractised(Date())
            }
        }
    }
}
