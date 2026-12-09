import Foundation
import UserNotifications

/// Schedules local notifications for a session (no server / push needed).
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private static let stepCategory = "STEP_DUE"
    private static let completeAction = "COMPLETE_STEP"
    private let center = UNUserNotificationCenter.current()

    func configure() {
        center.delegate = self
        let complete = UNNotificationAction(identifier: Self.completeAction, title: String(localized: "Done ✓"), options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.stepCategory, actions: [complete], intentIdentifiers: [])
        ])
    }

    func reschedule(for sessions: [BakeSession]) {
        center.removeAllPendingNotificationRequests()
        // Clear delivered notifications of ended bakes and of steps that are already checked off.
        // (Notification IDs start with the ID of their bake.)
        let running = Set(sessions.map(\.id.uuidString))
        let doneIDs = Set(sessions.flatMap { session in
            session.steps.indices
                .filter { session.steps[$0].isDone }
                .flatMap { session.notificationIDs(forStep: $0) }
        })
        center.getDeliveredNotifications { [center] delivered in
            let stale = delivered.map(\.request.identifier).filter { id in
                doneIDs.contains(id) || !running.contains(String(id.prefix(36)))
            }
            center.removeDeliveredNotifications(withIdentifiers: stale)
        }

        for session in sessions {
            for planned in session.notificationPlan(now: .now) {
                let interval = planned.date.timeIntervalSinceNow
                guard interval > 1 else { continue }
                let content = UNMutableNotificationContent()
                content.title = planned.title
                content.subtitle = planned.subtitle
                content.body = planned.body
                content.sound = .default
                content.threadIdentifier = session.id.uuidString
                if let step = planned.stepIndex {
                    content.categoryIdentifier = Self.stepCategory
                    content.userInfo = [SyncKeys.sessionID: session.id.uuidString, SyncKeys.step: step]
                }
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                center.add(UNNotificationRequest(identifier: planned.id, content: content, trigger: trigger))
            }
        }
    }

    // Show banners also while the app is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    // "Done ✓" pressed on a notification (works without opening the app).
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        guard response.actionIdentifier == Self.completeAction,
              let idString = info[SyncKeys.sessionID] as? String,
              let id = UUID(uuidString: idString),
              let step = info[SyncKeys.step] as? Int else {
            completionHandler()
            return
        }
        Task { @MainActor in
            AppModel.shared.handleRemote(.complete(step: step), sessionID: id)
            // Keep the app alive until the lock screen shows the new countdown.
            await AppModel.shared.flushLiveActivity()
            completionHandler()
        }
    }
}
