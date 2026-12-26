import Foundation
import Observation
import UserNotifications

/// Central state of the iPhone app. Every change to the running bakes is persisted and
/// pushed to notifications, the Live Activity and the Watch.
@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    private(set) var recipes: [Recipe] = []
    private(set) var customIDs: Set<String> = []
    private(set) var bundledIDs: Set<String> = []
    /// Built-in recipes the user deleted (they ship with the app, so they are only hidden).
    private(set) var hiddenIDs: Set<String> = Set(UserDefaults.standard.stringArray(forKey: AppModel.hiddenKey) ?? [])
    /// All running bakes (several recipes can run at the same time), in start order.
    private(set) var sessions: [BakeSession] = []
    var importError: String?

    @ObservationIgnored private let store = RecipeStore()
    @ObservationIgnored private let liveActivity = LiveActivityController()
    @ObservationIgnored private let connectivity = PhoneConnectivity()
    private static let sessionsKey = "activeSessions"
    private static let hiddenKey = "hiddenBuiltInRecipes"
    /// Before parallel bakes there was only one (still read once to keep a running bake after the update).
    private static let legacySessionKey = "activeSession"

    private init() {
        reloadRecipes()
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: Self.sessionsKey) {
            sessions = (try? JSONDecoder().decode([BakeSession].self, from: data)) ?? []
        } else if let data = defaults.data(forKey: Self.legacySessionKey),
                  let session = try? JSONDecoder().decode(BakeSession.self, from: data) {
            sessions = [session]
        }
        defaults.removeObject(forKey: Self.legacySessionKey)
        #if DEBUG
        if CommandLine.arguments.contains("-demo") { sessions = Self.demoSessions(recipes: recipes) }
        #endif
        connectivity.activate()
    }

    // MARK: Recipes

    func reloadRecipes() {
        let contents = store.loadAll()
        customIDs = contents.customIDs
        bundledIDs = contents.bundledIDs
        // An own recipe with the same ID (imported later) is shown again.
        recipes = contents.recipes.filter { !hiddenIDs.contains($0.id) || customIDs.contains($0.id) }
    }

    /// Number of built-in recipes that are hidden (for "Restore built-in recipes").
    var hiddenCount: Int { hiddenIDs.intersection(bundledIDs).subtracting(customIDs).count }

    /// Deletes a built-in recipe: own edits are removed and the original is hidden.
    func hide(_ recipe: Recipe) {
        store.delete(id: recipe.id)
        hiddenIDs.insert(recipe.id)
        UserDefaults.standard.set(Array(hiddenIDs), forKey: Self.hiddenKey)
        reloadRecipes()
    }

    /// Shows all deleted built-in recipes again.
    func restoreBuiltIns() {
        hiddenIDs = []
        UserDefaults.standard.removeObject(forKey: Self.hiddenKey)
        reloadRecipes()
    }

    /// Imported, created or edited in the app (can be deleted / reset).
    func isCustom(_ recipe: Recipe) -> Bool { customIDs.contains(recipe.id) }
    /// Ships with the app (deleting the own version restores the original).
    func isBundled(_ recipe: Recipe) -> Bool { bundledIDs.contains(recipe.id) }

    func recipe(id: String) -> Recipe? { recipes.first { $0.id == id } }

    /// Saves a recipe from the editor. New recipes get a unique ID derived from the name.
    @discardableResult
    func save(_ recipe: Recipe, isNew: Bool) throws -> Recipe {
        var recipe = recipe
        if isNew {
            let base = Recipe.slug(recipe.nameText.text(for: "en"))
            let stem = base.isEmpty ? "recipe" : base
            var id = stem, n = 2
            let taken = Set(recipes.map(\.id)).union(bundledIDs)
            while taken.contains(id) { id = "\(stem)-\(n)"; n += 1 }
            recipe.id = id
        }
        try store.save(recipe)
        reloadRecipes()
        return recipe
    }

    func importRecipes(from result: Result<[URL], Error>) {
        do {
            var count = 0
            for url in try result.get() {
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let data = try Data(contentsOf: url)
                do {
                    for recipe in try RecipeParser.decode(data) {
                        try store.save(recipe)
                        count += 1
                    }
                } catch {
                    throw ImportError(message: "\(url.lastPathComponent): \(RecipeParser.describe(error))")
                }
            }
            if count == 0 { importError = String(localized: "No recipes found.") }
        } catch let error as ImportError {
            importError = error.message
        } catch {
            importError = error.localizedDescription
        }
        reloadRecipes()
    }

    /// Saves recipes someone shared (link, QR code, file). A recipe whose ID already exists is saved
    /// as a copy ("Pizza dough (2)"), so nothing is overwritten. Returns the saved recipes.
    @discardableResult
    func addShared(_ shared: [Recipe]) throws -> [Recipe] {
        var taken = Set(recipes.map(\.id)).union(bundledIDs)
        var saved: [Recipe] = []
        for recipe in shared {
            var copy = recipe
            if taken.contains(recipe.id) {
                let n = (2...).first { !taken.contains("\(recipe.id)-\($0)") }!
                copy = recipe.copy(number: n)
            }
            try store.save(copy)
            taken.insert(copy.id)
            saved.append(copy)
        }
        reloadRecipes()
        return saved
    }

    /// Deletes an own recipe; for an edited bundled recipe this restores the original.
    func deleteCustom(_ recipe: Recipe) {
        store.delete(id: recipe.id)
        reloadRecipes()
    }

    private struct ImportError: Error { var message: String }

    // MARK: Bakes

    func session(id: UUID) -> BakeSession? { sessions.first { $0.id == id } }

    /// Starts a new bake (other running bakes continue) and returns its ID.
    @discardableResult
    func start(_ recipe: Recipe, multiplier: Double, label: String? = nil) -> UUID {
        let session = BakeSession(recipe: recipe, multiplier: multiplier,
                                  number: sessions.nextNumber(for: recipe), label: label)
        setSessions(sessions + [session])
        // Ask only when notifications are needed (App Review); without permission the app works as well.
        Task {
            await requestNotificationPermission()
            NotificationManager.shared.reschedule(for: sessions)
        }
        return session.id
    }

    func end(_ id: UUID) { setSessions(sessions.filter { $0.id != id }) }

    /// Sets the label of a running bake, e.g. "Spelt" (empty = no label).
    func rename(_ id: UUID, to label: String) {
        mutate(id) { $0.label = label }
    }

    /// Also used for actions from the Watch or a notification; ignored if the bake has ended meanwhile.
    func apply(_ action: SessionAction, to id: UUID) {
        mutate(id) { $0.apply(action) }
    }

    func mutate(_ id: UUID, _ change: (inout BakeSession) -> Void) {
        guard let i = sessions.firstIndex(where: { $0.id == id }) else { return }
        var all = sessions
        change(&all[i])
        setSessions(all)
    }

    private func setSessions(_ newValue: [BakeSession]) {
        sessions = newValue
        if newValue.isEmpty {
            UserDefaults.standard.removeObject(forKey: Self.sessionsKey)
        } else if let data = try? JSONEncoder().encode(newValue) {
            UserDefaults.standard.set(data, forKey: Self.sessionsKey)
        }
        syncSideEffects()
    }

    private func syncSideEffects() {
        NotificationManager.shared.reschedule(for: sessions)
        liveActivity.sync(sessions)
        connectivity.send(sessions)
    }

    func pushToWatch() { connectivity.send(sessions) }

    /// Waits until the Live Activity has received the latest state (call before the app gets suspended).
    func flushLiveActivity() async { await liveActivity.flush() }

    func appBecameActive() { syncSideEffects() }

    func requestNotificationPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }
}

#if DEBUG
extension AppModel {
    /// Sample bakes for App Store screenshots: start a debug build with the launch argument `-demo`.
    static func demoSessions(recipes: [Recipe], now: Date = .now) -> [BakeSession] {
        guard let bread = recipes.first(where: { $0.id == "sauerteig-brot" }),
              let pizza = recipes.first(where: { $0.id == "pizzateig" }) else { return [] }
        let german = LocalizedText.currentLanguage == "de"
        func ago(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }

        // Next step in 18 min.
        var spelt = BakeSession(recipe: bread, start: ago(230), label: german ? "Dinkel" : "Spelt")
        spelt.apply(.complete(step: 0), at: ago(222))
        // Due right now (6 dough balls).
        let pizzaDough = BakeSession(recipe: pizza, multiplier: 1.2, start: ago(2))
        // In the fridge.
        var rye = BakeSession(recipe: bread, start: ago(600), number: 2, label: german ? "Roggen" : "Rye")
        rye.apply(.complete(step: 5), at: ago(30))
        rye.apply(.pause, at: ago(25))
        return [spelt, pizzaDough, rye]
    }
}
#endif
