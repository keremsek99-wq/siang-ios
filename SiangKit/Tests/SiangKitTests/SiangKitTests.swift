import XCTest
@testable import SiangKit

final class ScriptTests: XCTestCase {
    func testFortyFourConsonantsInThreeClasses() {
        XCTAssertEqual(ThaiScript.consonants.count, 44)
        XCTAssertEqual(ThaiScript.consonants(in: .mid).count, 9)
        XCTAssertEqual(ThaiScript.consonants(in: .high).count, 11)
        XCTAssertEqual(ThaiScript.consonants(in: .low).count, 24)
        XCTAssertEqual(Set(ThaiScript.consonants.map(\.letter)).count, 44)
    }

    func testCourseTeachesEveryConsonantOnce() {
        let order = Course.letterOrder
        XCTAssertEqual(order.count, 44)
        XCTAssertEqual(Set(order), Set(ThaiScript.consonants.map(\.letter)))
        XCTAssertEqual(Course.lessons.count, 24)
        XCTAssertEqual(Course.lessons.map(\.id), Array(1...24))
    }

    func testLessonLettersBelongToTheNamedClass() {
        for lesson in Course.lessons where lesson.kind == .letters {
            let classes = Set(lesson.letters.compactMap { ThaiScript.consonant($0)?.cls })
            XCTAssertEqual(classes.count, 1, "Lesson \(lesson.id) mixes classes")
        }
    }
}

final class ToneRuleTests: XCTestCase {
    func testEveryWordMatchesTheRules() {
        for word in Lexicon.words {
            XCTAssertEqual(ToneRules.tone(of: word.shape), word.tone, "\(word.thai) \(word.rom)")
        }
    }

    func testWordKeyMatchesItsClass() {
        for word in Lexicon.words where !word.hasLeadingH {
            XCTAssertEqual(ThaiScript.consonant(word.key)?.cls, word.shape.cls, word.thai)
        }
    }

    func testRomanizationToneMarksAgreeWithTone() {
        for word in Lexicon.words {
            let r = word.rom
            switch word.tone {
            case .mid: XCTAssertFalse(r.contains(where: { "àèìòùâêîôûáéíóúǎěǐǒǔ".contains($0) }), word.thai)
            case .low: XCTAssertTrue(r.contains(where: { "àèìòù".contains($0) }), word.thai)
            case .falling: XCTAssertTrue(r.contains(where: { "âêîôû".contains($0) }), word.thai)
            case .high: XCTAssertTrue(r.contains(where: { "áéíóú".contains($0) }), word.thai)
            case .rising: XCTAssertTrue(r.contains(where: { "ǎěǐǒǔ".contains($0) }), word.thai)
            }
        }
    }

    func testLeadingHWordsAreHighClass() {
        let lead = Lexicon.words.filter(\.hasLeadingH)
        XCTAssertEqual(lead.count, 5)
        XCTAssertTrue(lead.allSatisfy { $0.shape.cls == .high })
    }

    func testExplain() {
        let s = SyllableShape(.high, live: true, long: false)
        XCTAssertEqual(ToneRules.explain(s), "High class, live, no mark → rising")
    }
}

final class PracticeTests: XCTestCase {
    func testPlacementTestHasTwoOfEachTone() {
        let test = ToneDrill.placementTest()
        XCTAssertEqual(test.count, 10)
        for tone in Tone.allCases {
            XCTAssertEqual(test.filter { $0.answer == tone }.count, 2, tone.rawValue)
        }
        XCTAssertEqual(Set(test.map(\.word.thai)).count, 10)
    }

    func testDailyDrillHasNoRepeats() {
        let drill = ToneDrill.daily(count: 10, missed: [.falling: 5], seed: 42)
        XCTAssertEqual(drill.count, 10)
        XCTAssertEqual(Set(drill.map(\.word.thai)).count, 10)
    }

    func testSchedulerLadder() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var card = ReviewCard(thai: "ไม่", due: now)
        card = ReviewScheduler.gotIt(card, now: now)
        XCTAssertEqual(card.interval, 1)
        card = ReviewScheduler.gotIt(card, now: now)
        XCTAssertEqual(card.interval, 3)
        card = ReviewScheduler.again(card, now: now)
        XCTAssertEqual(card.streak, 0)
        XCTAssertEqual(card.due, now.addingTimeInterval(600))
    }

    func testStreak() {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 12))!
        let days: Set<String> = ["2026-12-07", "2026-12-08", "2026-12-09"]
        XCTAssertEqual(Streak.length(days: days, today: today), 3)
        XCTAssertEqual(Streak.length(days: ["2026-12-07", "2026-12-08"], today: today), 2)
        XCTAssertEqual(Streak.length(days: ["2026-12-06"], today: today), 0)
    }

    func testCompletingALessonAddsLettersAndCards() {
        var p = LearnerProgress()
        let now = Date()
        p.complete(Course.lesson(10)!, now: now)
        XCTAssertEqual(p.learned(in: .high), 4)
        XCTAssertFalse(p.cards.isEmpty)
        XCTAssertEqual(p.currentLesson.id, 1)
    }

    func testScenesUseTheLearnersParticle() {
        let line = Scenes.scene("family")!.replies[0].line.spoken(by: .female)
        XCTAssertEqual(line.thai, "กินแล้วค่ะ")
        XCTAssertEqual(line.rom, "gin láew khâ")
        for scene in Scenes.all {
            XCTAssertFalse(scene.opener.thai.contains("{p}"), scene.id)
            XCTAssertTrue(scene.replies.contains { $0.fits })
            XCTAssertTrue(scene.replies.contains { !$0.fits })
        }
    }
}

final class ConceptTests: XCTestCase {
    func testEveryConceptLessonHasContent() {
        for lesson in Course.lessons where lesson.kind == .concept {
            guard let c = Concepts.lesson(lesson.id) else { return XCTFail("lesson \(lesson.id) has no content") }
            XCTAssertGreaterThanOrEqual(c.steps.count, 2, "lesson \(lesson.id)")
            XCTAssertGreaterThanOrEqual(c.checks.count, 4, "lesson \(lesson.id)")
        }
        XCTAssertEqual(Concepts.all.count, Course.lessons.filter { $0.kind == .concept }.count)
    }

    func testEveryStepWordIsInTheLexicon() {
        for lesson in Concepts.all {
            for step in lesson.steps {
                XCTAssertEqual(step.words.count, step.wordKeys.count, "lesson \(lesson.id): \(step.wordKeys)")
                XCTAssertFalse(step.words.isEmpty && step.phrases.isEmpty, "lesson \(lesson.id) \(step.title)")
            }
        }
    }

    func testChecksHaveOneRightAnswer() {
        for lesson in Concepts.all {
            for check in lesson.checks {
                XCTAssertTrue(check.options.indices.contains(check.answer), check.thai)
                XCTAssertEqual(Set(check.options).count, check.options.count, check.thai)
                XCTAssertGreaterThanOrEqual(check.options.count, 2, check.thai)
                if check.kind == .tone {
                    XCTAssertEqual(check.tones[check.answer], Lexicon.word(check.thai)?.tone, check.thai)
                }
                if check.kind == .sound {
                    XCTAssertEqual(check.options[check.answer], check.rom, check.thai)
                    XCTAssertEqual(check.options.count, 3, check.thai)
                }
            }
        }
    }

    func testLeadingOWordsAreMiddleClassAndKeptOutOfLetterLessons() {
        let lead = Lexicon.words.filter(\.hasLeadingO)
        XCTAssertEqual(Set(lead.map(\.thai)), ["อยาก", "อยู่"])
        XCTAssertTrue(lead.allSatisfy { $0.shape.cls == .mid })
        XCTAssertFalse(Lexicon.examples(for: "อ").contains { $0.hasLeadingO })
    }
}

final class OnrampTests: XCTestCase {
    func testToneIntroHasOneExamplePerTone() {
        XCTAssertEqual(ToneIntro.examples.map(\.tone), Tone.allCases)
    }

    func testToneIntroPairsDifferInTone() {
        XCTAssertEqual(ToneIntro.pairs.count, 6)
        for p in ToneIntro.pairs {
            XCTAssertNotEqual(p.a.tone, p.b.tone, p.id)
        }
    }

    func testLetterCheckCoversEveryLetterLesson() {
        for lesson in Course.lessons where lesson.kind == .letters {
            let qs = LetterCheck.questions(for: lesson)
            XCTAssertEqual(qs.map(\.letter), lesson.letters, "lesson \(lesson.id)")
            let taught = Set(Course.letterOrder.prefix(through: Course.letterOrder.firstIndex(of: lesson.letters.last!)!))
            for q in qs {
                XCTAssertEqual(q.options.count, 3, "lesson \(lesson.id)")
                XCTAssertEqual(Set(q.options).count, 3, "lesson \(lesson.id)")
                XCTAssertEqual(q.options[q.answer], q.letter)
                XCTAssertTrue(q.options.allSatisfy(taught.contains), "lesson \(lesson.id) shows an unseen letter")
            }
        }
    }
}
