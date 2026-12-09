import Foundation

/// The first-run tone introduction: hear the five tones first, then tell apart pairs of words
/// that differ only in tone. Replaces a blind tone test, which a beginner can only guess at.
public enum ToneIntro {
    /// One example per tone, in `Tone.allCases` order: mid, low, falling, high, rising.
    public static let examples: [Word] = ["มา", "ไก่", "แม่", "ม้า", "หมา"].compactMap(Lexicon.word)

    public static func example(for tone: Tone) -> Word? {
        examples.first { $0.tone == tone }
    }

    public struct Pair: Identifiable, Hashable, Sendable {
        public var id: String { a.thai + b.thai }
        public let a: Word
        public let b: Word
        /// The word that is played; the learner picks it out of the two.
        public let answerIsA: Bool
        public var answer: Word { answerIsA ? a : b }
    }

    /// Word pairs that change meaning only by tone (or nearly so).
    public static let pairs: [Pair] = {
        let raw: [(String, String, Bool)] = [
            ("มา", "หมา", false), ("ม้า", "หมา", true), ("ไม่", "ไม้", false),
            ("ใกล้", "ไกล", true), ("ข้าว", "ข่าว", false), ("ไหม", "ไม่", true),
        ]
        var out: [Pair] = []
        for (a, b, first) in raw {
            if let wa = Lexicon.word(a), let wb = Lexicon.word(b) {
                out.append(Pair(a: wa, b: wb, answerIsA: first))
            }
        }
        return out
    }()
}

/// The short check at the end of a letter lesson: hear a letter's name, pick the letter.
public struct LetterQuestion: Identifiable, Hashable, Sendable {
    public var id: String { letter }
    public let letter: String
    public let options: [String]
    public var answer: Int { options.firstIndex(of: letter) ?? 0 }
}

public enum LetterCheck {
    /// One question per letter in the lesson, three options each. Distractors come from the same
    /// lesson first, then from letters taught earlier, so a learner is never shown a letter they have not met.
    public static func questions(for lesson: Lesson) -> [LetterQuestion] {
        guard lesson.kind == .letters, !lesson.letters.isEmpty else { return [] }
        let order = Course.letterOrder
        let start = order.firstIndex(of: lesson.letters[0]) ?? 0
        let earlier = Array(order[..<start].reversed())
        var rng = SeededGenerator(seed: UInt64(lesson.id) &* 2654435761)
        return lesson.letters.map { letter in
            var pool = lesson.letters.filter { $0 != letter }.shuffled(using: &rng)
            pool += earlier.filter { !pool.contains($0) }
            let options = ([letter] + pool.prefix(2)).shuffled(using: &rng)
            return LetterQuestion(letter: letter, options: options)
        }
    }
}
