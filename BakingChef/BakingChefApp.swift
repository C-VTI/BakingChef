import SwiftUI

@main
struct BakingChefApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = AppModel.shared
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .environment(model)
            .task {
                try? await Task.sleep(for: .seconds(1.6))
                withAnimation(.easeInOut(duration: 0.4)) { showSplash = false }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.appBecameActive() }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Must be set before launch finishes so notification actions ("Done") are delivered.
        NotificationManager.shared.configure()
        return true
    }
}

/// Screens on the navigation stack.
enum Route: Hashable {
    case recipe(Recipe)
    case session(UUID)
}

/// Navigation stack of the app (shared via the environment).
@MainActor
@Observable
final class Navigator {
    var path: [Route] = []
    /// Recipes received by link, QR code or file, shown for "Save" / "Cancel".
    var received: ReceivedRecipes?

    /// Shows a running bake on top of the recipe list.
    func showSession(_ id: UUID) { path = [.session(id)] }

    /// A `bakingbread://` or web link with a recipe, or a recipe file opened with the app.
    func open(_ url: URL, model: AppModel) {
        if url.isFileURL {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                received = ReceivedRecipes(recipes: try RecipeParser.decode(Data(contentsOf: url)))
            } catch {
                model.importError = RecipeParser.describe(error)
            }
        } else if let recipe = RecipeLink.recipe(from: url) {
            received = ReceivedRecipes(recipes: [recipe])
        } else {
            model.importError = String(localized: "This link doesn't contain a valid recipe.")
        }
    }
}

struct ReceivedRecipes: Identifiable {
    let id = UUID()
    let recipes: [Recipe]
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var navigator = Navigator()

    var body: some View {
        NavigationStack(path: $navigator.path) {
            RecipeListView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .recipe(let recipe):
                        RecipeDetailView(recipe: recipe)
                    case .session(let id):
                        if let session = model.session(id: id) {
                            SessionView(session: session)
                        }
                    }
                }
        }
        .environment(navigator)
        .onOpenURL { navigator.open($0, model: model) }
        .sheet(item: $navigator.received) { received in
            ReceivedRecipesView(recipes: received.recipes)
                .environment(navigator)
        }
        // A bake that has ended (here, on the Watch or …) disappears from the stack.
        .onChange(of: model.sessions.map(\.id)) { _, ids in
            navigator.path.removeAll { route in
                if case .session(let id) = route { return !ids.contains(id) }
                return false
            }
        }
    }
}
