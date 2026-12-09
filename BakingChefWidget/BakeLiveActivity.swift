import ActivityKit
import SwiftUI
import WidgetKit

@main
struct BakingChefWidgetBundle: WidgetBundle {
    var body: some Widget {
        BakeLiveActivity()
    }
}

struct BakeLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BakeActivityAttributes.self) { context in
            LockScreenView(state: context.state, isStale: context.isStale)
                .activitySystemActionForegroundColor(.orange)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label(context.state.recipeName,
                              systemImage: context.state.pausedAt == nil ? "timer" : "snowflake")
                            .lineLimit(1)
                        if context.state.othersCount > 0 {
                            Text("+\(context.state.othersCount) more")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CountdownText(state: context.state, isStale: context.isStale)
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 110, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(context.state.title).font(.headline).lineLimit(1)
                        Spacer()
                        HStack(spacing: 4) {
                            Text("Ready")
                            Text(context.state.finishAt, style: .time)
                        }
                    }
                    .font(.caption)
                }
            } compactLeading: {
                Image(systemName: context.state.pausedAt == nil ? "timer" : "snowflake")
                    .foregroundStyle(.orange)
                    .accessibilityLabel(context.state.pausedAt == nil ? Text("Next step") : Text("Paused"))
            } compactTrailing: {
                CountdownText(state: context.state, isStale: context.isStale)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 64)
            } minimal: {
                Image(systemName: context.state.pausedAt == nil ? "timer" : "snowflake")
                    .foregroundStyle(.orange)
                    .accessibilityLabel(context.state.pausedAt == nil ? Text("Next step") : Text("Paused"))
            }
        }
    }
}

private struct LockScreenView: View {
    let state: BakeActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(state.recipeName, systemImage: "birthday.cake")
                    .lineLimit(1)
                Spacer()
                Text(state.detail)
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.pausedAt == nil ? "Next step" : "Then")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(state.title)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer()
                CountdownText(state: state, isStale: isStale)
                    .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 150, alignment: .trailing)
            }

            if state.pausedAt == nil || state.othersCount > 0 {
                HStack(spacing: 4) {
                    if state.pausedAt == nil {
                        Image(systemName: "flag.checkered")
                            .accessibilityHidden(true)
                        Text("Ready approx.")
                        Text(state.finishAt, style: .time)
                    }
                    Spacer()
                    // Other running bakes; the app shows them all.
                    if state.othersCount > 0 {
                        Text("+\(state.othersCount) more")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}

/// Counts down to the next step. Once it is due it counts the overdue time up ("+m:ss").
/// In the fridge (paused) there is no counter at all.
private struct CountdownText: View {
    let state: BakeActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        if state.pausedAt != nil {
            Image(systemName: "snowflake")
                .foregroundStyle(.blue)
                .accessibilityLabel(Text("Paused"))
        } else if isStale || state.dueAt <= state.updatedAt {
            // `.timer` counts up for dates in the past.
            (Text(verbatim: "+") + Text(state.dueAt, style: .timer))
                .foregroundStyle(.red)
        } else {
            Text(timerInterval: state.updatedAt...state.dueAt, countsDown: true)
        }
    }
}
