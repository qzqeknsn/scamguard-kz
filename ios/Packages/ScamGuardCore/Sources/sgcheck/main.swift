import Foundation
import ScamGuardCore

// Usage:
//   swift run sgcheck "Срочно назовите код из SMS"
//   swift run sgcheck --parity Tests/ScamGuardCoreTests/parity.json
let args = Array(CommandLine.arguments.dropFirst())

if args.first == "--parity", args.count == 2 {
    let data = try Data(contentsOf: URL(fileURLWithPath: args[1]))
    let rows = try JSONSerialization.jsonObject(with: data) as! [[String: Any]]
    let analyzer = Analyzer()
    var failures = 0, maxDiff = 0.0
    for row in rows {
        let text = row["text"] as! String
        let v = analyzer.analyze(text)
        var problems: [String] = []
        if v.cleanText != row["clean"] as! String { problems.append("clean: \(v.cleanText) != \(row["clean"]!)") }
        if v.language.rawValue != row["language"] as! String { problems.append("lang \(v.language) != \(row["language"]!)") }
        let rules = v.hits.map(\.rule.rawValue)
        if rules != row["rules"] as! [String] { problems.append("rules \(rules) != \(row["rules"]!)") }
        let pm = row["p_model"] as! Double, p = row["p"] as! Double
        let d = max(abs((v.modelProbability ?? -1) - pm), abs(v.probability - p))
        maxDiff = max(maxDiff, d)
        if d > 0.001 { problems.append(String(format: "p %.4f/%.4f vs %.4f/%.4f", v.modelProbability ?? -1, v.probability, pm, p)) }
        let type = v.scamType.map { $0 == .investment ? "other" : $0.rawValue }
        if type != row["type"] as? String { problems.append("type \(type ?? "nil") != \(row["type"] ?? "nil")") }
        if v.reasons(.ru) != row["reasons_ru"] as! [String] { problems.append("reasons differ") }
        if !problems.isEmpty {
            failures += 1
            print("✗ \(text.prefix(70))\n   " + problems.joined(separator: "\n   "))
        }
    }
    print("\(rows.count - failures)/\(rows.count) match Python, max |Δp| = \(String(format: "%.6f", maxDiff))")
    exit(failures == 0 ? 0 : 1)
}

let text = args.joined(separator: " ")
let v = Analyzer().analyze(text)
print("\(L10n.levelName(v.level, .ru)) — p=\(String(format: "%.3f", v.probability)) model=\(v.modelProbability.map { String(format: "%.3f", $0) } ?? "-") lang=\(v.language)")
if let t = v.scamType { print("Тип: \(L10n.typeName(t, .ru))") }
v.reasons(.ru).forEach { print(" • \($0)") }
print("clean: \(v.cleanText)")
