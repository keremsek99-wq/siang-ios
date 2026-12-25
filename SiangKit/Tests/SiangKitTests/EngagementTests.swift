import XCTest
@testable import SiangKit

final class EngagementTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()

    private func date(_ day: Int, _ hour: Int) -> Date {
        cal.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour))!
    }

    func testNoRatingAskOnTheFirstDay() {
        var p = LearnerProgress()
        p.completedLessons = [1, 2, 3]
        p.practiceDays = ["2027-01-05"]
        XCTAssertFalse(ReviewPrompt.shouldAsk(p, now: date(5, 12)))
    }

    func testRatingAskAfterProgressThenNotAgainSoon() {
        var p = LearnerProgress()
        p.completedLessons = [1, 2]
        p.practiceDays = ["2027-01-04", "2027-01-05"]
        let now = date(5, 12)
        XCTAssertTrue(ReviewPrompt.shouldAsk(p, now: now))
        ReviewPrompt.recordAsk(&p, now: now)
        XCTAssertFalse(ReviewPrompt.shouldAsk(p, now: date(20, 12)))
        XCTAssertTrue(ReviewPrompt.shouldAsk(p, now: now.addingTimeInterval(ReviewPrompt.minimumGap + 60)))
    }

    func testOldProgressWithoutNewFieldsStillDecodes() throws {
        let json = #"{"onboarded":true,"voice":"male","dailyMinutes":10,"reminderHour":20,"showRomanization":true,"loopedFont":true,"placementByTone":[],"missedByTone":[],"learnedLetters":["ก"],"completedLessons":[1],"finishedScenes":[],"practiceDays":["2026-12-20"],"cards":[]}"#
        let p = try JSONDecoder().decode(LearnerProgress.self, from: Data(json.utf8))
        XCTAssertNil(p.reminderOn)
        XCTAssertNil(p.reviewAsks)
        XCTAssertEqual(p.completedLessons, [1])
    }

    func testReminderSkipsTodayOncePractised() {
        let days = ReminderPlan.days(hour: 20, practisedToday: true, now: date(5, 9), calendar: cal)
        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(days.first?.day, 6)
        XCTAssertEqual(days.first?.hour, 20)
    }

    func testReminderKeepsTodayBeforeTheHour() {
        let days = ReminderPlan.days(hour: 20, practisedToday: false, now: date(5, 9), calendar: cal)
        XCTAssertEqual(days.first?.day, 5)
        XCTAssertEqual(days.count, 7)
    }

    func testReminderSkipsTodayAfterTheHour() {
        let days = ReminderPlan.days(hour: 8, practisedToday: false, now: date(5, 9), calendar: cal)
        XCTAssertEqual(days.first?.day, 6)
    }

    func testReminderHoursCycle() {
        XCTAssertEqual(ReminderPlan.next(after: 21), 8)
        XCTAssertEqual(ReminderPlan.next(after: 20), 21)
        XCTAssertEqual(ReminderPlan.next(after: 7), 21)
    }
}
