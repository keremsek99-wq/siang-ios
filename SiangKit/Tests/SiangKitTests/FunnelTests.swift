import XCTest
@testable import SiangKit

final class FunnelTests: XCTestCase {
    private let ctx = FunnelContext(version: "1.2.0", region: "TH", lang: "de", env: "appstore", day: "2026-12-25")

    private func on(_ day: String) -> FunnelContext {
        var c = ctx
        c.day = day
        return c
    }

    func testOncePerInstallCountsArePeopleNotTimes() {
        var book = FunnelBook()
        XCTAssertTrue(book.add(FunnelEvents.lessonDone(3), context: ctx))
        XCTAssertFalse(book.add(FunnelEvents.lessonDone(3), context: on("2026-12-26")))
        XCTAssertTrue(book.add(FunnelEvents.practice(.lesson), context: ctx))
        XCTAssertTrue(book.add(FunnelEvents.practice(.lesson), context: ctx))
        let practice = book.state.pending.first { $0.key.name == "practice" }
        XCTAssertEqual(practice?.value, 2, "the same bucket adds up")
        XCTAssertEqual(book.pendingKeys, 2)
    }

    func testFirstOpenAndDaysSinceInstall() {
        var book = FunnelBook()
        book.noteOpen(context: ctx, hadProgress: false)
        book.noteOpen(context: ctx, hadProgress: false)
        book.noteOpen(context: on("2026-12-28"), hadProgress: true)
        let names = book.state.pending.keys.map { "\($0.name):\($0.detail)" }.sorted()
        XCTAssertEqual(names, ["app_open:d0", "app_open:d3", "first_launch:"])
        XCTAssertEqual(book.state.installDay, "2026-12-25")
    }

    func testLearnersFromBeforeTheCountsOpenAsUpgrade() {
        var book = FunnelBook()
        book.noteOpen(context: ctx, hadProgress: true)
        XCTAssertEqual(book.state.pending.keys.map(\.detail), ["upgrade"])
        XCTAssertFalse(book.state.pending.keys.contains { $0.name == "first_launch" })
    }

    func testBatchesGoOldestFirstAndSettleKeepsLaterCounts() {
        var book = FunnelBook()
        for day in 1...25 {
            book.add(FunnelEvents.mirrorTry(), context: on(String(format: "2026-12-%02d", day)))
        }
        let batch = book.nextBatch()
        XCTAssertEqual(batch.count, FunnelBook.batchSize)
        XCTAssertEqual(batch.first?.key.day, "2026-12-01")
        book.add(FunnelEvents.mirrorTry(), context: on("2026-12-01"))
        book.settle(batch)
        XCTAssertEqual(book.pendingKeys, 6, "5 days not sent, plus the count added while sending")
    }

    func testOfflineQueueIsBounded() {
        var book = FunnelBook()
        for i in 0..<(FunnelBook.maxKeys + 50) {
            book.add(FunnelEvent(name: "mirror_try", n: 1), context: on(FunnelBook.utcDay(Date(timeIntervalSince1970: Double(i) * 86_400))))
        }
        XCTAssertEqual(book.pendingKeys, FunnelBook.maxKeys)
    }

    func testBodyCarriesOnlyTheDimensions() throws {
        var book = FunnelBook()
        book.add(FunnelEvents.lessonDone(5), context: ctx)
        let data = try XCTUnwrap(FunnelBook.body(batch: book.nextBatch()))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["app"] as? String, "siang")
        let event = try XCTUnwrap((json["events"] as? [[String: Any]])?.first)
        XCTAssertEqual(Set(event.keys), ["name", "version", "region", "lang", "env", "day", "n", "level"])
        XCTAssertEqual(event["level"] as? Int, 5)
    }

    func testRegionLanguageAndIds() {
        XCTAssertEqual(FunnelBook.region("TH"), "TH")
        XCTAssertEqual(FunnelBook.region("th"), "ZZ")
        XCTAssertEqual(FunnelBook.region(nil), "ZZ")
        XCTAssertEqual(FunnelBook.language("zh-Hans"), "zh")
        XCTAssertEqual(FunnelBook.language("en_US"), "en")
        XCTAssertEqual(FunnelBook.language("Deutsch"), "und")
        XCTAssertEqual(FunnelBook.clean("Seven Eleven!"), "seven_eleven_")
        XCTAssertEqual(FunnelBook.clean("7eleven"), "x7eleven")
        XCTAssertEqual(FunnelBook.pair("trial", "yearly"), "trial:yearly")
    }

    /// Every count the app can make fits funnel-worker/events.json, so the worker keeps it.
    func testEveryCountFitsTheWorkersAllowList() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("funnel-worker/events.json"))
        let catalog = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let patterns = try XCTUnwrap(catalog["patterns"] as? [String: String])
        let apps = try XCTUnwrap(catalog["apps"] as? [String: Any])
        let rules = try XCTUnwrap(apps[FunnelBook.app] as? [String: [String: Any]])

        var events: [FunnelEvent] = [
            FunnelEvent(name: "first_launch"), FunnelEvents.mirrorTry(), FunnelEvents.ratingPrompt(),
        ]
        events += (0...40).map { FunnelEvent(name: "app_open", detail: FunnelBook.sinceInstall($0)) }
        events.append(FunnelEvent(name: "app_open", detail: "upgrade"))
        events += FunnelEvents.OnboardingStep.allCases.map(FunnelEvents.onboarding)
        events += (0...40).map { FunnelEvents.placement(score: $0) }
        events += FunnelEvents.PaywallSource.allCases.map(FunnelEvents.paywallShown)
        for step in FunnelEvents.PurchaseStep.allCases {
            for plan in ["yearly", "monthly", "lifetime"] { events.append(FunnelEvents.purchase(step, plan: plan)) }
        }
        events += FunnelEvents.RestoreResult.allCases.map(FunnelEvents.restore)
        events += Course.lessons.map { FunnelEvents.lessonDone($0.id) }
        events += FunnelEvents.PracticeStep.allCases.map(FunnelEvents.practice)
        events += Scenes.all.map { FunnelEvents.sceneDone($0.id) }
        events += Decks.all.map { FunnelEvents.deckOpened($0.id) }
        events += PriceDrill.Level.allCases.map(FunnelEvents.priceRound)
        events += FunnelEvents.ReminderChoice.allCases.map(FunnelEvents.reminder)

        for event in events {
            let label = "\(event.name) level=\(event.level) detail=\(event.detail)"
            let rule = try XCTUnwrap(rules[event.name], "not in events.json: \(label)")
            if let range = rule["level"] as? [Int] {
                XCTAssertTrue(range[0] <= event.level && event.level <= range[1], label)
            } else {
                XCTAssertEqual(event.level, 0, label)
            }
            let detailRule = rule["detail"]
            if let list = detailRule as? [String] {
                XCTAssertTrue(list.contains(event.detail), label)
            } else if let pattern = detailRule as? String {
                let source = try XCTUnwrap(patterns[pattern], label)
                XCTAssertNotNil(event.detail.range(of: source, options: .regularExpression), label)
            } else {
                XCTAssertEqual(event.detail, "", label)
            }
            XCTAssertTrue((1...1000).contains(event.n), label)
        }
        // Each id-based count names a real scene or deck, and different ones stay different.
        XCTAssertEqual(Set(Scenes.all.map { FunnelEvents.sceneDone($0.id).detail }).count, Scenes.all.count)
        XCTAssertEqual(Set(Decks.all.map { FunnelEvents.deckOpened($0.id).detail }).count, Decks.all.count)
    }
}
