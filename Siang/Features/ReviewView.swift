import SwiftUI
import SiangKit

/// Spaced review: hear and read a word, then reveal its meaning and tone.
struct ReviewView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    var close: () -> Void

    @State private var queue: [ReviewCard] = []
    @State private var total = 0
    @State private var revealed = false

    private var looped: Bool { model.progress.loopedFont }

    var body: some View {
        FitScroll {
        VStack(spacing: 22) {
            HStack(spacing: 14) {
                RoundIconButton(systemName: "xmark", label: "Close review") { close() }
                ChunkyBar(value: total == 0 ? 1 : Double(total - queue.count) / Double(total), fill: Palette.jade)
                Text("\(total - queue.count) / \(total)").font(Face.ui(14, heavy: true)).foregroundStyle(Palette.muted)
            }
            if let card = queue.first, let item = StudyItem.find(card.thai) {
                stack(item)
                Spacer(minLength: 0)
                if revealed {
                    HStack(spacing: 12) {
                        Button(tr("Again")) { answer(card, gotIt: false) }
                            .buttonStyle(ChunkyStyle(fill: Palette.saffron, shadow: Palette.saffronShadow, text: Palette.ink))
                        Button(tr("Got it")) { answer(card, gotIt: true) }
                            .buttonStyle(ChunkyStyle(fill: Palette.jade, shadow: Palette.jadeShadow))
                    }
                } else {
                    Button(tr("Show answer")) { withAnimation(.spring(duration: 0.3)) { revealed = true } }
                        .buttonStyle(ChunkyStyle(fill: Palette.night, shadow: Color(hex: 0x120F26), text: Palette.cream))
                }
            } else {
                Spacer(minLength: 12)
                Gecko().frame(width: 150)
                Text(tr(total == 0 ? "Nothing due yet" : "All caught up")).font(Face.display(28)).foregroundStyle(Palette.ink)
                Text(tr(total == 0 ? "Finish a lesson or a word deck and its words come here." : "See you tomorrow.")).font(Face.ui(16)).foregroundStyle(Palette.muted)
                Spacer(minLength: 12)
                Button(tr("Done")) {
                    if total > 0 {
                        model.progress.markPractised(Date())
                        model.markDone(.review)
                    }
                    close()
                }
                .buttonStyle(ChunkyStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 20)
        }
        .background(Palette.cream.ignoresSafeArea())
        .onAppear {
            queue = Array(model.dueCards.prefix(20))
            total = queue.count
            if let first = queue.first { speech.speak(first.thai) }
        }
    }

    private func stack(_ w: StudyItem) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30).fill(Palette.saffronTint).rotationEffect(.degrees(6)).padding(.horizontal, 16).offset(y: 14)
            RoundedRectangle(cornerRadius: 30).fill(Palette.indigoTint).rotationEffect(.degrees(-4.5)).padding(.horizontal, 8).offset(y: 6)
            VStack(spacing: 14) {
                Text(w.thai).font(Face.thai(w.word == nil ? 48 : 72, looped: looped)).foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.5)
                Button { speech.speak(w.thai) } label: {
                    Image(systemName: "play.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(Palette.indigo)
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(Palette.indigoTint))
                        .background(Circle().fill(Color(hex: 0xC9CBF6)).offset(y: 4))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Play word"))
                if revealed {
                    VStack(spacing: 6) {
                        Text(w.rom).font(Face.ui(22, heavy: true)).foregroundStyle(Palette.ink)
                        Text(tr(w.meaning)).font(Face.ui(16)).foregroundStyle(Palette.muted)
                        if let word = w.word {
                            ToneGlyph(tone: word.tone).frame(width: 48, height: 34)
                            Text(ToneRules.explain(word.shape)).font(Face.ui(13)).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 400)
            .slab(radius: 30, depth: 6)
        }
        .frame(height: 430)
    }

    private func answer(_ card: ReviewCard, gotIt: Bool) {
        let now = Date()
        let updated = gotIt ? ReviewScheduler.gotIt(card, now: now) : ReviewScheduler.again(card, now: now)
        if let i = model.progress.cards.firstIndex(where: { $0.thai == card.thai }) {
            model.progress.cards[i] = updated
        }
        queue.removeFirst()
        if !gotIt { queue.append(updated) }
        revealed = false
        if let next = queue.first { speech.speak(next.thai) }
    }
}
