import Foundation
import UserNotifications
import Combine

/// Daily check-in reminder + shot-day reminder.
@MainActor
final class ReminderManager: ObservableObject {
    static let shared = ReminderManager()
    @Published var enabled: Bool { didSet { UserDefaults.standard.set(enabled, forKey: "reminder.on"); reschedule() } }
    @Published var hour: Int { didSet { UserDefaults.standard.set(hour, forKey: "reminder.hour"); reschedule() } }
    @Published var minute: Int { didSet { UserDefaults.standard.set(minute, forKey: "reminder.minute"); reschedule() } }

    private let messages = [
        "Protein and water check: how are you doing today? 💧",
        "Log today's weight and side effects in 10 seconds.",
        "Small daily logs = a clear report for your doctor 📋",
        "Did you hit your protein goal today? 🍳",
    ]

    private init() {
        let d = UserDefaults.standard
        enabled = d.bool(forKey: "reminder.on")
        hour = d.object(forKey: "reminder.hour") as? Int ?? 20
        minute = d.object(forKey: "reminder.minute") as? Int ?? 0
    }

    func requestAndEnable() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            Task { @MainActor in self.enabled = granted }
        }
    }

    var timeText: String { String(format: "%02d:%02d", hour, minute) }

    func reschedule() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (1...7).map { "bedtime.\($0)" })
        guard enabled else { return }
        for weekday in 1...7 {
            let content = UNMutableNotificationContent()
            content.title = AppConfig.displayName
            content.body = L(messages[weekday % messages.count])
            content.sound = .default
            var c = DateComponents(); c.weekday = weekday; c.hour = hour; c.minute = minute
            center.add(UNNotificationRequest(identifier: "bedtime.\(weekday)", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: true)))
        }
        // Shot day: morning of the next dose (weekly meds only).
        center.removePendingNotificationRequests(withIdentifiers: ["shot.next"])
        let store = Store.shared
        guard !store.profile.medication.isDaily else { return }
        let content = UNMutableNotificationContent()
        content.title = L("Shot day 💉")
        content.body = String(format: L("Time for your %@ dose. Suggested site: %@."), fmtDose(store.profile.dose), store.suggestedSite.title)
        content.sound = .default
        var c = Calendar.current.dateComponents([.year, .month, .day], from: store.nextShotDate); c.hour = 9
        center.add(UNNotificationRequest(identifier: "shot.next", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false)))
    }
}
