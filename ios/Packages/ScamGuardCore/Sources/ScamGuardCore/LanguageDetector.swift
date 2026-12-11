import Foundation

/// Message language as detected from the text.
public enum DetectedLanguage: String, Codable, Sendable {
    case ru, kk, en, mixed
}

/// Tiny RU / KK / EN / mixed detector (port of app/language.py).
public enum LanguageDetector {
    static let kazakhLetters: Set<Character> = Set("әғқңөұүһі")
    static let ru: Set<String> = [
        "вы", "вам", "вас", "ваш", "ваша", "ваше", "ваши", "вашего", "вашей", "мы", "это", "что",
        "для", "на", "по", "от", "из", "и", "в", "с", "к", "у", "если", "или", "нужно",
        "срочно", "пожалуйста", "будет", "был", "была", "сейчас", "чтобы", "только",
        "я", "ты", "мне", "тебе", "до", "за", "через", "как", "где", "уже", "ещё", "при",
    ]
    static let kk: Set<String> = [
        "сіз", "сізге", "сізді", "сіздің", "және", "үшін", "бұл", "мен", "бар", "жоқ", "керек",
        "арқылы", "бойынша", "кейін", "дейін", "осы", "біз", "біздің", "сілтеме", "сілтемеге",
        "өтіңіз", "басыңыз", "жіберіңіз", "төлеңіз", "сәлем", "рахмет", "ақша", "шұғыл", "тез",
        "ма", "ме", "ба", "бе", "па", "пе", "ертең", "бүгін",
    ]
    static let en: Set<String> = [
        "you", "your", "the", "a", "an", "is", "are", "to", "of", "for", "and", "or", "on", "in",
        "we", "our", "please", "now", "has", "have", "been", "will", "this", "click", "here",
    ]
    static let wordRe = Rx("[a-zа-яёәғқңөұүһі]+")
    static let noiseRe = Rx(#"https?://\S+|\b[\w.-]+\.[a-z]{2,}\b(?:/\S*)?|<[A-Z]+>"#)

    public static func detect(_ text: String) -> DetectedLanguage {
        let words = wordRe.matches(in: noiseRe.replace(in: text, with: " ").lowercased()).map(\.text)
        if words.isEmpty { return .en }

        let scores: [(DetectedLanguage, Int)] = [
            (.ru, words.filter { ru.contains($0) }.count),
            (.kk, words.filter { kk.contains($0) || !kazakhLetters.isDisjoint(with: Set($0)) }.count),
            (.en, words.filter { en.contains($0) }.count),
        ]
        // Stable sort by score, descending (same tie order as Python: ru, kk, en).
        let ranked = scores.enumerated()
            .sorted { $0.element.1 != $1.element.1 ? $0.element.1 > $1.element.1 : $0.offset < $1.offset }
            .map(\.element)
        let (top, topScore) = ranked[0]
        let (second, secondScore) = ranked[1]

        if topScore == 0 {
            let latin = words.filter { $0.unicodeScalars.allSatisfy(\.isASCII) }.count
            return Double(latin) > Double(words.count) / 2 ? .en : .ru
        }
        let needed = Set([top, second]) == Set([.ru, .kk]) ? 1 : 2
        if secondScore >= needed && Double(secondScore) >= 0.25 * Double(topScore) { return .mixed }
        return top
    }
}
