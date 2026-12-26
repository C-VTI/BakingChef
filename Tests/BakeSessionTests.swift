import Foundation
import Testing

/// Timetable rules of `BakeSession` (see its documentation).
@Suite struct BakeSessionTests {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    /// 3 steps: work 10 + wait 60, work 5 + wait 30 (with reminder 45 min before), work 0 + wait 20.
    let recipe = Recipe(name: "Test", steps: [
        RecipeStep(title: "Mix", workMinutes: 10, waitMinutes: 60),
        RecipeStep(title: "Shape", workMinutes: 5, waitMinutes: 30,
                   reminder: StepReminder(minutesBefore: 45, text: "Preheat")),
        RecipeStep(title: "Bake", waitMinutes: 20),
    ])

    func min(_ m: Double) -> Date { t0.addingTimeInterval(m * 60) }

    func session() -> BakeSession { BakeSession(recipe: recipe, start: t0) }

    @Test func initialSchedule() {
        let s = session()
        let plan = s.schedule(at: t0)
        #expect(plan.starts == [min(0), min(70), min(105)])
        #expect(plan.finish == min(125))
        #expect(s.originalFinishAt == min(125))
        #expect(s.nextIndex == 0)
        #expect(s.progressText.contains("1"))
    }

    @Test func waitingTimeStartsWithDone() {
        var s = session()
        s.apply(.complete(step: 0), at: min(5))
        let plan = s.schedule(at: min(5))
        #expect(plan.starts[1] == min(65))
        #expect(plan.finish == min(120))
        #expect(s.finishDeviation(at: min(5)) == -5 * 60)
        #expect(s.remaining(at: min(5)) == 60 * 60)
    }

    @Test func forecastFollowsAnOverdueStep() {
        let s = session()
        // Step 1 takes longer than its 10 min work time: it cannot be done before "now".
        let plan = s.schedule(at: min(20))
        #expect(plan.starts[1] == min(80))
        #expect(plan.finish == min(135))
        // Overdue once the due time is further back than the expected work time (10 min).
        #expect(!s.isOverdue(at: min(5)))
        #expect(s.isOverdue(at: min(20)))
        // Due as soon as its time has come (but not while paused).
        #expect(!s.isDue(at: min(-1)))
        #expect(s.isDue(at: min(5)))
        var paused = s
        paused.apply(.pause, at: min(5))
        #expect(!paused.isDue(at: min(6)))
    }

    @Test func completingAStepChecksOffEarlierOnes() {
        var s = session()
        s.apply(.complete(step: 1), at: min(3))
        #expect(s.steps[0].completedAt == min(3))
        #expect(s.steps[1].completedAt == min(3))
        #expect(s.nextIndex == 2)
        #expect(s.doneCount == 2)
    }

    @Test func uncompletingReopensFollowingSteps() {
        var s = session()
        s.apply(.complete(step: 0), at: min(5))
        s.apply(.shift(seconds: 600))            // extra time on step 2
        s.apply(.complete(step: 2), at: min(80))
        s.apply(.shift(seconds: 300))            // extra time on the finish
        s.apply(.uncomplete(step: 1))
        #expect(s.nextIndex == 1)
        #expect(s.steps[0].isDone)
        #expect(!s.steps[1].isDone && !s.steps[2].isDone)
        #expect(s.steps[1].extraSeconds == 600, "the reopened step keeps its own extra time")
        #expect(s.steps[2].extraSeconds == 0)
        #expect(s.finishExtraSeconds == 0)
    }

    @Test func toggle() {
        var s = session()
        s.toggle(0, at: min(1))
        #expect(s.steps[0].isDone)
        s.toggle(0, at: min(2))
        #expect(!s.steps[0].isDone)
    }

    @Test func pauseFreezesAndResumeShifts() {
        var s = session()
        s.apply(.complete(step: 0), at: min(0))       // step 2 due at 60
        s.apply(.pause, at: min(10))
        #expect(s.isPaused)
        // Countdown frozen at the pause moment …
        #expect(s.remaining(at: min(30)) == 50 * 60)
        // … and the running pause already moves the forecast.
        #expect(s.schedule(at: min(30)).starts[1] == min(80))

        s.apply(.resume, at: min(40))
        #expect(!s.isPaused)
        #expect(s.steps[1].extraSeconds == 30 * 60)
        #expect(s.schedule(at: min(40)).starts[1] == min(90))
    }

    @Test func completingWhilePausedResumesFirst() {
        var s = session()
        s.apply(.pause, at: min(0))
        s.apply(.complete(step: 0), at: min(15))
        #expect(!s.isPaused)
        #expect(s.steps[0].extraSeconds == 15 * 60)
    }

    @Test func shiftAfterAllStepsMovesTheFinish() {
        var s = session()
        s.apply(.complete(step: 2), at: min(0))
        #expect(s.allStepsDone)
        s.apply(.shift(seconds: -300))
        #expect(s.finishExtraSeconds == -300)
        #expect(s.schedule(at: min(0)).finish == min(15))
        #expect(!s.isFinished(at: min(14)))
        #expect(s.isFinished(at: min(15)))
    }

    @Test func invalidStepIndexIsIgnored() {
        var s = session()
        s.apply(.complete(step: 9), at: min(1))
        s.apply(.uncomplete(step: -1), at: min(1))
        #expect(s.doneCount == 0)
    }

    @Test func codableRoundTrip() throws {
        var s = session()
        s.apply(.complete(step: 0), at: min(5))
        s.apply(.pause, at: min(6))
        let data = try JSONEncoder().encode(s)
        #expect(try JSONDecoder().decode(BakeSession.self, from: data) == s)
    }

    // MARK: Notifications

    @Test func notificationsForTheNextStep() {
        var s = session()
        s.apply(.complete(step: 0), at: min(0))     // step 2 due at 60, reminder at 15
        let plan = s.notificationPlan(now: min(0))

        let reminder = plan.first { $0.id.hasSuffix("-1-reminder") }
        #expect(reminder?.date == min(15))
        #expect(reminder?.title == "Preheat")

        #expect(plan.first { $0.id.hasSuffix("-1-pre") }?.date == min(55))
        let due = plan.first { $0.id.hasSuffix("-1-due") }
        #expect(due?.date == min(60))
        #expect(due?.stepIndex == 1)

        // Later steps get no pre/due notifications (they depend on when step 2 is checked off).
        #expect(!plan.contains { $0.id.hasSuffix("-2-pre") || $0.id.hasSuffix("-2-due") })
        #expect(plan.allSatisfy { $0.date > min(0) })
        #expect(Set(s.notificationIDs(forStep: 1)).isSuperset(of: plan.map(\.id)))
    }

    @Test func noNotificationsWhilePaused() {
        var s = session()
        s.apply(.pause, at: min(0))
        #expect(s.notificationPlan(now: min(1)).isEmpty)
    }

    @Test func readyNotificationsWhenAllStepsDone() {
        var s = session()
        s.apply(.complete(step: 2), at: min(0))     // finish at 20
        let plan = s.notificationPlan(now: min(0))
        #expect(plan.map(\.date) == [min(15), min(20)])
        #expect(plan.allSatisfy { $0.stepIndex == nil })
    }

    // MARK: Pause with an end (fridge)

    @Test func fridgeTimeReplacesTheWaitingTime() {
        var s = session()
        s.apply(.complete(step: 0), at: min(0))           // step 2 due at 60
        s.apply(.pauseUntil(min(720)), at: min(10))       // 12 h in the fridge
        #expect(s.due(at: min(10)) == min(720))
        #expect(s.isInFridge(at: min(10)))
        #expect(!s.isPaused, "the countdown keeps running towards the end")
        #expect(s.remaining(at: min(20)) == 700 * 60)
        // Afterwards the next step is due; the rest of the plan follows from there.
        #expect(!s.isInFridge(at: min(720)))
        #expect(s.isDue(at: min(721)))
        #expect(s.schedule(at: min(720)).finish == min(720 + 5 + 30 + 20))
        // Notifications point at the end of the fridge time.
        #expect(s.notificationPlan(now: min(10)).first { $0.id.hasSuffix("-1-due") }?.date == min(720))
    }

    @Test func takingOutEarlyMakesTheStepDueNow() {
        var s = session()
        s.apply(.complete(step: 0), at: min(0))
        s.apply(.pauseUntil(min(720)), at: min(10))
        s.apply(.resume, at: min(300))
        #expect(s.fridgeUntil == nil)
        #expect(s.due(at: min(300)) == min(300))
    }

    @Test func adjustingTimeInTheFridgeMovesItsEnd() {
        var s = session()
        s.apply(.complete(step: 0), at: min(0))
        s.apply(.pauseUntil(min(720)), at: min(10))
        s.apply(.shift(seconds: 60 * 60), at: min(20))
        #expect(s.fridgeUntil == min(780))
        // Checking off the step ends the fridge time.
        s.apply(.complete(step: 1), at: min(30))
        #expect(s.fridgeUntil == nil)
    }

    @Test func fridgeEndsAnOpenPause() {
        var s = session()
        s.apply(.pause, at: min(5))
        s.apply(.pauseUntil(min(500)), at: min(10))
        #expect(!s.isPaused)
        #expect(s.due(at: min(10)) == min(500))
    }

    @Test func notificationsNameTheBake() {
        var s = BakeSession(recipe: recipe, start: t0, number: 2)
        s.apply(.complete(step: 0), at: min(0))
        let plan = s.notificationPlan(now: min(0))
        #expect(!plan.isEmpty)
        #expect(plan.allSatisfy { $0.subtitle == "Test (2)" })
    }

    // MARK: Several bakes

    @Test func numberingOfTheSameRecipe() {
        let other = Recipe(name: "Other", steps: [RecipeStep(title: "x", waitMinutes: 5)])
        var running: [BakeSession] = []
        #expect(running.nextNumber(for: recipe) == nil)

        running.append(BakeSession(recipe: recipe, start: t0))
        running.append(BakeSession(recipe: other, start: t0))
        #expect(running.nextNumber(for: recipe) == 2)
        #expect(running.nextNumber(for: other) == 2)

        running.append(BakeSession(recipe: recipe, start: t0, number: 2))
        #expect(running.nextNumber(for: recipe) == 3)
        #expect(running.map(\.name) == ["Test", "Other", "Test (2)"])

        // The first one has ended: its number is free again.
        running.removeFirst()
        #expect(running.nextNumber(for: recipe) == 3)
        running.removeAll { $0.number == 2 }
        #expect(running.nextNumber(for: recipe) == nil)
    }

    @Test func labelTellsBakesApart() {
        #expect(BakeSession(recipe: recipe, start: t0, label: "Spelt").name == "Test · Spelt")
        // A label wins over the running number; an empty one is ignored.
        #expect(BakeSession(recipe: recipe, start: t0, number: 2, label: "Rye").name == "Test · Rye")
        #expect(BakeSession(recipe: recipe, start: t0, number: 2, label: "  ").name == "Test (2)")
    }

    @Test func liveActivityShowsTheBakeDueFirst() {
        let early = BakeSession(recipe: recipe, start: min(10))
        let late = BakeSession(recipe: recipe, start: min(20))
        var paused = BakeSession(recipe: recipe, start: min(0))
        paused.apply(.pause, at: min(0))

        #expect([late, early].sortedByDue().map(\.id) == [early.id, late.id])
        // Paused bakes (fridge) last, even if their step was due earlier.
        #expect([paused, late, early].sortedByDue().map(\.id) == [early.id, late.id, paused.id])
        // Paused bakes only when nothing else is running.
        #expect([paused, late, early].nextUp(at: min(0))?.id == early.id)
        #expect([paused].nextUp(at: min(0))?.id == paused.id)

        // Finished bakes are skipped.
        var done = BakeSession(recipe: recipe, start: min(0))
        done.apply(.complete(step: 2), at: min(0))   // ready at 20
        #expect([done].nextUp(at: min(30)) == nil)
        #expect([done, late].nextUp(at: min(30))?.id == late.id)
    }

    @Test func syncRoundTrip() {
        let sessions = [session(), BakeSession(recipe: recipe, start: t0, number: 2)]
        #expect(SyncCodec.decodeSessions(SyncCodec.encode(sessions)) == sessions)
        #expect(SyncCodec.decodeSessions(Data()).isEmpty)
    }

    @Test func oldSessionsWithoutNumberStillDecode() throws {
        let data = try JSONEncoder().encode(session())
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json["number"] = nil
        let decoded = try JSONDecoder().decode(BakeSession.self,
                                               from: JSONSerialization.data(withJSONObject: json))
        #expect(decoded.number == nil)
        #expect(decoded.name == "Test")
    }
}
