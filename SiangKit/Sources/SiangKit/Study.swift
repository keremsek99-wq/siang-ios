import Foundation

/// Anything that can sit in review: a one-syllable course word (with its tone rule) or a deck item.
public struct StudyItem: Hashable, Sendable {
    public let thai: String
    public let rom: String
    public let meaning: String
    /// Set for course words: the tone and the rule that gives it.
    public let word: Word?

    public static func find(_ thai: String) -> StudyItem? {
        if let w = Lexicon.word(thai) { return StudyItem(thai: w.thai, rom: w.rom, meaning: w.meaning, word: w) }
        if let d = Decks.item(thai) { return StudyItem(thai: d.thai, rom: d.rom, meaning: d.meaning, word: nil) }
        return nil
    }
}

public extension LearnerProgress {
    /// Adds review cards for deck items not yet in review, due now.
    mutating func addCards(thai items: [String], now: Date) {
        let have = Set(cards.map(\.thai))
        for t in items where !have.contains(t) {
            cards.append(ReviewCard(thai: t, due: now))
        }
    }

    /// How many items of a deck are already in review.
    func learned(in deck: Deck) -> Int {
        let have = Set(cards.map(\.thai))
        return deck.items.filter { have.contains($0.thai) }.count
    }
}
