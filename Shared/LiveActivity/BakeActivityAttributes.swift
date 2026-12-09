import ActivityKit
import Foundation

/// Data shown in the Live Activity (lock screen + Dynamic Island).
///
/// There is one Live Activity for all running bakes: it shows the bake that is due next,
/// so the recipe can change while the activity is running.
struct BakeActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var recipeName: String
        var title: String
        var detail: String
        var dueAt: Date
        var updatedAt: Date
        var pausedAt: Date?
        var finishAt: Date
        /// Number of other running bakes (shown as "+1 more").
        var othersCount: Int = 0
    }
}
