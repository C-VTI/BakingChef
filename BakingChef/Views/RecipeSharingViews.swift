import CoreImage.CIFilterBuiltins
import SwiftUI

/// The share link of a recipe as QR code: scanning it with the iPhone camera opens the web page,
/// which shows the recipe and opens it in the app.
struct RecipeQRCodeView: View {
    let recipe: Recipe
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let link = try? RecipeLink.url(for: recipe),
                   link.absoluteString.count <= RecipeLink.maxQRLength,
                   let image = Self.qrCode(link.absoluteString) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .padding(16)
                        .background(.white, in: .rect(cornerRadius: 16))
                        .accessibilityLabel(Text("QR code for “\(recipe.name)”"))
                    Text("Scan with the camera of an iPhone or iPad. With Baking Bread installed the recipe can be saved directly, otherwise it opens in the browser.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    ContentUnavailableView("Recipe too large for a QR code",
                                           systemImage: "qrcode",
                                           description: Text("Share the link or the file instead."))
                }
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle(recipe.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private static func qrCode(_ text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        // Lowest error correction: fewer, larger dots – easier to scan from a screen.
        filter.correctionLevel = "L"
        guard let image = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)),
              let cgImage = CIContext().createCGImage(image, from: image.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

/// Preview of recipes received by link, QR code or file, before they are saved.
struct ReceivedRecipesView: View {
    let recipes: [Recipe]
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @State private var saveError: String?

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(recipes.enumerated()), id: \.offset) { _, recipe in
                    Section {
                        if let summary = recipe.summary {
                            Text(summary).font(.callout).foregroundStyle(.secondary)
                        }
                        ForEach(Array(recipe.steps.enumerated()), id: \.offset) { i, step in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(i + 1). \(step.title)").font(.body.weight(.medium))
                                IngredientList(ingredients: step.ingredients, multiplier: 1)
                            }
                        }
                    } header: {
                        Text(recipe.name).font(.headline).textCase(nil)
                    }
                }

                Section {
                } footer: {
                    Text("If you already have a recipe with this name, it is saved as a copy.")
                }
            }
            .navigationTitle(recipes.count == 1 ? Text("Received recipe") : Text("Received recipes"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).bold()
                }
            }
            .alert("Saving failed", isPresented: Binding(get: { saveError != nil },
                                                          set: { if !$0 { saveError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    private func save() {
        do {
            let saved = try model.addShared(recipes)
            dismiss()
            // Show the (first) saved recipe.
            if let first = saved.first { navigator.path = [.recipe(first)] }
        } catch {
            saveError = error.localizedDescription
        }
    }
}
