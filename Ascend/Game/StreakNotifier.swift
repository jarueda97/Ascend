import Foundation
import UserNotifications

/// Streak-aware daily reminders (local notifications — no server). Schedules the
/// next week of evening nudges whose copy escalates the longer you've been away,
/// and skips today once you've cleared it. Reschedule on app launch and after each
/// completed day so the streak count + tone stay current.
enum StreakNotifier {
    private static let reminderHour = 18          // 6 PM local
    private static let horizon = 7                // schedule a week ahead
    private static let idPrefix = "ascend.reminder."

    /// Reschedule all reminders from current state. Safe to call often.
    static func refresh(streak: Int, completedToday: Bool) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized ||
                  settings.authorizationStatus == .provisional else { return }

            let ids = (0..<horizon).map { idPrefix + String($0) }
            center.removePendingNotificationRequests(withIdentifiers: ids)

            let cal = Calendar.current
            let now = Date()
            for offset in 0..<horizon {
                if offset == 0 && completedToday { continue }   // don't nag after today's done
                guard let day = cal.date(byAdding: .day, value: offset, to: now) else { continue }
                var comps = cal.dateComponents([.year, .month, .day], from: day)
                comps.hour = reminderHour
                comps.minute = 0
                guard let fire = cal.date(from: comps), fire > now else { continue }

                let trigger = UNCalendarNotificationTrigger(
                    dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire),
                    repeats: false)
                let req = UNNotificationRequest(identifier: idPrefix + String(offset),
                                                content: content(streak: streak, daysAhead: offset),
                                                trigger: trigger)
                center.add(req)
            }
        }
    }

    /// Clear everything (e.g., on reset).
    static func cancelAll() {
        let ids = (0..<horizon).map { idPrefix + String($0) }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    private static func content(streak: Int, daysAhead: Int) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.sound = .default
        if daysAhead >= 3 {
            c.title = String(localized: "El muro se está cayendo")
            c.body = String(localized: "Tus sobrevivientes te esperan. Vuelve a la campaña hoy.")
        } else if daysAhead >= 2 {
            c.title = String(localized: "Tu racha está en riesgo")
            c.body = String(localized: "Un nivel al día mantiene la ciudad en pie. No la abandones.")
        } else if streak > 0 {
            c.title = String(format: String(localized: "🔥 Racha de %d días"), streak)
            c.body = String(localized: "No la rompas — el nivel de hoy te espera.")
        } else {
            c.title = String(localized: "La ciudad te necesita")
            c.body = String(localized: "Empieza el nivel de hoy y comienza tu racha.")
        }
        return c
    }
}
