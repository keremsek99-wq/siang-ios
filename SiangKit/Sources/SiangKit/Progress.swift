import Foundation

public enum Reason: String, Codable, CaseIterable, Sendable {
    case live, partner, travel

    /// English source text; `title` is the same in the app language.
    public var rawTitle: String {
        switch self {
        case .live: return "I live in Thailand"
        case .partner: return "My partner is Thai"
        case .travel: return "I travel here often"
        }
    }

    public var title: String { tr(rawTitle) }
}

/// Everything the app remembers about the learner. Saved as JSON on the device.
public struct LearnerProgress: Codable, Equatable, Sendable {
    public var onboarded = false
    public var reason: Reason?
    public var voice: Voice = .male
    public var dailyMinutes = 10
    public var reminderHour = 20
    public var showRomanization = true
    public var loopedFont = true

    public var placementScore: Int?
    public var placementByTone: [Tone: Int] = [:]
    /// Wrong answers per tone across drills; the daily drill leans on these.
    public var missedByTone: [Tone: Int] = [:]

    public var learnedLetters: [String] = []
    public var completedLessons: [Int] = []
    public var finishedScenes: [String] = []
    public var practiceDays: Set<String> = []
    public var cards: [ReviewCard] = []

    // Added in 1.2. Optional so progress saved by 1.0/1.1 still decodes.
    /// nil: never asked; false: said no; true: daily reminder on at `reminderHour`.
    public var reminderOn: Bool?
    /// When Siang asked for an App Store rating.
    public var reviewAsks: [Date]?

    public init() {}

    public var currentLesson: Lesson {
        Course.lessons.first { !completedLessons.contains($0.id) } ?? Course.lessons[Course.lessons.count - 1]
    }

    public func learned(in cls: ConsonantClass) -> Int {
        ThaiScript.consonants(in: cls).filter { learnedLetters.contains($0.letter) }.count
    }

    public mutating func markPractised(_ date: Date) {
        practiceDays.insert(Streak.key(date))
    }

    public mutating func record(tone: Tone, correct: Bool) {
        if !correct { missedByTone[tone, default: 0] += 1 }
        else if let n = missedByTone[tone], n > 0 { missedByTone[tone] = n - 1 }
    }

    /// Adds review cards for words not yet in the deck, due now.
    public mutating func addCards(_ words: [Word], now: Date) {
        let have = Set(cards.map(\.thai))
        for w in words where !have.contains(w.thai) {
            cards.append(ReviewCard(thai: w.thai, due: now))
        }
    }

    public mutating func complete(_ lesson: Lesson, now: Date) {
        if !completedLessons.contains(lesson.id) { completedLessons.append(lesson.id) }
        for l in lesson.letters where !learnedLetters.contains(l) { learnedLetters.append(l) }
        addCards(lesson.letters.flatMap { Lexicon.examples(for: $0) }, now: now)
        markPractised(now)
    }
}
