import Foundation
import UserNotifications
import SiangKit

/// A short nudge at the learner's chosen hour, only on days they have not practised yet.
/// Scheduled as one-off notifications for the next 7 days and refreshed whenever the app goes to the background.
enum DailyReminder {
    private static let prefix = "siang.daily."

    /// Asks for permission. Returns false if the learner said no in the system prompt.
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true
    }

    static func refresh(_ progress: LearnerProgress, now: Date = Date()) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        guard progress.reminderOn == true else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let practisedToday = progress.practiceDays.contains(Streak.key(now))
        let days = ReminderPlan.days(hour: progress.reminderHour, practisedToday: practisedToday, now: now)
        for (i, components) in days.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = "Siang"
            content.body = tr(i % 2 == 0 ? "%ld minutes of Thai today keeps the tones fresh." : "Your Thai review is waiting: %ld minutes.",
                              progress.dailyMinutes)
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: prefix + String(i), content: content, trigger: trigger))
        }
    }
}
