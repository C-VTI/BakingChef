import SwiftUI
import UniformTypeIdentifiers

struct RecipeListView: View {
    @Environment(AppModel.self) private var model
    @State private var showImporter = false
    @State private var showNewRecipe = false

    var body: some View {
        List {
            if !model.sessions.isEmpty {
                RunningSection(sessions: model.sessions)
            }

            Section {
                ForEach(model.recipes) { recipe in
                    NavigationLink(value: Route.recipe(recipe)) {
                        RecipeRow(recipe: recipe, isEdited: model.isCustom(recipe) && model.isBundled(recipe))
                    }
                    .swipeActions {
                        if model.isBundled(recipe) {
                            // Built-in: hidden (can be restored below); an edited one can also be reset.
                            Button(role: .destructive) {
                                model.hide(recipe)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            if model.isCustom(recipe) {
                                Button {
                                    model.deleteCustom(recipe)
                                } label: {
                                    Label("Reset", systemImage: "arrow.uturn.backward")
                                }
                                .tint(.orange)
                            }
                        } else {
                            Button(role: .destructive) {
                                model.deleteCustom(recipe)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                if !model.sessions.isEmpty { Text("Recipes") }
            } footer: {
                Text("Create recipes with “+” or import JSON files. Swipe to delete recipes or to reset edited built-in ones.")
            }

            if model.hiddenCount > 0 {
                Section {
                    Button {
                        withAnimation { model.restoreBuiltIns() }
                    } label: {
                        Label("Restore built-in recipes (\(model.hiddenCount))", systemImage: "arrow.uturn.backward")
                    }
                }
            }
        }
        .navigationTitle("Recipes")
        .toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                Button { showImporter = true } label: {
                    Label("Import", systemImage: "square.and.arrow.down")
                }
                ShareLink(item: RecipeFile(recipes: model.recipes),
                          preview: SharePreview(Text("All recipes"))) {
                    Label("Export all", systemImage: "square.and.arrow.up")
                }
                .disabled(model.recipes.isEmpty)
            }
            ToolbarItem(placement: .primaryAction) {
                Button { showNewRecipe = true } label: {
                    Label("New recipe", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showNewRecipe) {
            RecipeEditorView(recipe: nil)
                .largeSheetOnIPad()
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json],
                      allowsMultipleSelection: true) { model.importRecipes(from: $0) }
        .alert("Import failed",
               isPresented: Binding(get: { model.importError != nil },
                                    set: { if !$0 { model.importError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.importError ?? "")
        }
    }
}

private struct RecipeRow: View {
    let recipe: Recipe
    let isEdited: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(recipe.name).font(.headline)
                if isEdited {
                    Text("edited")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Group {
                if recipe.isScheduled {
                    Label("\(recipe.steps.count) steps · \(Format.duration(minutes: recipe.totalMinutes))",
                          systemImage: "clock")
                } else {
                    Label("No schedule", systemImage: "list.bullet")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Running bakes

/// The running bakes above the recipes, the one that is due first on top.
private struct RunningSection: View {
    let sessions: [BakeSession]

    var body: some View {
        Section("Running") {
            ForEach(sessions.sortedByDue()) { session in
                NavigationLink(value: Route.session(session.id)) {
                    // The timer inside the row: every bake must stay its own list row.
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        RunningRow(session: session, now: context.date)
                    }
                }
            }
        }
    }
}

private struct RunningRow: View {
    let session: BakeSession
    let now: Date

    var body: some View {
        let isDue = session.isDue(at: now)

        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.name).font(.headline)
                Group {
                    if session.isFinished(at: now) {
                        Text("Ready! 🍞")
                    } else if let end = session.fridgeUntil, session.isInFridge(at: now) {
                        // Short, so it fits next to the countdown.
                        Label {
                            Text("Until \(Format.dayTime(end, relativeTo: now))")
                        } icon: {
                            Image(systemName: "snowflake").foregroundStyle(Color.paused)
                        }
                        .accessibilityLabel(Text("In the fridge until \(Format.dayTime(end, relativeTo: now))"))
                    } else if isDue {
                        Text("Now: \(session.nextTitle)")
                    } else {
                        Text(session.nextTitle)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(isDue ? Color.warning : Color.secondary)
            }
            Spacer()
            if session.isPaused {
                Image(systemName: "snowflake")
                    .foregroundStyle(Color.paused)
                    .accessibilityLabel(Text("Paused"))
            } else if !session.isFinished(at: now) {
                CountdownLabel(session: session, now: now)
                    .font(.title3.weight(.semibold))
            }
        }
        .accessibilityElement(children: .combine)
    }
}
