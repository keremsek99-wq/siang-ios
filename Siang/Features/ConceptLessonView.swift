import SwiftUI
import SiangKit

/// A concept lesson: a few pages with one big symbol and the words that show it, then short checks.
struct ConceptLessonView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    let lesson: Lesson
    let content: ConceptLesson
    var close: () -> Void
    var finish: () -> Void

    @State private var page = 0
    @State private var picked: Int?

    private var looped: Bool { model.progress.loopedFont }
    private var total: Int { content.steps.count + content.checks.count }

    var body: some View {
        Group {
            if page < content.steps.count {
                // The word list scrolls on its own, so the page always fits.
                VStack(spacing: 18) {
                    header
                    stepPage(content.steps[page])
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 20)
            } else {
                FitScroll {
                    VStack(spacing: 18) {
                        header
                        checkPage(content.checks[page - content.steps.count])
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 20)
                }
                .id("checkScroll\(page)")
            }
        }
        .background(Palette.cream.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: 14) {
            RoundIconButton(systemName: "xmark", label: "Close lesson") { close() }
            ChunkyBar(value: Double(page + 1) / Double(total + 1))
        }
    }

    private func next() {
        picked = nil
        if page + 1 < total {
            withAnimation { page += 1 }
        } else {
            model.progress.addCards(content.steps.flatMap(\.words), now: Date())
            model.progress.complete(lesson, now: Date())
            model.markDone(.lesson)
            Track.lessonDone(lesson.id)
            finish()
        }
    }

    // MARK: Steps

    private func stepPage(_ step: ConceptStep) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text(step.glyph)
                    .font(Face.thai(step.glyph.count > 4 ? 64 : 96, looped: looped))
                    .foregroundStyle(Palette.indigo)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(tr(step.title))
                    .font(Face.display(24))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .padding(.horizontal, 16)
            .slab(Palette.indigoTint, shadow: Palette.creamShadow, radius: 28, depth: 5)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(step.words) { w in WordRow(word: w) }
                    ForEach(step.phrases) { p in PhraseRow(phrase: p) }
                }
                .padding(.bottom, 6)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button(tr("Continue")) { next() }.buttonStyle(ChunkyStyle())
        }
        .onAppear {
            if let first = step.words.first?.thai ?? step.phrases.first?.thai { speech.speak(first) }
        }
        .id("step\(page)")
    }

    // MARK: Checks

    private func checkPage(_ check: ConceptCheck) -> some View {
        VStack(spacing: 18) {
            Text(check.prompt).font(Face.display(28)).foregroundStyle(Palette.ink)

            HStack(spacing: 16) {
                Text(check.thai)
                    .font(Face.thai(check.thai.count > 6 ? 40 : 56, looped: looped))
                    .foregroundStyle(Palette.ink)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Button { speech.speak(check.thai) } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(Circle().fill(Palette.indigo))
                        .background(Circle().fill(Palette.indigoShadow).offset(y: 4))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Play"))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .slab(radius: 28, depth: 5)

            Group {
                if picked != nil, check.kind != .sound, model.progress.showRomanization {
                    Text(check.rom).font(Face.ui(17, heavy: true)).foregroundStyle(Palette.muted)
                } else {
                    Color.clear
                }
            }
            .frame(height: 24)

            VStack(spacing: 10) {
                ForEach(check.options.indices, id: \.self) { i in
                    optionButton(check, i)
                }
            }

            Spacer(minLength: 0)

            if let picked {
                Button(tr(picked == check.answer ? "Correct! Continue" : "Continue")) { next() }
                    .buttonStyle(ChunkyStyle(fill: picked == check.answer ? Palette.jade : Palette.indigo,
                                             shadow: picked == check.answer ? Palette.jadeShadow : Palette.indigoShadow))
            }
        }
        .onAppear {
            if check.kind != .meaning { speech.speak(check.thai) }
        }
        .id("check\(page)")
    }

    private func optionButton(_ check: ConceptCheck, _ i: Int) -> some View {
        let answered = picked != nil
        let isAnswer = answered && i == check.answer
        let isWrongPick = answered && i == picked && i != check.answer
        let fg: Color = isAnswer ? Palette.jadeShadow : isWrongPick ? Palette.saffronText : answered ? Palette.muted : Palette.ink
        let bg: Color = isAnswer ? Palette.jadeTint : isWrongPick ? Palette.saffronTint : Palette.card
        let border: Color? = isAnswer ? Palette.jade : isWrongPick ? Palette.saffron : nil
        return Button {
            guard picked == nil else { return }
            picked = i
            let ok = i == check.answer
            if check.kind == .tone, check.tones.indices.contains(check.answer) {
                model.progress.record(tone: check.tones[check.answer], correct: ok)
            }
            if !ok { speech.speak(check.thai) }
        } label: {
            HStack(spacing: 14) {
                if check.kind == .tone, check.tones.indices.contains(i) {
                    ToneGlyph(tone: check.tones[i], color: fg, lineWidth: 2.8).frame(width: 46, height: 32)
                }
                Text(tr(check.options[i])).font(Face.ui(18, heavy: true)).foregroundStyle(fg)
                Spacer()
            }
            .padding(.horizontal, 18)
            .frame(height: 56)
            .slab(bg, radius: 18, border: border)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr(check.options[i]))
    }
}

/// A word with its romanization, meaning, tone and a play button. Coloured by the class that sets its tone.
struct WordRow: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    let word: Word

    var body: some View {
        HStack(spacing: 14) {
            Text(word.thai)
                .font(Face.thai(28, looped: model.progress.loopedFont))
                .foregroundStyle(Palette.text(word.shape.cls))
                .frame(minWidth: 76, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                if model.progress.showRomanization { Text(word.rom).font(Face.ui(17, heavy: true)).foregroundStyle(Palette.ink) }
                Text(tr(word.meaning)).font(Face.ui(13)).foregroundStyle(Palette.muted)
            }
            Spacer()
            ToneGlyph(tone: word.tone).frame(width: 40, height: 28)
            Button { speech.speak(word.thai) } label: {
                Image(systemName: "play.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.text(word.shape.cls))
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Palette.tint(word.shape.cls)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("Play %@", word.rom))
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .slab(radius: 20)
        .accessibilityElement(children: .combine)
        .accessibilityHint(ToneRules.explain(word.shape))
    }
}

/// A sign, menu or message line: Thai, romanization, meaning and a play button.
struct PhraseRow: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    let phrase: Phrase

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(phrase.thai).font(Face.thai(26, looped: model.progress.loopedFont)).foregroundStyle(Palette.ink)
                if model.progress.showRomanization { Text(phrase.rom).font(Face.ui(15, heavy: true)).foregroundStyle(Palette.muted) }
                Text(tr(phrase.meaning)).font(Face.ui(13)).foregroundStyle(Palette.muted)
            }
            Spacer()
            Button { speech.speak(phrase.thai) } label: {
                Image(systemName: "play.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.indigo)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Palette.indigoTint))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("Play %@", tr(phrase.meaning)))
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .slab(radius: 20)
        .accessibilityElement(children: .combine)
    }
}
