import SwiftUI

struct WatchRootView: View {
    @Environment(WatchModel.self) private var model

    var body: some View {
        NavigationStack {
            switch model.sessions.count {
            case 0:
                ContentUnavailableView("No bake running",
                                       systemImage: "timer",
                                       description: Text("Start a recipe on your iPhone."))
            case 1:
                WatchSessionView(session: model.sessions[0])
            default:
                WatchSessionList(sessions: model.sessions)
            }
        }
    }
}

/// Several bakes: pick one (the one that is due first on top).
private struct WatchSessionList: View {
    @Environment(WatchModel.self) private var model
    let sessions: [BakeSession]

    var body: some View {
        List(sessions.sortedByDue()) { session in
            NavigationLink(value: session.id) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.name).font(.headline)
                    Text(session.nextTitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    if session.isPaused {
                        Label("Paused", systemImage: "snowflake")
                            .font(.caption2)
                            .foregroundStyle(.blue)
                    } else {
                        SessionCountdown(session: session)
                            .font(.title3.weight(.semibold))
                    }
                }
            }
        }
        .navigationTitle("Bakes")
        .navigationDestination(for: UUID.self) { id in
            if let session = model.session(id: id) {
                WatchSessionView(session: session)
            }
        }
    }
}

private struct WatchSessionView: View {
    @Environment(WatchModel.self) private var model
    let session: BakeSession
    /// Countdown size that grows with the text size setting.
    @ScaledMetric(relativeTo: .title) private var countdownSize: CGFloat = 34

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(status)
                        .font(.caption2)
                        .foregroundStyle(session.isPaused ? .blue : .secondary)
                    Text(session.nextTitle)
                        .font(.headline)
                    SessionCountdown(session: session)
                        .font(.system(size: countdownSize, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    if let next = session.nextIndex {
                        ForEach(session.recipe.steps[next].ingredients, id: \.self) { ingredient in
                            Text(ingredient.text(multiplier: session.multiplier))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section {
                if session.isPaused || session.isInFridge(at: .now) {
                    Button { model.send(.resume, to: session.id) } label: { Label("Resume", systemImage: "play.fill") }
                        .tint(.orange)
                } else {
                    if let next = session.nextIndex {
                        Button { model.send(.complete(step: next), to: session.id) } label: {
                            Label("Done", systemImage: "checkmark")
                        }
                        .tint(.green)
                    }
                    Button { model.send(.shift(seconds: 5 * 60), to: session.id) } label: {
                        Label("+5 min", systemImage: "plus.circle")
                    }
                    Button { model.send(.pause, to: session.id) } label: { Label("Pause", systemImage: "snowflake") }
                }
            }

            Section("Steps") {
                let schedule = session.schedule(at: .now)
                ForEach(session.steps.indices, id: \.self) { i in
                    HStack {
                        Image(systemName: session.steps[i].isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(session.steps[i].isDone ? .green : .secondary)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading) {
                            Text(session.recipe.steps[i].title).font(.footnote)
                            Text(Format.dayTime(session.steps[i].completedAt ?? schedule.starts[i]))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(session.steps[i].isDone ? Text("Done") : Text(verbatim: ""))
                }
                HStack {
                    Image(systemName: "flag.checkered")
                        .accessibilityHidden(true)
                    Text("Ready approx. \(Format.dayTime(schedule.finish))").font(.footnote)
                }
            }
        }
        .navigationTitle(session.name)
    }

    private var status: String {
        if session.isPaused { return String(localized: "Paused") }
        if let end = session.fridgeUntil, session.isInFridge(at: .now) {
            return String(localized: "In the fridge until \(Format.dayTime(end))")
        }
        return session.progressText
    }
}
