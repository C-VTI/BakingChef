import Foundation
import Testing

@Suite struct LocalizedTextTests {
    func decode(_ json: String) throws -> LocalizedText {
        try JSONDecoder().decode(LocalizedText.self, from: Data(json.utf8))
    }

    func encode(_ text: LocalizedText) throws -> String {
        String(decoding: try JSONEncoder().encode(text), as: UTF8.self)
    }

    @Test func decodePlainStringAndObject() throws {
        #expect(try decode(#""Mix""#).values == ["": "Mix"])
        #expect(try decode(#"{ "en": "Mix", "de": "Mischen" }"#).values == ["en": "Mix", "de": "Mischen"])
    }

    @Test func emptyObjectFails() {
        #expect(throws: DecodingError.self) { try decode("{}") }
    }

    @Test func encodePlainStringAsString() throws {
        #expect(try encode("Mix") == #""Mix""#)
        #expect(try encode(LocalizedText(["de": "Mischen"])) == #"{"de":"Mischen"}"#)
    }

    @Test func fallbackOrder() {
        let both = LocalizedText(["en": "Mix", "de": "Mischen"])
        #expect(both.text(for: "de") == "Mischen")
        #expect(both.text(for: "fr") == "Mix", "English as fallback")

        let regional = LocalizedText(["en": "Mix", "de-CH": "Mische"])
        #expect(regional.text(for: "de") == "Mische", "de-CH matches de")

        let plainAndDe = LocalizedText(["": "Mix", "de": "Mischen"])
        #expect(plainAndDe.text(for: "fr") == "Mix", "plain string before English")

        let onlyOther = LocalizedText(["it": "Mescolare", "fr": "Mélanger"])
        #expect(onlyOther.text(for: "de") == "Mélanger", "first language alphabetically")

        #expect(LocalizedText([:]).text(for: "en") == "")
    }

    @Test func isTranslated() {
        #expect(LocalizedText("Mix").isTranslated(to: "de"), "a plain string counts for every language")
        #expect(!LocalizedText(["en": "Mix"]).isTranslated(to: "de"))
        #expect(LocalizedText(["de-CH": "Mische"]).isTranslated(to: "de"))
    }

    @Test func isEmpty() {
        #expect(LocalizedText([:]).isEmpty)
        #expect(LocalizedText(["en": "  ", "de": ""]).isEmpty)
        #expect(!LocalizedText(["de": "x"]).isEmpty)
    }

    @Test func setTextKeepsOtherLanguages() {
        var t = LocalizedText("Mix")
        t.setText("Mischen", for: "de")
        #expect(t.text(for: "de") == "Mischen")
        #expect(t.text(for: "en") == "Mix")
    }

    // MARK: normalized

    let languages = ["en", "de"]

    @Test func sameTextInAllLanguagesBecomesPlain() {
        let t = LocalizedText(["en": "Pizza", "de": "Pizza"]).normalized(for: languages)
        #expect(t.values == ["": "Pizza"])
    }

    @Test func plainNextToTranslationFillsMissingLanguages() {
        let t = LocalizedText(["": "Mix", "de": "Mischen"]).normalized(for: languages)
        #expect(t.values == ["en": "Mix", "de": "Mischen"])
    }

    @Test func emptyEntriesAreRemoved() {
        let t = LocalizedText(["en": "Mix", "de": " "]).normalized(for: languages)
        #expect(t.values == ["en": "Mix"])
    }

    @Test func differentTextsStay() {
        let values = ["en": "Mix", "de": "Mischen"]
        #expect(LocalizedText(values).normalized(for: languages).values == values)
    }
}
