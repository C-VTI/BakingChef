import Foundation

/// A recipe packed into a link, for sharing by message or QR code.
///
/// The recipe is compact JSON, compressed (raw DEFLATE) and base64url-encoded in the URL fragment
/// after a version prefix: `…#1.<data>`. The fragment never reaches a server.
/// - `https://c-vti.github.io/BakingChef/r/#1.…` – the web page shows the recipe and opens the app
/// - `bakingbread://recipe#1.…` – opens the app directly (used by the web page's button)
enum RecipeLink {
    static let webPage = URL(string: "https://c-vti.github.io/BakingChef/r/")!
    static let scheme = "bakingbread"
    private static let version = "1."
    /// Longest link that still fits comfortably into a QR code (max. ~2'900 bytes).
    static let maxQRLength = 2_800

    static func url(for recipe: Recipe) throws -> URL {
        var components = URLComponents(url: webPage, resolvingAgainstBaseURL: false)!
        components.fragment = version + (try encode(recipe))
        return components.url!
    }

    /// The recipe in a link (web page or `bakingbread://`); nil if the link contains none.
    static func recipe(from url: URL) -> Recipe? {
        guard url.scheme == scheme || url.absoluteString.hasPrefix(webPage.absoluteString),
              let fragment = url.fragment, fragment.hasPrefix(version) else { return nil }
        return decode(String(fragment.dropFirst(version.count)))
    }

    static func encode(_ recipe: Recipe) throws -> String {
        let json = try JSONEncoder().encode(recipe)
        let compressed = try (json as NSData).compressed(using: .zlib) as Data   // raw DEFLATE
        return compressed.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func decode(_ text: String) -> Recipe? {
        var base64 = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        guard let data = Data(base64Encoded: base64),
              let json = try? (data as NSData).decompressed(using: .zlib) as Data else { return nil }
        return try? JSONDecoder().decode(Recipe.self, from: json)
    }
}

extension Recipe {
    /// A copy with a new ID and " (n)" after the name in every language, e.g. "Pizza dough (2)".
    func copy(number n: Int) -> Recipe {
        var copy = self
        copy.id = "\(id)-\(n)"
        copy.nameText.values = nameText.values.mapValues { "\($0) (\(n))" }
        return copy
    }
}
