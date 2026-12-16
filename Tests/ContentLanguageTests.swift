import Foundation
import Testing

/// Server text arrives in English plus optional per-language maps. These check which one the app shows.
struct ContentLanguageTests {
    private let names = ["en": "Birthday", "vi": "Sinh nhật", "pt-BR": "Aniversário", "de": "Geburtstag"]

    @Test func picksTheAppLanguage() {
        #expect(ContentLanguage.pick(names, fallback: "Birthday", preferred: ["vi"]) == "Sinh nhật")
        #expect(ContentLanguage.pick(names, fallback: "Birthday", preferred: ["de-AT"]) == "Geburtstag")
        #expect(ContentLanguage.pick(names, fallback: "Birthday", preferred: ["pt"]) == "Aniversário")
        #expect(ContentLanguage.pick(names, fallback: "Birthday", preferred: ["PT-br"]) == "Aniversário")
    }

    @Test func fallsBackToEnglishThenThePlainField() {
        #expect(ContentLanguage.pick(names, fallback: "Birthday", preferred: ["ja"]) == "Birthday")
        #expect(ContentLanguage.pick(["vi": "Sinh nhật"], fallback: "Plain", preferred: ["fr"]) == "Plain")
        #expect(ContentLanguage.pick(nil, fallback: "Plain", preferred: ["vi"]) == "Plain")
        #expect(ContentLanguage.pick(nil, fallback: nil as String?, preferred: ["vi"]) == nil)
    }

    @Test func listsUseTheSameRules() {
        let features = ["en": ["No ads"], "ja": ["広告なし"]]
        #expect(ContentLanguage.pick(features, fallback: ["No ads"], preferred: ["ja"]) == ["広告なし"])
        #expect(ContentLanguage.pick(features, fallback: ["No ads"], preferred: ["es"]) == ["No ads"])
    }

    @Test func translationsSurviveTheDiskRoundTrip() throws {
        let json = """
        {"id":"us-christmas","title":"Christmas","titleLocalized":{"en":"Christmas","vi":"Giáng sinh"},
         "country":"US","categoryId":"holiday","mode":"countdown","repeat":"yearly","dateRule":"fixedAnnual",
         "month":12,"day":25,"sortOrder":60}
        """
        let preset = try APIDates.makeDecoder().decode(CatalogPreset.self, from: Data(json.utf8))
        #expect(preset.title == "Christmas")
        #expect(preset.titleLocalized?["vi"] == "Giáng sinh")
        let copy = try APIDates.makeDecoder().decode(CatalogPreset.self, from: APIDates.makeEncoder().encode(preset))
        #expect(copy == preset)

        let template = """
        {"id":"sunset","name":"Sunset","nameLocalized":{"en":"Sunset","ja":"サンセット"},"revision":1}
        """
        let decoded = try APIDates.makeDecoder().decode(CatalogTemplate.self, from: Data(template.utf8))
        let again = try APIDates.makeDecoder().decode(CatalogTemplate.self, from: APIDates.makeEncoder().encode(decoded))
        #expect(again.nameLocalized?["ja"] == "サンセット")
    }

    @Test func oldSyncMetaForcesOneFullDownload() throws {
        let old = #"{"catalogETag":"abc","catalogServerTime":"2026-12-01T00:00:00Z"}"#
        let meta = try APIDates.makeDecoder().decode(SyncMeta.self, from: Data(old.utf8))
        #expect(meta.needsFullSync)
        var current = meta
        current.contentVersion = SyncMeta.currentContentVersion
        #expect(!current.needsFullSync)
    }
}
