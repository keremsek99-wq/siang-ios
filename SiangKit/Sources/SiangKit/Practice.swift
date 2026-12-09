import Foundation

// MARK: - Tone questions

public struct ToneQuestion: Identifiable, Hashable, Sendable {
    public var id: String { word.thai }
    public let word: Word
    public var answer: Tone { word.tone }
}

/// A small seeded generator so a test is the same on every run of the same day.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    public mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}

public enum ToneDrill {
    /// The free placement test: two words for each tone, shuffled.
    public static func placementTest(seed: UInt64 = 7) -> [ToneQuestion] {
        var rng = SeededGenerator(seed: seed)
        var picked: [Word] = []
        for tone in Tone.allCases {
            let pool = Lexicon.words(with: tone).shuffled(using: &rng)
            picked.append(contentsOf: pool.prefix(2))
        }
        return picked.shuffled(using: &rng).map { ToneQuestion(word: $0) }
    }

    /// A daily drill that leans on the tones the learner misses most.
    public static func daily(count: Int = 10, missed: [Tone: Int], seed: UInt64) -> [ToneQuestion] {
        var rng = SeededGenerator(seed: seed)
        let weights = Tone.allCases.map { (tone: $0, weight: 1 + (missed[$0] ?? 0)) }
        let total = weights.reduce(0) { $0 + $1.weight }
        var out: [Word] = []
        var used = Set<String>()
        var guardCount = 0
        while out.count < count && guardCount < 200 {
            guardCount += 1
            var roll = Int(rng.next() % UInt64(total))
            var tone = Tone.mid
            for item in weights {
                if roll < item.weight { tone = item.tone; break }
                roll -= item.weight
            }
            let pool = Lexicon.words(with: tone).filter { !used.contains($0.thai) }
            guard let word = pool.randomElement(using: &rng) else { continue }
            used.insert(word.thai)
            out.append(word)
        }
        return out.map { ToneQuestion(word: $0) }
    }

    /// A pair of words that differ mainly in tone, for the Today card.
    public static let featuredPair: (Word, Word) = (Lexicon.word("ใกล้")!, Lexicon.word("ไกล")!)
}

// MARK: - Spaced review

public struct ReviewCard: Identifiable, Hashable, Codable, Sendable {
    public var id: String { thai }
    public let thai: String
    public var due: Date
    /// Days until the next review after a correct answer.
    public var interval: Int
    public var streak: Int

    public init(thai: String, due: Date, interval: Int = 0, streak: Int = 0) {
        self.thai = thai
        self.due = due
        self.interval = interval
        self.streak = streak
    }
}

/// Two-button spaced review. "Again" brings the card back in 10 minutes; "Got it" grows the gap
/// through 1, 3, 7, 16, 35, 75 days.
public enum ReviewScheduler {
    public static let ladder = [1, 3, 7, 16, 35, 75]

    public static func again(_ card: ReviewCard, now: Date) -> ReviewCard {
        var c = card
        c.streak = 0
        c.interval = 0
        c.due = now.addingTimeInterval(10 * 60)
        return c
    }

    public static func gotIt(_ card: ReviewCard, now: Date) -> ReviewCard {
        var c = card
        let step = min(c.streak, ladder.count - 1)
        c.interval = ladder[step]
        c.streak += 1
        c.due = Calendar(identifier: .gregorian).date(byAdding: .day, value: c.interval, to: now) ?? now
        return c
    }

    public static func due(_ cards: [ReviewCard], now: Date) -> [ReviewCard] {
        cards.filter { $0.due <= now }.sorted { $0.due < $1.due }
    }
}

// MARK: - Streak

public enum Streak {
    /// Consecutive days, ending today or yesterday, on which the learner practised.
    public static func length(days: Set<String>, today: Date, calendar: Calendar = .init(identifier: .gregorian)) -> Int {
        var count = 0
        var day = today
        if !days.contains(key(day, calendar)) {
            guard let y = calendar.date(byAdding: .day, value: -1, to: day), days.contains(key(y, calendar)) else { return 0 }
            day = y
        }
        while days.contains(key(day, calendar)) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    public static func key(_ date: Date, _ calendar: Calendar = .init(identifier: .gregorian)) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
