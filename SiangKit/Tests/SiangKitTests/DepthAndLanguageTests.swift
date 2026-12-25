import XCTest
@testable import SiangKit

final class NumberTests: XCTestCase {
    func testThaiNumberWords() {
        let cases: [(Int, String)] = [
            (0, "ศูนย์"), (1, "หนึ่ง"), (10, "สิบ"), (11, "สิบเอ็ด"), (20, "ยี่สิบ"), (21, "ยี่สิบเอ็ด"),
            (35, "สามสิบห้า"), (101, "หนึ่งร้อยเอ็ด"), (120, "หนึ่งร้อยยี่สิบ"), (1_250, "หนึ่งพันสองร้อยห้าสิบ"),
            (20_000, "สองหมื่น"), (150_000, "หนึ่งแสนห้าหมื่น"), (1_000_000, "หนึ่งล้าน"),
            (2_500_021, "สองล้านห้าแสนยี่สิบเอ็ด"),
        ]
        for (n, thai) in cases {
            XCTAssertEqual(ThaiNumber.words(n).thai, thai, "\(n)")
        }
        XCTAssertEqual(ThaiNumber.words(21).rom, "yîi-sìp-èt")
        XCTAssertEqual(ThaiNumber.baht(120).thai, "หนึ่งร้อยยี่สิบบาท")
    }

    func testPriceDrillQuestions() {
        for level in PriceDrill.Level.allCases {
            let qs = PriceDrill.questions(level, seed: 42)
            XCTAssertEqual(qs.count, 10, "\(level)")
            for q in qs {
                XCTAssertEqual(Set(q.options).count, 4, "\(level) \(q.answer)")
                XCTAssertTrue(q.options.contains(q.answer))
                XCTAssertTrue(q.options.allSatisfy(level.range.contains), "\(level) \(q.options)")
            }
        }
    }
}

final class DeckTests: XCTestCase {
    func testDecksAreFullAndDistinct() {
        XCTAssertGreaterThanOrEqual(Decks.all.count, 12)
        XCTAssertGreaterThanOrEqual(Decks.itemCount, 280)
        XCTAssertEqual(Set(Decks.all.map(\.id)).count, Decks.all.count)
        var seen: [String: String] = [:]
        for deck in Decks.all {
            XCTAssertGreaterThanOrEqual(deck.items.count, 20, deck.id)
            for item in deck.items {
                XCTAssertNil(seen[item.thai], "\(item.thai) is in \(seen[item.thai] ?? "") and \(deck.id)")
                seen[item.thai] = deck.id
                XCTAssertFalse(item.rom.isEmpty || item.meaning.isEmpty, item.thai)
            }
        }
        XCTAssertTrue(Decks.all.contains { $0.free })
    }

    func testDeckItemsAgreeWithCourseWords() {
        for deck in Decks.all {
            for item in deck.items {
                if let w = Lexicon.word(item.thai) {
                    XCTAssertEqual(w.meaning, item.meaning, "\(item.thai) means \(w.meaning) in the course")
                    XCTAssertEqual(w.rom, item.rom, "\(item.thai) romanization")
                }
            }
        }
    }

    func testStudyItemFindsBothKinds() {
        XCTAssertNotNil(StudyItem.find("ไก่")?.word)
        XCTAssertEqual(StudyItem.find("ขอบคุณ")?.meaning, "thank you")
        XCTAssertNil(StudyItem.find("ขอบคุณ")?.word)
        var p = LearnerProgress()
        let deck = Decks.all[0]
        p.addCards(thai: deck.items.prefix(5).map(\.thai), now: Date())
        XCTAssertEqual(p.learned(in: deck), 5)
    }

    func testScenesHaveDistinctIds() {
        XCTAssertGreaterThanOrEqual(Scenes.all.count, 12)
        XCTAssertEqual(Set(Scenes.all.map(\.id)).count, Scenes.all.count)
        for scene in Scenes.all {
            XCTAssertTrue(scene.replies.contains { $0.fits }, scene.id)
            XCTAssertTrue(scene.replies.contains { !$0.fits && $0.hint != nil }, scene.id)
        }
    }
}

final class LanguageTests: XCTestCase {
    override func tearDown() { L10n.set("en") }

    func testMatchingPreferredLanguages() {
        XCTAssertEqual(L10n.match("de-AT"), "de")
        XCTAssertEqual(L10n.match("zh-Hans-SG"), "zh-Hans")
        XCTAssertNil(L10n.match("zh-Hant-TW"))
        XCTAssertNil(L10n.match("tr"))
        L10n.use(preferred: ["tr", "ru-RU", "en"])
        XCTAssertEqual(L10n.language, "ru")
    }

    func testPluralCategories() {
        XCTAssertEqual(L10n.category(1, language: "ru"), "one")
        XCTAssertEqual(L10n.category(3, language: "ru"), "few")
        XCTAssertEqual(L10n.category(11, language: "ru"), "many")
        XCTAssertEqual(L10n.category(21, language: "ru"), "one")
        XCTAssertEqual(L10n.category(0, language: "fr"), "one")
        XCTAssertEqual(L10n.category(1, language: "ja"), "other")
        XCTAssertEqual(L10n.category(1, language: "en"), "one")
    }

    func testEnglishPlurals() {
        L10n.set("en")
        XCTAssertEqual(trp("%ld days", 1), "1 day")
        XCTAssertEqual(trp("%ld days", 4), "4 days")
    }

    /// Every content string has a translation in every language, with the same placeholders.
    func testEveryLanguageCoversTheContent() {
        L10n.set("en")
        let content = ContentText.all
        XCTAssertGreaterThan(content.count, 500)
        for lang in L10n.supported where lang != "en" {
            let table = L10n.load(lang)
            XCTAssertFalse(table.isEmpty, "\(lang) table is missing")
            let missing = content.filter { table[$0] == nil }.sorted()
            XCTAssertTrue(missing.isEmpty, "\(lang) misses \(missing.count): \(missing.prefix(15))")
            for (key, value) in table {
                let base = key.components(separatedBy: "#")[0]
                XCTAssertEqual(placeholders(base), placeholders(value), "\(lang): \(key) → \(value)")
            }
        }
    }

    func testTranslatedLookups() {
        L10n.set("de")
        XCTAssertNotEqual(tr("thank you"), "thank you")
        XCTAssertNotEqual(Tone.rising.title, "Rising")
        L10n.set("en")
        XCTAssertEqual(Tone.rising.title, "Rising")
    }

    private func placeholders(_ s: String) -> [String] {
        let re = try! NSRegularExpression(pattern: "%(?:\\d+\\$)?(?:ld|d|@|%)")
        return re.matches(in: s, range: NSRange(s.startIndex..., in: s)).map {
            String(s[Range($0.range, in: s)!]).replacingOccurrences(of: "\\d+\\$", with: "", options: .regularExpression)
        }.sorted()
    }
}
