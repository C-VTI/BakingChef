import Foundation
import Testing

@Suite struct RecipeTests {
    func decode(_ json: String) throws -> [Recipe] {
        try RecipeParser.decode(Data(json.utf8))
    }

    // MARK: Durations

    @Test(arguments: [("01:30", 90), ("00:05", 5), ("26:00", 1560), (" 4:00 ", 240)])
    func parseDuration(text: String, minutes: Int) {
        #expect(DurationCoding.parse(text) == minutes)
    }

    @Test(arguments: ["00:60", "1:2:3", "abc", "", "-1:00"])
    func rejectInvalidDuration(text: String) {
        #expect(DurationCoding.parse(text) == nil)
    }

    @Test func durationString() {
        #expect(DurationCoding.string(90) == "01:30")
        #expect(DurationCoding.string(5) == "00:05")
    }

    // MARK: Parsing

    let single = """
    { "name": { "en": "Sourdough Bread", "de": "Sauerteig Brot" },
      "steps": [ { "title": "Mix", "work": "00:10", "wait": 90,
                   "ingredients": [ { "name": "Water", "amount": 400, "amountMax": 450 },
                                    { "name": "Salt", "amount": 1, "unit": "tbsp" } ] },
                 { "title": "Bake", "reminder": { "before": "00:45", "text": "Preheat" } } ] }
    """

    @Test func decodeSingleRecipe() throws {
        let recipes = try decode(single)
        #expect(recipes.count == 1)
        let r = try #require(recipes.first)
        #expect(r.id == "sourdough-bread", "ID from the English name")
        #expect(r.nameText.text(for: "de") == "Sauerteig Brot")
        #expect(r.steps[0].workMinutes == 10)
        #expect(r.steps[0].waitMinutes == 90, "plain minutes are accepted")
        #expect(r.steps[0].ingredients[0].unit == "g", "default unit")
        #expect(r.steps[0].ingredients[0].amount == 400, "an old range (amountMax) is ignored")
        #expect(r.steps[1].reminder?.minutesBefore == 45)
        #expect(r.steps[1].waitMinutes == 0)
    }

    @Test func decodeArrayAndWrapper() throws {
        let a = #"{ "id": "a", "name": "A", "steps": [ { "title": "x" } ] }"#
        let b = #"{ "id": "b", "name": "B", "steps": [ { "title": "y" } ] }"#
        #expect(try decode("[\(a), \(b)]").map(\.id) == ["a", "b"])
        #expect(try decode(#"{ "recipes": [\#(a), \#(b)] }"#).map(\.id) == ["a", "b"])
    }

    @Test func emptyIDIsDerivedFromName() throws {
        let r = try decode(#"{ "id": "", "name": "Zöpfli Brot!", "steps": [ { "title": "x" } ] }"#)
        #expect(r.first?.id == "zopfli-brot")
    }

    @Test func recipeWithoutStepsFails() {
        #expect(throws: DecodingError.self) {
            try decode(#"{ "name": "A", "steps": [] }"#)
        }
    }

    @Test func invalidDurationFails() {
        #expect(throws: DecodingError.self) {
            try decode(#"{ "name": "A", "steps": [ { "title": "x", "wait": "1h" } ] }"#)
        }
    }

    @Test func portionWeightMustBePositive() {
        #expect(throws: DecodingError.self) {
            try decode(#"{ "name": "A", "portion": { "weight": 0, "name": "x" }, "steps": [ { "title": "x" } ] }"#)
        }
    }

    @Test func errorDescriptionNamesThePath() {
        do {
            _ = try decode(#"{ "name": "A", "steps": [ { "note": "no title" } ] }"#)
            Issue.record("expected an error")
        } catch {
            #expect(RecipeParser.describe(error).contains("steps[0]"))
        }
    }

    @Test func encodeDecodeRoundTrip() throws {
        let original = try #require(try decode(single).first)
        let one = try RecipeParser.decode(RecipeParser.encode(original))
        #expect(one == [original])
        let many = try RecipeParser.decode(RecipeParser.encode([original, original]))
        #expect(many == [original, original])
    }

    @Test func encodingOmitsDefaults() throws {
        let r = Recipe(id: "x", name: "X", steps: [RecipeStep(title: "Step")])
        let json = try #require(String(data: RecipeParser.encode(r), encoding: .utf8))
        #expect(!json.contains("work") && !json.contains("wait") && !json.contains("ingredients"))
    }

    // MARK: Calculations

    @Test func totals() throws {
        let r = try #require(try decode(single).first)
        #expect(r.totalMinutes == 100)
        #expect(r.offsetMinutes(of: 1) == 100)
        #expect(r.isScheduled)
        #expect(r.steps[0].timingText != nil)
        #expect(r.steps[1].timingText == nil)
    }

    @Test func recipeWithoutWaitingTimeHasNoSchedule() {
        let r = Recipe(name: "Feed", steps: [RecipeStep(title: "Feed", workMinutes: 5)])
        #expect(!r.isScheduled)
    }

    @Test func weightAndPieces() {
        let r = Recipe(name: "Pizza", steps: [
            RecipeStep(title: "Mix", ingredients: [
                Ingredient(name: "Flour", amount: 1, unit: "kg"),
                Ingredient(name: "Water", amount: 600, unit: "ml"),
                Ingredient(name: "Salt", amount: 20),
                Ingredient(name: "Oil", amount: 2, unit: "tbsp"),   // no weight
            ]),
        ], portion: RecipePortion(weight: 200, name: "balls"))
        #expect(r.totalWeight == 1620)
        #expect(r.basePieces == 8)
    }

    @Test func ingredientKindByName() {
        func kind(_ name: LocalizedText) -> Ingredient.Kind? { Ingredient(name: name, amount: 1).kind }
        #expect(kind(LocalizedText(["en": "Flour", "de": "Mehl"])) == .flour)
        #expect(kind("Dinkelmehl") == .flour)
        #expect(kind("Semola") == .flour)
        #expect(kind("Hartweizengrieß") == .flour)
        #expect(kind("Wasser") == .water)
        #expect(kind("Meersalz") == .salt)
        #expect(kind(LocalizedText(["en": "Starter", "de": "Anstellgut"])) == nil)
        #expect(kind("Yeast") == nil)
    }

    @Test func bakersPercentages() throws {
        let r = Recipe(name: "Pizza", steps: [
            RecipeStep(title: "Levain", ingredients: [
                Ingredient(name: "Flour", amount: 40),
                Ingredient(name: "Water", amount: 40),
            ]),
            RecipeStep(title: "Mix", ingredients: [
                Ingredient(name: "Mehl", amount: 500),
                Ingredient(name: "Semola", amount: 60),
                Ingredient(name: "Wasser", amount: 0.35, unit: "l"),
                Ingredient(name: "Salz", amount: 12),
                Ingredient(name: "Oil", amount: 2, unit: "tbsp"),
            ]),
        ])
        // Flour 600 g (all steps, incl. semola), water 390 g, salt 12 g.
        let p = try #require(r.bakersPercentages)
        #expect(p.water == 65)
        #expect(p.salt == 2)

        // Without flour (or without water and salt) there are no percentages.
        #expect(Recipe(name: "x", steps: [RecipeStep(title: "x", ingredients: [Ingredient(name: "Water", amount: 1)])])
            .bakersPercentages == nil)
        #expect(Recipe(name: "x", steps: [RecipeStep(title: "x", ingredients: [Ingredient(name: "Flour", amount: 1)])])
            .bakersPercentages == nil)
    }

    @Test func amountText() {
        let water = Ingredient(name: "Water", amount: 400)
        #expect(water.amountText(multiplier: 1) == "400 g")
        #expect(water.text(multiplier: 2) == "800 g Water")
        #expect(Ingredient(name: "Eggs", amount: 2, unit: "").amountText(multiplier: 1) == "2")
    }

    @Test func slug() {
        #expect(Recipe.slug("Sauerteig Brot") == "sauerteig-brot")
        #expect(Recipe.slug("  Crème brûlée -- 2x ") == "creme-brulee-2x")
    }

    // MARK: Bundled recipes

    static let bundledFiles: [URL] = {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Recipes")
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.sorted { $0.path < $1.path }
    }()

    @Test func bundledRecipesExist() {
        #expect(Self.bundledFiles.count >= 3)
    }

    /// Every built-in recipe fits into a share link / QR code and comes back unchanged.
    @Test(arguments: RecipeTests.bundledFiles)
    func bundledRecipeAsLink(file: URL) throws {
        for r in try RecipeParser.decode(Data(contentsOf: file)) {
            let link = try RecipeLink.url(for: r)
            #expect(link.absoluteString.count <= RecipeLink.maxQRLength)
            #expect(RecipeLink.recipe(from: link) == r)
        }
    }

    // MARK: Sharing

    @Test func linkForms() throws {
        let r = Recipe(name: LocalizedText(["en": "Bread", "de": "Brot"]), steps: [RecipeStep(title: "Mix", waitMinutes: 30)])
        let web = try RecipeLink.url(for: r)
        #expect(web.absoluteString.hasPrefix("https://c-vti.github.io/BakingChef/r/#1."))
        // The web page passes the same fragment to the app.
        let app = try #require(URL(string: "bakingbread://recipe#" + (web.fragment ?? "")))
        #expect(RecipeLink.recipe(from: app) == r)
        // Other links or broken data contain no recipe.
        #expect(RecipeLink.recipe(from: URL(string: "https://example.com/r/#1.abc")!) == nil)
        #expect(RecipeLink.recipe(from: URL(string: "bakingbread://recipe#1.%21%21")!) == nil)
        #expect(RecipeLink.recipe(from: URL(string: "bakingbread://recipe#2.abc")!) == nil)
    }

    @Test func copyGetsNewIDAndNumberedName() {
        let r = Recipe(id: "pizza", name: LocalizedText(["en": "Pizza dough", "de": "Pizzateig"]), steps: [RecipeStep(title: "x")])
        let copy = r.copy(number: 2)
        #expect(copy.id == "pizza-2")
        #expect(copy.nameText.text(for: "en") == "Pizza dough (2)")
        #expect(copy.nameText.text(for: "de") == "Pizzateig (2)")
        #expect(copy.steps == r.steps)
    }

    /// Built-in recipes must parse and have English and German for every text.
    @Test(arguments: RecipeTests.bundledFiles)
    func bundledRecipeIsValidAndTranslated(file: URL) throws {
        let recipes = try RecipeParser.decode(Data(contentsOf: file))
        for r in recipes {
            var texts = [r.nameText] + [r.summaryText, r.portion?.nameText].compactMap { $0 }
            for step in r.steps {
                texts += [step.titleText, step.noteText, step.reminder?.localizedText].compactMap { $0 }
                texts += step.ingredients.map(\.nameText)
            }
            for text in texts {
                #expect(text.isTranslated(to: "en") && text.isTranslated(to: "de"),
                        "\(file.lastPathComponent): \(text.values)")
            }
        }
    }
}
