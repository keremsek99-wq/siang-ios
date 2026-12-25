import SwiftUI
import SiangKit

/// The learner's progress, saved as JSON in Application Support after every change.
@MainActor
final class AppModel: ObservableObject {
    @Published var progress: LearnerProgress {
        didSet { save() }
    }
    /// The day the free (no subscription) tone drill was last used.
    private var freeDrillDay: String {
        get { UserDefaults.standard.string(forKey: "freeDrillDay") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "freeDrillDay"); objectWillChange.send() }
    }

    private let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("progress.json")
    }()

    init() {
        if let data = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode(LearnerProgress.self, from: data) {
            progress = saved
        } else {
            progress = LearnerProgress()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(progress) {
            try? data.write(to: url, options: .atomic)
        }
    }

    /// Set up before this launch: the install is older than the anonymous counts (1.2).
    var hadProgress: Bool { progress.onboarded || !progress.completedLessons.isEmpty }

    var streak: Int { Streak.length(days: progress.practiceDays, today: Date()) }

    var freeDrillAvailable: Bool { freeDrillDay != Streak.key(Date()) }

    func useFreeDrill() { freeDrillDay = Streak.key(Date()) }

    /// The four steps of Today's plan, ticked off per day.
    enum DailyStep: String, CaseIterable { case lesson, drill, review, scene }

    private var doneKeys: [String] {
        get { UserDefaults.standard.stringArray(forKey: "doneToday") ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: "doneToday"); objectWillChange.send() }
    }

    func isDone(_ step: DailyStep) -> Bool {
        doneKeys.contains(Streak.key(Date()) + ":" + step.rawValue)
    }

    func markDone(_ step: DailyStep) {
        let today = Streak.key(Date())
        var keys = doneKeys.filter { $0.hasPrefix(today) }
        let key = today + ":" + step.rawValue
        if !keys.contains(key) {
            keys.append(key)
            Track.practice(step)
        }
        doneKeys = keys
    }

    var dueCards: [ReviewCard] { ReviewScheduler.due(progress.cards, now: Date()) }

    func status(of letter: String) -> LetterTile.Status {
        if progress.learnedLetters.contains(letter) { return .done }
        if progress.currentLesson.letters.contains(letter) { return .current }
        return .locked
    }

    /// Mon...Sun of this week: practised, today, or neither.
    var week: [(label: String, practised: Bool, today: Bool)] {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        let today = Date()
        guard let start = cal.dateInterval(of: .weekOfYear, for: today)?.start else { return [] }
        // One-letter weekday names in the app's language; Calendar lists them from Sunday.
        var names = Calendar(identifier: .gregorian)
        names.locale = Locale(identifier: L10n.language)
        let symbols = names.veryShortStandaloneWeekdaySymbols
        return (0..<7).map { i in
            let d = cal.date(byAdding: .day, value: i, to: start) ?? today
            let label = symbols.count == 7 ? symbols[(i + 1) % 7] : ""
            return (label, progress.practiceDays.contains(Streak.key(d)), cal.isDate(d, inSameDayAs: today))
        }
    }
}
