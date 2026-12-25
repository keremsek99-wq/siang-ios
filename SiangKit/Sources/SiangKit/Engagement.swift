import Foundation

/// When to ask for an App Store rating: after real progress, never on the first day, and rarely.
/// Apple shows the prompt at most three times a year anyway; this keeps Siang's asks to good moments.
public enum ReviewPrompt {
    public static let minimumGap: TimeInterval = 120 * 86_400

    public static func shouldAsk(_ p: LearnerProgress, now: Date) -> Bool {
        if let last = p.reviewAsks?.max(), now.timeIntervalSince(last) < minimumGap { return false }
        guard p.practiceDays.count >= 2 else { return false }
        return p.completedLessons.count >= 2 || p.finishedScenes.count >= 1 || p.cards.count >= 24
    }

    public static func recordAsk(_ p: inout LearnerProgress, now: Date) {
        p.reviewAsks = (p.reviewAsks ?? []) + [now]
    }
}

/// The daily reminder is a set of one-off notifications for the next days, so a day
/// that is already practised (or whose reminder time has passed) gets no nudge.
public enum ReminderPlan {
    public static func days(hour: Int, practisedToday: Bool, now: Date, count: Int = 7,
                            calendar: Calendar = .current) -> [DateComponents] {
        let today = calendar.startOfDay(for: now)
        let nowHour = calendar.component(.hour, from: now)
        let skipToday = practisedToday || nowHour >= hour
        return (0..<(count + 1)).compactMap { offset -> DateComponents? in
            if offset == 0 && skipToday { return nil }
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            var c = calendar.dateComponents([.year, .month, .day], from: day)
            c.hour = hour
            c.minute = 0
            return c
        }
        .prefix(count)
        .map { $0 }
    }

    /// Hours offered in Profile, cycled with each tap.
    public static let hours = [8, 12, 18, 20, 21]

    public static func next(after hour: Int) -> Int {
        let i = hours.firstIndex(of: hour) ?? hours.firstIndex(of: 20)!
        return hours[(i + 1) % hours.count]
    }
}
