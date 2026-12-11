import Foundation

/// Anonymisation + normalisation (port of app/preprocess.py).
///
/// PRIVACY RULE: the raw message is never stored. Only `preprocess(_:)` output
/// (personal data replaced with <CARD>, <PHONE>, <NAME>, <EMAIL>, <NUM>) may be
/// written to history, logs or shared with extensions.
public enum Preprocessor {
    public static let placeholders = ["<CARD>", "<PHONE>", "<NAME>", "<EMAIL>", "<NUM>"]

    static let upper = "A-ZА-ЯЁӘҒҚҢӨҰҮҺІ"
    static let lower = "a-zа-яёәғқңөұүһі"

    static let emailRe = Rx(#"[\w.+-]+@[\w-]+\.[\w.-]+"#)
    static let cardRe = Rx(
        #"(?<!\d)(?:\d[ -]?){12,18}\d(?!\d)"# +
        #"|(?<!\w)\d{4}[ -]?(?:\*{4}[ -]?){1,2}\d{4}"# +
        #"|(?<![\w*])\*{1,4}\d{4}(?!\d)"#
    )
    static let phoneRe = Rx(
        #"(?<![\w/])(?:\+7|8|7)[\s(-]*\d{3}[\s)-]*\d{3}[\s-]*\d{2}[\s-]*\d{2}(?!\d)"# +
        #"|(?<![\w/])\+\d[\d\s-]{8,15}\d(?!\d)"#
    )
    static let greetings =
        "здравствуйте|привет|добрый день|добрый вечер|уважаемый|уважаемая|дорогой|дорогая" +
        "|сәлем|сәлеметсіз бе|құрметті|қымбатты" +
        "|hello|hi|hey|dear"
    static let greetingNameRe = Rx(
        "(?i:\\b(?:\(greetings)))(,?\\s+)([\(upper)][\(lower)]+(?:\\s+[\(upper)][\(lower)]+)?)"
    )
    static let nameInitialRe = Rx("\\b[\(upper)][\(lower)]{2,}\\s[\(upper)]\\.")
    static let commonNames =
        "айгерим|асель|айжан|алия|динара|жанар|гульнара|мадина|аружан|сауле" +
        "|ерлан|нурлан|асхат|бауыржан|данияр|ержан|арман|айбек|болат|марат|тимур|руслан" +
        "|анна|мария|елена|ольга|наталья|ирина|татьяна|светлана" +
        "|александр|алексей|дмитрий|сергей|андрей|иван|максим|николай" +
        "|john|mary|james|anna|david|sarah|michael|emma"
    static let commonNameRe = Rx("(?<![\(lower)\(upper)])(?i:\(commonNames))(?![\(lower)\(upper)])")
    static let numRe = Rx(#"(?<![\w/.\-])\d{4,}(?!\w)"#)
    static let spaceRe = Rx(#"\s+"#)

    static let notNames: Set<String> = [
        "kaspi", "halyk", "jusan", "forte", "freedom", "bereke", "home", "kazpost", "egov", "bank",
        "каспи", "халык", "жусан", "казпочта", "банк", "клиент", "клиенты", "уважаемый", "уважаемая",
        "дорогой", "дорогая", "құрметті", "customer", "client", "all", "team", "друзья",
    ]

    /// Replace e-mails, cards, phones, names and long numbers with placeholders (case kept).
    public static func anonymise(_ input: String) -> String {
        var text = emailRe.replace(in: input, with: "<EMAIL>")
        text = cardRe.replace(in: text, with: "<CARD>")
        text = phoneRe.replace(in: text, with: "<PHONE>")
        text = greetingNameRe.replace(in: text) { m in
            let name = m.groups[1] ?? ""
            let first = name.split(separator: " ").first.map { String($0).lowercased() } ?? ""
            if notNames.contains(first) { return m.text }
            return String(m.text.dropLast(name.count)) + "<NAME>"
        }
        text = nameInitialRe.replace(in: text, with: "<NAME>")
        text = commonNameRe.replace(in: text, with: "<NAME>")
        text = numRe.replace(in: text, with: "<NUM>")
        return text
    }

    /// Anonymise, lowercase and squeeze whitespace. Placeholders stay upper-case.
    public static func preprocess(_ text: String) -> String {
        var clean = anonymise(text).lowercased()
        for tag in placeholders { clean = clean.replacingOccurrences(of: tag.lowercased(), with: tag) }
        return spaceRe.replace(in: clean, with: " ").trimmed
    }
}
