import ActivityKit
import Foundation
import UIKit

extension BakeActivityAttributes.ContentState {
    init(session: BakeSession, othersCount: Int, now: Date = .now) {
        self.init(recipeName: session.name,
                  title: session.nextTitle,
                  detail: session.isPaused ? String(localized: "In the fridge")
                      : session.fridgeUntil.flatMap { end in session.isInFridge(at: now)
                          ? String(localized: "In the fridge until \(Format.dayTime(end, relativeTo: now))") : nil }
                      ?? session.progressText,
                  dueAt: session.nextDue,
                  updatedAt: now,
                  pausedAt: session.pausedAt,
                  finishAt: session.finish(at: now),
                  othersCount: othersCount)
    }
}

/// Starts, updates and ends the lock-screen / Dynamic Island countdown.
///
/// One Live Activity for all running bakes: it shows the one that is due next (see `nextUp`).
/// Updates are applied strictly in order (one after the other) and are protected by a
/// background task, so changes made while the app only runs briefly in the background
/// (Watch, "Done" on a notification) still reach the lock screen.
@MainActor
final class LiveActivityController {
    private var queue: Task<Void, Never>?

    func sync(_ sessions: [BakeSession]) {
        let previous = queue
        let app = UIApplication.shared
        var bgTask = UIBackgroundTaskIdentifier.invalid
        bgTask = app.beginBackgroundTask(withName: "LiveActivityUpdate") {
            app.endBackgroundTask(bgTask)
            bgTask = .invalid
        }
        queue = Task { @MainActor in
            await previous?.value
            await Self.apply(sessions)
            if bgTask != .invalid { app.endBackgroundTask(bgTask) }
        }
    }

    /// Waits until all pending updates have been handed to the system.
    func flush() async {
        await queue?.value
    }

    private static func apply(_ sessions: [BakeSession]) async {
        let now = Date.now
        let activities = Activity<BakeActivityAttributes>.activities

        guard let session = sessions.nextUp(at: now) else {
            for activity in activities { await activity.end(nil, dismissalPolicy: .immediate) }
            return
        }
        let others = sessions.filter { $0.id != session.id && !$0.isFinished(at: now) }.count

        let state = BakeActivityAttributes.ContentState(session: session, othersCount: others, now: now)
        // Once the step is due the widget is re-rendered as stale and counts the overdue time up.
        let content = ActivityContent(state: state,
                                      staleDate: session.isPaused ? nil : state.dueAt)
        let current = activities.first { $0.activityState == .active || $0.activityState == .stale }
        // Only one Live Activity: remove all others from the lock screen right away. This includes
        // ones iOS has ended itself after 8 h – they stay visible for up to 4 more hours with an
        // old step, above the new one started below.
        for activity in activities where activity.id != current?.id {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        if let current {
            await current.update(content)
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            // A new one after iOS ended the old one (8 h limit), started the next time the app is opened.
            _ = try? Activity.request(attributes: BakeActivityAttributes(), content: content, pushType: nil)
        }
    }
}
