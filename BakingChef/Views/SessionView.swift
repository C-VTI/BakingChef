import SwiftUI

struct SessionView: View {
    @Environment(AppModel.self) private var model
    let session: BakeSession
    @State private var showAdjust = false
    @State private var confirmEnd = false
    @State private var showRename = false
    @State private var newLabel = ""

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let schedule = session.schedule(at: now)
            List {
                Section { StatusCard(session: session, now: now, finish: schedule.finish,
                                     showAdjust: $showAdjust) }

                Section {
                    ForEach(session.steps.indices, id: \.self) { i in
                        SessionStepRow(session: session, index: i, start: schedule.starts[i], now: now)
                    }
                    FinishRow(finish: schedule.finish, now: now)
                } header: {
                    Text("Steps")
                } footer: {
                    Text("Tapping a step checks it off together with all steps before it. Tapping a completed step jumps back to it.")
                }

                Section {
                    Button(role: .destructive) {
                        confirmEnd = true
                    } label: {
                        Label("End bake", systemImage: "xmark.circle")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .navigationTitle(session.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    newLabel = session.label ?? ""
                    showRename = true
                } label: {
                    Label("Rename", systemImage: "pencil")
                }
            }
        }
        .alert("Rename bake", isPresented: $showRename) {
            TextField("Label", text: $newLabel)
            Button("Save") { model.rename(session.id, to: newLabel) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("e.g. “Spelt” or “Rye” – to tell several bakes of the same recipe apart.")
        }
        .confirmationDialog("End bake?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End", role: .destructive) { model.end(session.id) }
        } message: {
            Text("All reminders will be deleted.")
        }
        .sheet(isPresented: $showAdjust) {
            AdjustTimeSheet(session: session)
                .presentationDetents([.medium, .large])
        }
    }
}

// MARK: - Status card (big countdown + main actions)

private struct StatusCard: View {
    @Environment(AppModel.self) private var model
    let session: BakeSession
    let now: Date
    let finish: Date
    @Binding var showAdjust: Bool
    @State private var showPause = false
    /// Countdown size that grows with the text size setting.
    @ScaledMetric(relativeTo: .largeTitle) private var countdownSize: CGFloat = 56

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if session.isFinished(at: now) {
                finishedContent
            } else {
                runningContent
            }
        }
        .padding(.vertical, 8)
        .sheet(isPresented: $showPause) {
            PauseSheet(session: session)
                .presentationDetents([.large])
        }
    }

    @ViewBuilder private var finishedContent: some View {
        Text("Ready! 🍞").font(.largeTitle.bold())
        Text("Enjoy!").foregroundStyle(.secondary)
        Button {
            model.end(session.id)
        } label: {
            Label("Finish", systemImage: "checkmark")
                .font(.headline).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    @ViewBuilder private var runningContent: some View {
        let next = session.nextIndex
        let isDue = session.isDue(at: now)
        let overdue = session.isOverdue(at: now)
        let deviation = session.finishDeviation(at: now)

        HStack {
            if session.isPaused {
                Label("Paused for \(Format.countdown(now.timeIntervalSince(session.pausedAt!)))",
                      systemImage: "snowflake")
                    .foregroundStyle(Color.paused)
            } else if let end = session.fridgeUntil, session.isInFridge(at: now) {
                Label("In the fridge until \(Format.dayTime(end, relativeTo: now))", systemImage: "snowflake")
                    .foregroundStyle(Color.paused)
            } else if let next {
                if isDue {
                    Text("Now · \(next + 1)/\(session.steps.count)")
                } else {
                    Text("Next step · \(next + 1)/\(session.steps.count)")
                }
            } else {
                Text("In the oven")
            }
            Spacer()
        }
        .font(.subheadline.weight(.medium))
        .foregroundStyle(.secondary)

        Text(session.nextTitle)
            .font(.title2.bold())

        HStack(alignment: .firstTextBaseline) {
            CountdownLabel(session: session, now: now)
                .font(.system(size: countdownSize, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText(countsDown: true))
                // Tapping (also with VoiceOver) adjusts the time.
                .onTapGesture { if !session.isPaused { showAdjust = true } }
                .accessibilityAddTraits(session.isPaused ? .updatesFrequently : [.isButton, .updatesFrequently])
                .accessibilityHint(session.isPaused ? Text(verbatim: "") : Text("Adjust time"))
                .accessibilityAction { if !session.isPaused { showAdjust = true } }
            Spacer()
        }
        if overdue {
            Text("overdue – waiting time starts with “Done”").font(.caption).foregroundStyle(Color.overdue)
        } else if isDue {
            Group {
                if session.nextWorkSeconds > 0 {
                    Text("Do it now · approx. \(Format.duration(seconds: session.nextWorkSeconds))")
                } else {
                    Text("Do it now")
                }
            }
            .font(.caption).foregroundStyle(Color.warning)
        }

        VStack(alignment: .leading, spacing: 2) {
            if isDue {
                Text("Due since \(Format.dayTime(session.nextDue, relativeTo: now))")
            } else {
                Text("Due at \(Format.dayTime(session.nextDue, relativeTo: now))")
            }
            HStack(spacing: 4) {
                Text("Ready approx. \(Format.dayTime(finish, relativeTo: now))")
                if abs(deviation) >= 60 {
                    Text("(\(Format.signedMinutes(deviation)))")
                        .foregroundStyle(Color.warning)
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .monospacedDigit()

        if let next {
            IngredientList(ingredients: session.recipe.steps[next].ingredients,
                           multiplier: session.multiplier)
        }

        if session.isPaused {
            Button {
                model.apply(.resume, to: session.id)
            } label: {
                Label("Resume", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        } else if session.isInFridge(at: now) {
            Button {
                model.apply(.resume, to: session.id)
            } label: {
                Label("Take out now", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            adjustButton
                .buttonStyle(.bordered)
                .controlSize(.large)
        } else {
            if let next {
                Button {
                    model.apply(.complete(step: next), to: session.id)
                } label: {
                    Label("Done", systemImage: "checkmark").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            HStack { pauseButton; adjustButton }
                .buttonStyle(.bordered)
                .controlSize(.large)
        }
    }
}

private extension StatusCard {
    var pauseButton: some View {
        Button {
            showPause = true
        } label: {
            Label("Pause", systemImage: "snowflake").secondaryActionStyle()
        }
    }

    var adjustButton: some View {
        Button {
            showAdjust = true
        } label: {
            Label("Adjust time", systemImage: "clock.arrow.circlepath").secondaryActionStyle()
        }
    }
}

private extension Label where Title == Text, Icon == Image {
    /// Icon above the text: needs much less width than side by side, so "Adjust time"
    /// is not cut off in half the width (shrinks slightly as a last resort).
    func secondaryActionStyle() -> some View {
        VStack(spacing: 4) {
            self.labelStyle(.iconOnly).accessibilityHidden(true)   // VoiceOver reads the text once
            self.labelStyle(.titleOnly).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Countdown to the next step: "4:09", or "+0:31" in orange when due / red when overdue.
/// VoiceOver reads "Next step in 4 min" / "Due for 1 min" instead of "plus 0 colon 31".
struct CountdownLabel: View {
    let session: BakeSession
    let now: Date

    var body: some View {
        let remaining = session.remaining(at: now)
        Text(Format.signedCountdown(remaining))
            .monospacedDigit()
            .foregroundStyle(session.isOverdue(at: now) ? Color.overdue
                             : session.isDue(at: now) ? Color.warning : Color.primary)
            .accessibilityLabel(remaining < 0
                                ? Text("Due for \(Format.duration(seconds: remaining))")
                                : Text("Next step in \(Format.duration(seconds: remaining))"))
    }
}

// MARK: - Step rows

private struct SessionStepRow: View {
    @Environment(AppModel.self) private var model
    let session: BakeSession
    let index: Int
    /// Planned / expected start of this step.
    let start: Date
    let now: Date

    var body: some View {
        let state = session.steps[index]
        let step = session.recipe.steps[index]
        let isNext = index == session.nextIndex

        Button {
            model.mutate(session.id) { $0.toggle(index) }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: state.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(state.isDone ? Color.done : (isNext ? Color.accentColor : Color.secondary))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(step.title)
                        .font(isNext ? .body.bold() : .body)
                        .strikethrough(state.isDone)
                        .foregroundStyle(state.isDone ? .secondary : .primary)
                    if let timing = step.timingText {
                        Text(timing).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    if let done = state.completedAt {
                        Text(Format.time(done))
                    } else if isNext {
                        Text(Format.dayTime(start, relativeTo: now))
                    } else {
                        // Later steps are a forecast.
                        Text(verbatim: "~" + Format.dayTime(start, relativeTo: now))
                            .accessibilityLabel(Text("approx. \(Format.dayTime(start, relativeTo: now))"))
                    }
                }
                .monospacedDigit()
                .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // The check mark and the strikethrough are only visual: tell VoiceOver the state.
        .accessibilityValue(state.isDone ? Text("Done") : Text(verbatim: ""))
        .accessibilityHint(state.isDone
                           ? Text("Reopens this step and all steps after it.")
                           : Text("Checks off this step and all steps before it."))
    }
}

private struct FinishRow: View {
    let finish: Date
    let now: Date

    var body: some View {
        HStack {
            Label("Ready", systemImage: "flag.checkered").font(.headline)
            Spacer()
            Text(Format.dayTime(finish, relativeTo: now)).font(.headline).monospacedDigit()
        }
    }
}
