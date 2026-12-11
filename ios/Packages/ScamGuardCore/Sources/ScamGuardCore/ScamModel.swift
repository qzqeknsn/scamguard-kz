import Foundation

/// On-device port of the scikit-learn pipeline from train.py:
/// TF-IDF char_wb 2-5 + TF-IDF word 1-2 (sublinear tf, l2 norm) -> LogisticRegression.
/// Weights are exported from model.joblib to model.json (see ios/tools/export_model.py).
public final class ScamModel: @unchecked Sendable {
    /// feature -> (idf, coefficient)
    private let char: [String: (Double, Double)]
    private let word: [String: (Double, Double)]
    private let intercept: Double

    public static let shared: ScamModel? = {
        guard let url = Bundle.module.url(forResource: "model", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? ScamModel(json: data)
    }()

    public init(json: Data) throws {
        guard let obj = try JSONSerialization.jsonObject(with: json) as? [String: Any],
              let b = obj["intercept"] as? Double,
              let c = obj["char"] as? [String: [Double]],
              let w = obj["word"] as? [String: [Double]] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        intercept = b
        char = c.mapValues { ($0[0], $0[1]) }
        word = w.mapValues { ($0[0], $0[1]) }
    }

    /// Probability that the (preprocessed) text is a scam, 0...1.
    public func probability(_ clean: String) -> Double {
        let text = clean.lowercased()   // TfidfVectorizer(lowercase=True) also lowercases <CARD> etc.
        let z = intercept + Self.score(Self.charNgrams(text), char) + Self.score(Self.wordNgrams(text), word)
        return 1 / (1 + exp(-z))
    }

    /// Σ coef · tfidf, with sublinear tf and l2 normalisation over in-vocabulary features.
    private static func score(_ grams: [String], _ vocab: [String: (Double, Double)]) -> Double {
        var counts: [String: Int] = [:]
        for g in grams where vocab[g] != nil { counts[g, default: 0] += 1 }
        var dot = 0.0, norm = 0.0
        for (g, n) in counts {
            let (idf, coef) = vocab[g]!
            let x = (1 + log(Double(n))) * idf
            dot += x * coef
            norm += x * x
        }
        return norm > 0 ? dot / norm.squareRoot() : 0
    }

    /// sklearn `_char_wb_ngrams` with ngram_range (2, 5).
    static func charNgrams(_ text: String) -> [String] {
        var out: [String] = []
        for token in text.split(whereSeparator: \.isWhitespace) {
            let w = Array((" " + token + " ").unicodeScalars)
            for n in 2...5 {
                var offset = 0
                out.append(gram(w, offset, n))
                while offset + n < w.count {
                    offset += 1
                    out.append(gram(w, offset, n))
                }
                if offset == 0 { break }
            }
        }
        return out
    }
    private static func gram(_ w: [Unicode.Scalar], _ start: Int, _ n: Int) -> String {
        var s = String.UnicodeScalarView()
        s.append(contentsOf: w[start..<min(start + n, w.count)])
        return String(s)
    }

    static let tokenRe = Rx(#"<?\b\w+\b>?"#)

    /// sklearn word analyzer: token_pattern `(?u)<?\b\w+\b>?`, ngram_range (1, 2).
    static func wordNgrams(_ text: String) -> [String] {
        let tokens = tokenRe.matches(in: text).map(\.text)
        guard tokens.count > 1 else { return tokens }
        var grams = tokens
        for i in 0..<(tokens.count - 1) {
            let pair: String = tokens[i] + " " + tokens[i + 1]
            grams.append(pair)
        }
        return grams
    }
}
