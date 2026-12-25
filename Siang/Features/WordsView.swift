import SwiftUI
import SiangKit

/// The Words tab: Price Ear and twelve topic decks. Learned items go into spaced review.
struct WordsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @State private var deck: Deck?
    @State private var priceDrill = false
    @State private var askPaywall = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr("Words")).font(Face.display(30)).foregroundStyle(Palette.ink)
                    Text(tr("%ld of %ld words learned", learnedTotal, Decks.itemCount))
                        .font(Face.ui(14)).foregroundStyle(Palette.muted)
                }

                Button { priceDrill = true } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "banknote.fill")
                            .font(.system(size: 24, weight: .bold)).foregroundStyle(Palette.ink)
                            .frame(width: 56, height: 56)
                            .background(Circle().fill(Palette.saffron))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(tr("Price Ear")).font(Face.display(18)).foregroundStyle(Palette.cream)
                            Text(tr("Hear a price in Thai, pick the number")).font(Face.ui(13)).foregroundStyle(Palette.lavender)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 15, weight: .heavy)).foregroundStyle(Palette.lavender)
                    }
                    .padding(14)
                    .slab(Palette.night, shadow: Palette.nightShadow)
                }
                .buttonStyle(.plain)

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Decks.all) { d in tile(d) }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .scrollIndicators(.hidden)
        .background(Palette.cream.ignoresSafeArea())
        .fullScreenCover(item: $deck) { d in DeckView(deck: d) { deck = nil } }
        .fullScreenCover(isPresented: $priceDrill) { PriceDrillView { priceDrill = false } }
        .paywallGate($askPaywall, from: .words)
    }

    private var learnedTotal: Int { Decks.all.reduce(0) { $0 + model.progress.learned(in: $1) } }

    private func tile(_ d: Deck) -> some View {
        let locked = !d.free && !store.hasAccess
        let done = model.progress.learned(in: d)
        return Button {
            if locked {
                askPaywall = true
            } else {
                deck = d
                Track.deckOpened(d.id)
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: d.symbol)
                        .font(.system(size: 18, weight: .bold)).foregroundStyle(Palette.indigo)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Palette.indigoTint))
                    Spacer()
                    if locked {
                        Image(systemName: "lock.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.muted)
                    } else if d.free {
                        Text(tr("FREE")).font(Face.ui(11, heavy: true)).foregroundStyle(Palette.jade)
                    }
                }
                Text(tr(d.title)).font(Face.display(16)).foregroundStyle(Palette.ink)
                    .lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                ChunkyBar(value: Double(done) / Double(max(1, d.items.count)), fill: done == d.items.count ? Palette.jade : Palette.indigo)
                Text(tr("%ld/%ld", done, d.items.count)).font(Face.ui(12, heavy: true)).foregroundStyle(Palette.muted)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
            .slab()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(tr(d.title)), \(tr("%ld/%ld", done, d.items.count))\(locked ? ", " + tr("Locked") : "")")
    }
}

/// One deck: its words, and a short study round of new ones followed by a quiz.
struct DeckView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    let deck: Deck
    var close: () -> Void

    @State private var session: [DeckItem]?

    private var learned: Set<String> { Set(model.progress.cards.map(\.thai)) }
    private var fresh: [DeckItem] { deck.items.filter { !learned.contains($0.thai) } }

    var body: some View {
        Group {
            if let session {
                DeckSession(deck: deck, items: session) { learnedNow in
                    if !learnedNow.isEmpty {
                        model.progress.addCards(thai: learnedNow, now: Date())
                    }
                    model.progress.markPractised(Date())
                    self.session = nil
                }
            } else {
                list
            }
        }
        .background(Palette.cream.ignoresSafeArea())
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    RoundIconButton(systemName: "xmark", label: "Close") { close() }
                    Spacer()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr(deck.title)).font(Face.display(28)).foregroundStyle(Palette.ink)
                    Text(tr(deck.subtitle)).font(Face.ui(15)).foregroundStyle(Palette.muted)
                }
                if fresh.isEmpty {
                    Button(tr("Practise this deck")) { session = Array(deck.items.shuffled().prefix(10)) }
                        .buttonStyle(ChunkyStyle(fill: Palette.jade, shadow: Palette.jadeShadow))
                } else {
                    Button(trp("Learn %ld new words", min(8, fresh.count))) { session = Array(fresh.prefix(8)) }
                        .buttonStyle(ChunkyStyle())
                }
                VStack(spacing: 0) {
                    ForEach(deck.items) { item in
                        row(item)
                        if item != deck.items.last { Divider().overlay(Palette.creamLine) }
                    }
                }
                .padding(.horizontal, 14)
                .slab()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
    }

    private func row(_ item: DeckItem) -> some View {
        Button { speech.speak(item.thai) } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.thai).font(Face.thai(20, looped: model.progress.loopedFont)).foregroundStyle(Palette.ink)
                    if model.progress.showRomanization {
                        Text(item.rom).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.muted)
                    }
                }
                Spacer(minLength: 8)
                Text(tr(item.meaning)).font(Face.ui(14)).foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.trailing)
                if learned.contains(item.thai) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.jade)
                } else {
                    Image(systemName: "speaker.wave.2.fill").font(.system(size: 13)).foregroundStyle(Palette.indigo)
                }
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.rom), \(tr(item.meaning))")
        .accessibilityHint(tr("Plays the word"))
    }
}

/// Cards for each new item, then one meaning question per item.
private struct DeckSession: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: Speech
    let deck: Deck
    let items: [DeckItem]
    var finish: ([String]) -> Void

    @State private var index = 0
    @State private var quizzing = false
    @State private var picked: String?
    @State private var right = 0
    @State private var done = false

    private var total: Int { items.count * 2 }
    private var step: Int { quizzing ? items.count + index : index }

    var body: some View {
        FitScroll {
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    RoundIconButton(systemName: "xmark", label: "Close") { finish([]) }
                    ChunkyBar(value: done ? 1 : Double(step) / Double(total))
                }
                if done {
                    summary
                } else if quizzing {
                    question(items[index])
                } else {
                    card(items[index])
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .id("\(quizzing)-\(index)-\(done)")
        .onAppear { speech.speak(items[0].thai) }
    }

    private func card(_ item: DeckItem) -> some View {
        VStack(spacing: 18) {
            Text(tr("New word")).font(Face.ui(13, heavy: true)).foregroundStyle(Palette.muted)
            VStack(spacing: 14) {
                Text(item.thai).font(Face.thai(46, looped: model.progress.loopedFont)).foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.6)
                Text(item.rom).font(Face.ui(20, heavy: true)).foregroundStyle(Palette.indigo)
                Text(tr(item.meaning)).font(Face.ui(17)).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
                playButton(item)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .slab(radius: 30, depth: 6)
            Spacer(minLength: 12)
            Button(tr("Next")) {
                if index + 1 < items.count {
                    index += 1
                } else {
                    index = 0
                    quizzing = true
                }
                speech.speak(items[index].thai)
            }
            .buttonStyle(ChunkyStyle())
        }
    }

    private func question(_ item: DeckItem) -> some View {
        let options = choices(for: item)
        return VStack(spacing: 18) {
            Text(tr("What does it mean?")).font(Face.display(26)).foregroundStyle(Palette.ink)
            VStack(spacing: 8) {
                Text(item.thai).font(Face.thai(40, looped: model.progress.loopedFont)).foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.6)
                if model.progress.showRomanization || picked != nil {
                    Text(item.rom).font(Face.ui(16, heavy: true)).foregroundStyle(Palette.muted)
                }
                playButton(item)
            }
            .padding(18)
            .frame(maxWidth: .infinity)
            .slab(radius: 26)
            VStack(spacing: 10) {
                ForEach(options, id: \.self) { o in option(o, answer: item.meaning) }
            }
            Spacer(minLength: 12)
            if let picked {
                Button(tr(picked == item.meaning ? "Correct! Continue" : "Continue")) {
                    if index + 1 < items.count {
                        index += 1
                        self.picked = nil
                        speech.speak(items[index].thai)
                    } else {
                        done = true
                    }
                }
                .buttonStyle(ChunkyStyle(fill: picked == item.meaning ? Palette.jade : Palette.indigo,
                                         shadow: picked == item.meaning ? Palette.jadeShadow : Palette.indigoShadow))
            }
        }
    }

    private func option(_ meaning: String, answer: String) -> some View {
        let isAnswer = meaning == answer
        let chosen = picked == meaning
        let fill: Color = picked == nil ? Palette.card : isAnswer ? Palette.jadeTint : chosen ? Palette.saffronTint : Palette.card
        let border: Color? = picked == nil ? nil : isAnswer ? Palette.jade : chosen ? Palette.saffron : nil
        return Button {
            guard picked == nil else { return }
            picked = meaning
            if isAnswer { right += 1 }
        } label: {
            Text(tr(meaning)).font(Face.ui(17, heavy: true)).foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity, minHeight: 52)
                .padding(.horizontal, 12)
                .slab(fill, radius: 16, depth: 3, border: border)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private var summary: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 12)
            Gecko().frame(width: 140)
            Text(tr("%ld / %ld", right, items.count)).font(Face.display(44)).foregroundStyle(Palette.ink)
            Text(trp("%ld words go into review", items.count)).font(Face.ui(16)).foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
            Spacer(minLength: 12)
            Button(tr("Done")) { finish(items.map(\.thai)) }
                .buttonStyle(ChunkyStyle())
        }
    }

    private func playButton(_ item: DeckItem) -> some View {
        Button { speech.speak(item.thai) } label: {
            Image(systemName: "play.fill").font(.system(size: 17, weight: .bold)).foregroundStyle(Palette.indigo)
                .frame(width: 50, height: 50)
                .background(Circle().fill(Palette.indigoTint))
                .background(Circle().fill(Color(hex: 0xC9CBF6)).offset(y: 4))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr("Play word"))
    }

    /// The right meaning and three others from the same deck, in a stable order for this item.
    private func choices(for item: DeckItem) -> [String] {
        var rng = SeededGenerator(seed: UInt64(abs(item.thai.hashValue % 100_000) + 1))
        let others = deck.items.filter { $0.meaning != item.meaning }.shuffled(using: &rng).prefix(3).map(\.meaning)
        return ([item.meaning] + others).shuffled(using: &rng)
    }
}

/// Price Ear: hear a price in Thai, pick the number. The first level is free.
struct PriceDrillView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var speech: Speech
    var close: () -> Void

    @State private var level: PriceDrill.Level = .ones
    @State private var questions: [PriceDrill.Question] = []
    @State private var index = 0
    @State private var picked: Int?
    @State private var right = 0
    @State private var askPaywall = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            FitScroll {
                VStack(spacing: 18) {
                    HStack(spacing: 14) {
                        RoundIconButton(systemName: "xmark", fill: Palette.nightCard, shadow: Palette.nightShadow, tint: Palette.lavender, label: "Close") { close() }
                        ChunkyBar(value: questions.isEmpty ? 0 : Double(index) / Double(questions.count), fill: Palette.saffron, track: Palette.nightLine)
                    }
                    levels
                    if index < questions.count {
                        question(questions[index])
                    } else if !questions.isEmpty {
                        summary
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
            .id("\(level.rawValue)-\(index)")
        }
        .onAppear { start(.ones) }
        .paywallGate($askPaywall, from: .price)
    }

    private var levels: some View {
        HStack(spacing: 8) {
            ForEach(PriceDrill.Level.allCases, id: \.self) { l in
                let locked = l != .ones && !store.hasAccess
                Button {
                    if locked { askPaywall = true } else { start(l) }
                } label: {
                    HStack(spacing: 4) {
                        if locked { Image(systemName: "lock.fill").font(.system(size: 9, weight: .bold)) }
                        Text(chip(l)).font(Face.ui(12, heavy: true)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(level == l ? Palette.ink : Palette.lavender)
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .background(Capsule().fill(level == l ? Palette.saffron : Palette.nightCard))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr(l.title))
                .accessibilityAddTraits(level == l ? .isSelected : [])
            }
        }
    }

    /// "1–10", "11–99", "100–999", "1,000+" in the app language's number format.
    private func chip(_ l: PriceDrill.Level) -> String {
        let style = IntegerFormatStyle<Int>.number.locale(Locale(identifier: L10n.language))
        let lo = l.range.lowerBound.formatted(style)
        return l == .thousands ? lo + "+" : lo + "–" + l.range.upperBound.formatted(style)
    }

    private func question(_ q: PriceDrill.Question) -> some View {
        VStack(spacing: 18) {
            Text(tr("How much?")).font(Face.display(28)).foregroundStyle(Palette.cream)
            Button { say(q.answer) } label: {
                Image(systemName: "speaker.wave.3.fill").font(.system(size: 38, weight: .bold)).foregroundStyle(Palette.ink)
                    .frame(width: 120, height: 120)
                    .background(Circle().fill(Palette.saffron))
                    .background(Circle().fill(Palette.saffronShadow).offset(y: 6))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("Play the price again"))
            if picked != nil {
                let w = ThaiNumber.baht(q.answer)
                VStack(spacing: 4) {
                    Text(w.thai).font(Face.thai(24, looped: model.progress.loopedFont)).foregroundStyle(Palette.cream)
                        .multilineTextAlignment(.center).minimumScaleFactor(0.6)
                    Text(w.rom).font(Face.ui(14, heavy: true)).foregroundStyle(Palette.lavender)
                        .multilineTextAlignment(.center)
                }
                .transition(.opacity)
            } else {
                Text(tr("Listen, then tap the price you heard.")).font(Face.ui(14)).foregroundStyle(Palette.lavender)
                    .multilineTextAlignment(.center)
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(q.options, id: \.self) { n in option(n, answer: q.answer) }
            }
            Spacer(minLength: 8)
            if let picked {
                Button(tr(picked == q.answer ? "Correct! Continue" : "Continue")) {
                    index += 1
                    self.picked = nil
                    if index < questions.count { say(questions[index].answer) }
                    else { model.progress.markPractised(Date()) }
                }
                .buttonStyle(ChunkyStyle(fill: picked == q.answer ? Palette.jade : Palette.indigo,
                                         shadow: picked == q.answer ? Palette.jadeShadow : Palette.indigoShadow))
            }
        }
    }

    private func option(_ n: Int, answer: Int) -> some View {
        let isAnswer = n == answer
        let chosen = picked == n
        let fill: Color = picked == nil ? Palette.nightCard : isAnswer ? Palette.jade : chosen ? Palette.coral : Palette.nightCard
        return Button {
            guard picked == nil else { return }
            withAnimation(.easeOut(duration: 0.2)) { picked = n }
            if isAnswer { right += 1 }
        } label: {
            Text("฿" + n.formatted()).font(Face.display(24)).foregroundStyle(Palette.cream)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(fill))
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.nightShadow).offset(y: 4))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr("%ld baht", n))
    }

    private var summary: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 12)
            Gecko(headphones: true).frame(width: 140)
            Text(tr("%ld / %ld", right, questions.count)).font(Face.display(44)).foregroundStyle(Palette.cream)
            Text(tr(right >= 8 ? "You can hear a price." : "Prices come fast. Try this level again.")).font(Face.ui(16))
                .foregroundStyle(Palette.lavender).multilineTextAlignment(.center)
            Spacer(minLength: 12)
            Button(tr("Again")) { start(level) }
                .buttonStyle(ChunkyStyle(fill: Palette.saffron, shadow: Palette.saffronShadow, text: Palette.ink))
            Button(tr("Done")) { close() }
                .buttonStyle(ChunkyStyle())
        }
    }

    private func start(_ l: PriceDrill.Level) {
        level = l
        Track.priceRound(l)
        questions = PriceDrill.questions(l, seed: UInt64(Date().timeIntervalSince1970))
        index = 0
        picked = nil
        right = 0
        if let first = questions.first { say(first.answer) }
    }

    private func say(_ n: Int) {
        speech.speak(ThaiNumber.baht(n).thai, speaker: n % 3)
    }
}
