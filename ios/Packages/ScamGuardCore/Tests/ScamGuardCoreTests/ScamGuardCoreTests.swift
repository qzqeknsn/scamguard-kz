import Foundation
import Testing
@testable import ScamGuardCore

struct ScamGuardCoreTests {
    let analyzer = Analyzer()

    /// Every message of the prototype's dataset must get the same verdict as the Python API.
    @Test func testParityWithPython() throws {
        let url = try #require(Bundle.module.url(forResource: "parity", withExtension: "json"))
        let rows = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [[String: Any]])
        #expect(rows.count > 70)
        for row in rows {
            let text = row["text"] as! String
            let v = analyzer.analyze(text)
            #expect(v.cleanText == row["clean"] as? String, "\(text)")
            #expect(v.language.rawValue == row["language"] as? String, "\(text)")
            #expect(v.hits.map(\.rule.rawValue) == row["rules"] as? [String], "\(text)")
            try #require(abs(v.probability - (row["p"] as! Double)) < 0.001, "\(text)")
            #expect(v.reasons(.ru) == row["reasons_ru"] as? [String], "\(text)")
        }
    }

    @Test func testAnonymisation() {
        let clean = Preprocessor.preprocess("Айгерим Б., переведите 5000 на 4400 4300 1234 5678, звоните +7 701 123 45 67")
        #expect(clean == "<NAME>, переведите <NUM> на <CARD>, звоните <PHONE>")
    }

    @Test func testBankOTPWarningIsSafe() {
        #expect(!(analyzer.analyze("Код подтверждения: 4821. Никому не сообщайте этот код.").isScam))
    }

    @Test func testLookalikeDomains() {
        #expect(Rules.inspect(link: "https://ha1yk-bonus.kz/x")?.rule == .lookalike)
        #expect(Rules.inspect(link: "bit.ly/abc")?.rule == .short_link)
        #expect(Rules.inspect(link: "promo.shop")?.rule == .suspicious_tld)
        #expect(Rules.inspect(link: "https://kaspi.kz/shop") == nil)
    }

    @Test func testBlocklistByNumberAndDomain() {
        var a = Analyzer(blockedDomains: ["evil.example"], blockedNumbers: ["77011234567"])
        #expect(a.analyze("привет", sender: "8 (701) 123-45-67").hits.first?.rule == .blocklisted)
        #expect(a.analyze("зайди на https://login.evil.example/a").isScam)
        a.blockedNumbers = []
        #expect(!(a.analyze("привет", sender: "+77011234567").isScam))
    }

    @Test func testBlockEntryParsing() {
        #expect(BlockEntry.parse("+7 (701) 123-45-67")?.value == "77011234567")
        #expect(BlockEntry.parse("https://www.Kaspi-Bonus.top/pay")?.value == "kaspi-bonus.top")
        #expect(BlockEntry.parse("просто текст") == nil)
    }

    @Test func testStoreRoundTrip() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = SharedStore(directory: dir)
        store.record(analyzer.analyze("Срочно назовите код из SMS"), source: .manual)
        #expect(store.history.count == 1)
        #expect(store.block(BlockEntry(kind: .domain, value: "evil.example")))
        #expect(!(store.block(BlockEntry(kind: .domain, value: "evil.example"))))
        let rules = try JSONSerialization.jsonObject(with: Data(contentsOf: store.contentBlockerURL)) as! [[String: Any]]
        #expect(rules.count > 100)
        store.wipe()
        #expect(store.history.isEmpty)
    }

    @Test func testEveryKeyIsTranslated() {
        for key in L10n.Key.allCases {
            for lang in AppLanguage.allCases {
                #expect(L10n.t(key, lang) != key.rawValue, "\(key) \(lang)")
            }
        }
    }

    @Test func testQuizAnswersMatchAnalyzer() {
        for item in LearnContent.quiz {
            #expect(analyzer.analyze(item.text).isScam == item.isScam, "\(item.text)")
        }
    }
}
