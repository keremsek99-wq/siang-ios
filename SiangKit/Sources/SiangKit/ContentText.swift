import Foundation

/// Every English content string the app shows, gathered from the course data, so tests can check
/// that each language table covers all of it. UI strings are checked by scripts/check_l10n.py.
public enum ContentText {
    public static var all: Set<String> {
        var s = Set<String>()
        s.formUnion(Lexicon.words.map(\.meaning))
        s.formUnion(ThaiScript.consonants.map(\.meaning))
        s.formUnion(Course.lessons.map(\.title))
        for lesson in Concepts.all {
            for step in lesson.steps {
                s.insert(step.title)
                s.formUnion(step.phrases.map(\.meaning))
            }
            for check in lesson.checks where check.kind == .meaning || check.kind == .liveDead {
                s.formUnion(check.options)
            }
        }
        for scene in Scenes.all {
            s.insert(scene.title)
            s.insert(scene.setting)
            s.insert(scene.opener.english)
            for reply in scene.replies {
                s.insert(reply.line.english)
                if let r = reply.response { s.insert(r.english) }
                if let h = reply.hint { s.insert(h) }
            }
        }
        s.formUnion(Reason.allCases.map(\.rawTitle))
        s.formUnion(Tone.allCases.map { $0.rawValue.capitalized })
        s.formUnion(["Middle class", "High class", "Low class",
                     "Which tone?", "Which sound?", "Live or dead?", "What does it say?",
                     "live, no mark", "dead, long vowel", "dead, short vowel", "dead, no mark"])
        s.formUnion(Decks.all.flatMap { [$0.title, $0.subtitle] + $0.items.map(\.meaning) })
        s.formUnion(PriceDrill.Level.allCases.map(\.title))
        return s.filter { $0.range(of: "[A-Za-z]", options: .regularExpression) != nil }
    }
}
