import SwiftUI

/// "Fridge": pause for a duration or until a time (the next step is due then),
/// or without an end. Shows live when it continues and when the bake will be ready.
struct PauseSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let session: BakeSession

    private enum Mode: Hashable { case duration, until }

    @State private var mode: Mode = .duration
    @State private var duration: TimeInterval = 12 * 3600
    @State private var until: Date

    init(session: BakeSession) {
        self.session = session
        // Default for "until": in 12 hours, on a full 5 minutes.
        let in12h = Date.now.addingTimeInterval(12 * 3600).timeIntervalSinceReferenceDate
        _until = State(initialValue: Date(timeIntervalSinceReferenceDate: (in12h / 300).rounded(.up) * 300))
    }

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { context in
                let now = context.date
                let end = mode == .duration ? now.addingTimeInterval(duration) : until
                Form {
                    Section {
                        Picker("Mode", selection: $mode) {
                            Text("Duration").tag(Mode.duration)
                            Text("Until").tag(Mode.until)
                        }
                        .pickerStyle(.segmented)
                    }

                    Section {
                        switch mode {
                        case .duration:
                            // Hours + minutes like the Clock app's timer (up to 23 h 59 min; longer → "Until").
                            CountdownWheel(duration: $duration)
                                .frame(maxWidth: .infinity, minHeight: 180, maxHeight: 180)
                        case .until:
                            // Like the alarm clock: pick when it continues (up to a week ahead).
                            DatePicker("Until", selection: $until,
                                       in: now.addingTimeInterval(60)...now.addingTimeInterval(7 * 86400),
                                       displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(.wheel)
                                .labelsHidden()
                                .frame(maxWidth: .infinity)
                        }
                    }

                    Section {
                        LabeledContent("Continue") {
                            Text("\(Format.dayTime(end, relativeTo: now)) · in \(Format.duration(seconds: end.timeIntervalSince(now)))")
                        }
                        LabeledContent("Ready approx.") {
                            Text(Format.dayTime(finish(withEnd: end, now: now), relativeTo: now))
                        }
                    } footer: {
                        Text("Then “\(session.nextTitle)” is due – the time in the fridge replaces the remaining waiting time.")
                    }
                    .monospacedDigit()

                    Section {
                        Button {
                            model.apply(.pause, to: session.id)
                            dismiss()
                        } label: {
                            Label("Pause without end", systemImage: "pause")
                        }
                    } footer: {
                        Text("The countdown stops until you tap “Resume”.")
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Pause now") {
                            model.apply(.pauseUntil(end), to: session.id)
                            dismiss()
                        }
                        .bold()
                        .disabled(end <= now)
                    }
                }
            }
            .navigationTitle("Fridge")
            // "Until" starts at the end of the chosen duration.
            .onChange(of: mode) { _, newMode in
                if newMode == .until { until = Date.now.addingTimeInterval(duration) }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    /// Expected finish if the bake stays in the fridge until `end`.
    private func finish(withEnd end: Date, now: Date) -> Date {
        var preview = session
        preview.apply(.pauseUntil(end), at: now)
        return preview.finish(at: now)
    }
}
