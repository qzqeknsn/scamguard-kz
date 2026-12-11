import Foundation

/// Language used for texts shown to the user.
public enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case ru, kk, en
    public var id: String { rawValue }
    public var displayName: String {
        switch self { case .ru: "Русский"; case .kk: "Қазақша"; case .en: "English" }
    }
    /// Picks the language of the message for reasons when the user chose "auto".
    public init(detected: DetectedLanguage) {
        switch detected { case .kk: self = .kk; case .en: self = .en; default: self = .ru }
    }
    public static var system: AppLanguage {
        let code = Locale.preferredLanguages.first?.prefix(2) ?? "ru"
        return code == "kk" ? .kk : code == "en" ? .en : .ru
    }
}

/// Identifier of a rule. Raw values match the Python prototype (rules_fired).
public enum RuleID: String, Codable, CaseIterable, Sendable {
    case link, short_link, lookalike, suspicious_tld, urgency, secret_request, prize, pay_request
    case small_fee, card_transfer, bank, security_service, courier, state, investment, hijacked
    /// iOS-only: a domain or number the user (or the built-in list) marked as scam.
    case blocklisted

    /// (weight, strong) — strong rules may raise the model probability.
    public var weight: (Double, Bool) {
        switch self {
        case .link: (0.15, false)
        case .short_link: (0.45, true)
        case .lookalike: (0.55, true)
        case .suspicious_tld: (0.35, true)
        case .urgency: (0.20, false)
        case .secret_request: (0.60, true)
        case .prize: (0.35, true)
        case .pay_request: (0.20, false)
        case .small_fee: (0.40, true)
        case .card_transfer: (0.45, true)
        case .bank: (0.10, false)
        case .security_service: (0.45, true)
        case .courier: (0.10, false)
        case .state: (0.15, false)
        case .investment: (0.50, true)
        case .hijacked: (0.50, true)
        case .blocklisted: (0.90, true)
        }
    }
}

/// One fired rule.
public struct RuleHit: Codable, Hashable, Sendable {
    public let rule: RuleID
    public let match: String

    public init(rule: RuleID, match: String) {
        self.rule = rule
        self.match = match
    }
    public var weight: Double { rule.weight.0 }
    public var strong: Bool { rule.weight.1 }

    public func reason(_ lang: AppLanguage) -> String {
        Rules.reasons[rule]![lang]!.replacingOccurrences(of: "{m}", with: match)
    }
}

public enum Rules {
    static let letters = "a-zа-яёәғқңөұүһі"

    // MARK: Keyword lists (category order matters: it is the Python dict order)
    static let keywords: [(RuleID, [String: [String]])] = [
        (.urgency, [
            "ru": ["срочн", "немедленно", "незамедлительно", "в течение 24", "в течение часа",
                   "последнее предупреждение", "заблокирован", "будет заблокирован", "блокировк",
                   "успейте", "только сегодня", "осталось"],
            "kk": ["шұғыл", "дереу", "тез арада", "жедел", "бұғатта", "бұғаттал", "соңғы ескерту",
                   "бүгін ғана", "24 сағат"],
            "en": ["urgent", "immediately", "right now", "within 24", "final notice", "last warning",
                   "suspended", "will be blocked", "act now", "expires today", "asap"],
        ]),
        (.prize, [
            "ru": ["вы выиграли", "выигрыш", "приз", "розыгрыш", "победител", "компенсаци",
                   "положена выплата", "положен возврат", "получите выплату", "получить выплату",
                   "социальная выплата", "социальную выплату", "возврат налога", "подарок",
                   "бесплатно получ", "единовременн"],
            "kk": ["ұтыс", "ұтып алдыңыз", "ұттыңыз", "сыйлық", "жүлде", "өтемақы", "төлем аласыз",
                   "әлеуметтік төлем", "ақшалай көмек", "тегін ал"],
            "en": ["you won", "you have won", "winner", "prize", "compensation", "gift card",
                   "claim your", "reward", "lottery", "refund is pending", "eligible for a payment"],
        ]),
        (.pay_request, [
            "ru": ["оплатите", "оплатить", "переведите", "перевести", "перевод на карту", "скиньте", "скинь",
                   "кинь на", "отправьте деньги", "внесите", "пополните"],
            "kk": ["төлеңіз", "төлеу керек", "аударыңыз", "ақша жіберіңіз", "ақша аударыңыз",
                   "салып жіберіңіз"],
            "en": ["pay ", "payment required", "transfer", "send money", "top up", "wire "],
        ]),
        (.small_fee, [
            "ru": ["комисси", "пошлин", "доплат", "растаможк", "таможенный сбор", "сбор за",
                   "плата за доставку", "оплатить доставку", "страховой взнос", "активаци"],
            "kk": ["комиссия", "баж", "алым", "қосымша төлем", "жеткізу ақысы", "жеткізу үшін төле"],
            "en": ["small fee", "delivery fee", "customs fee", "processing fee", "shipping fee",
                   "redelivery fee", "release fee", "activation fee"],
        ]),
        (.bank, [
            "ru": ["kaspi", "каспи", "halyk", "халык", "народный банк", "jusan", "жусан", "forte",
                   "форте", "freedom", "фридом", "центркредит", "bcc", "home credit", "хоум кредит",
                   "bereke", "береке", "отбасы", "otbasy", "сбербанк", "банк"],
            "kk": ["банкі", "банкіңіз"],
            "en": ["bank"],
        ]),
        (.security_service, [
            "ru": ["служба безопасности", "службы безопасности", "отдел безопасности",
                   "служба финансового мониторинга", "финмониторинг", "подозрительная операция",
                   "подозрительную операцию", "попытка входа", "несанкционирован"],
            "kk": ["қауіпсіздік қызметі", "қауіпсіздік бөлімі", "күдікті операция", "күдікті әрекет"],
            "en": ["security department", "security team", "fraud department",
                   "suspicious transaction", "suspicious activity", "unauthorized"],
        ]),
        (.courier, [
            "ru": ["казпочта", "kazpost", "qazpost", "cdek", "сдэк", "dhl", "курьер", "посылк",
                   "доставк", "отправлени", "склад"],
            "kk": ["қазпошта", "сәлемдеме", "жеткізу", "курьер", "сәлемдемеңіз"],
            "en": ["parcel", "package", "courier", "delivery", "shipment", "kazpost"],
        ]),
        (.state, [
            "ru": ["egov", "егов", "госуслуг", "налогов", "мвд", "полици", "кнб", "цон", "прокуратур",
                   "суд ", "акимат", "министерств", "государствен"],
            "kk": ["мемлекеттік", "салық", "полиция", "әкімдік", "министрлі", "ішкі істер"],
            "en": ["government", "tax office", "police", "ministry", "court"],
        ]),
        (.investment, [
            "ru": ["инвестируй", "инвестици", "% в день", "доход в день", "пассивный доход",
                   "криптовалют", "крипт", "гарантированный доход", "заработок без вложений"],
            "kk": ["инвестиция", "күніне", "табыс табу", "кепілдендірілген табыс", "крипто"],
            "en": ["double your", "crypto", "investment opportunity", "guaranteed profit",
                   "guaranteed return", "per day profit"],
        ]),
        (.hijacked, [
            "ru": ["займи", "одолжи", "скинь на карту", "скинь денег", "нужны деньги", "верну завтра",
                   "верну вечером", "проголосуй", "голосуй", "мой новый номер", "это мой новый"],
            "kk": ["қарызға бер", "қарыз бере тұр", "ақша салып жібер", "ақша керек", "дауыс бер",
                   "ертең қайтарам", "жаңа нөмірім"],
            "en": ["lend me", "can you send me", "vote for", "my new number", "i'll pay you back",
                   "need money"],
        ]),
    ]

    static let secretVerbs: [String: [String]] = [
        "ru": ["сообщите", "сообщить", "назовите", "назвать", "продиктуйте", "продиктовать",
               "отправьте", "отправить", "пришлите", "прислать", "скиньте", "введите", "ввести",
               "укажите", "указать", "подтвердите", "напишите", "нужен", "нужно", "требуется"],
        "kk": ["айтыңыз", "жіберіңіз", "жазыңыз", "енгізіңіз", "көрсетіңіз", "хабарлаңыз",
               "растаңыз", "беріңіз", "айтып"],
        "en": ["send", "tell", "give", "share", "provide", "enter", "confirm", "reply with", "verify"],
    ]
    static let secretNouns: [String: [String]] = [
        "ru": ["код", "смс-код", "sms-код", "cvv", "cvc", "пароль", "пин", "данные карты",
               "номер карты", "срок действия", "три цифры", "3 цифры", "логин"],
        "kk": ["код", "кодты", "құпия сөз", "құпиясөз", "пароль", "карта нөмір", "картаның деректер", "cvv"],
        "en": ["code", "otp", "cvv", "cvc", "password", "pin", "card number", "card details", "expiry"],
    ]
    static let negations = [
        "никому не", "не сообщайте", "не передавайте", "не называйте", "никогда не",
        "ешкімге", "айтпаңыз", "бермеңіз", "хабарламаңыз",
        "never", "do not share", "don't share", "do not tell", "don't tell",
    ]

    // MARK: Links
    public static let shorteners: Set<String> = [
        "bit.ly", "tinyurl.com", "goo.gl", "t.ly", "cutt.ly", "is.gd", "ow.ly", "rb.gy", "clck.ru",
        "u.to", "shorturl.at", "tiny.cc", "rebrand.ly", "s.id", "v.gd", "bit.do", "vk.cc", "qps.ru",
    ]
    public static let officialDomains: Set<String> = [
        "kaspi.kz", "halykbank.kz", "homebank.kz", "jusan.kz", "forte.kz", "ffin.kz",
        "freedombank.kz", "bcc.kz", "berekebank.kz", "homecredit.kz", "otbasybank.kz",
        "egov.kz", "gov.kz", "kazpost.kz", "post.kz", "cdek.kz",
    ]
    public static let brandTokens: Set<String> = [
        "kaspi", "halyk", "homebank", "jusan", "forte", "egov", "kazpost", "cdek", "freedom", "bereke", "otbasy",
    ]
    public static let suspiciousTLDs: Set<String> = [
        "top", "xyz", "click", "online", "site", "icu", "live", "shop", "info", "pw",
        "cc", "tk", "ml", "ga", "cf", "gq", "vip", "win", "bid", "link", "store",
    ]
    static let knownTLDs: Set<String> = suspiciousTLDs.union([
        "kz", "ru", "com", "net", "org", "ly", "me", "io", "co", "su", "biz", "app", "to", "gl", "gd",
        "at", "by", "uz", "kg", "pro", "cn", "id",
    ])
    static let urlRe = Rx(
        #"(?:https?://\S+)"# +
        #"|(?<![\w@.-])(?:www\.)?(?:[a-z0-9-]+\.)+(?:"# + knownTLDs.sorted().joined(separator: "|") + #")\b(?:/\S*)?"#
    )
    static let leet: [Character: Character] = ["0": "o", "1": "l", "3": "e", "4": "a", "5": "s", "7": "t"]

    // MARK: Compiled patterns
    static func stemPattern(_ words: [String]) -> Rx {
        let sorted = words.enumerated()
            .sorted { $0.element.count != $1.element.count ? $0.element.count > $1.element.count : $0.offset < $1.offset }
            .map { Rx.escape($0.element) }
        return Rx("(?<![\(letters)])(?:\(sorted.joined(separator: "|")))[\(letters)]*")
    }
    static func allLangs(_ table: [String: [String]]) -> [String] {
        ["ru", "kk", "en"].flatMap { table[$0] ?? [] }
    }
    static let keywordPatterns: [(RuleID, Rx)] = keywords.map { ($0.0, stemPattern(allLangs($0.1))) }
    static let secretRe: Rx = {
        let v = allLangs(secretVerbs).map(Rx.escape).joined(separator: "|")
        let n = allLangs(secretNouns).map(Rx.escape).joined(separator: "|")
        let l = letters
        return Rx(
            "(?<![\(l)])(?:\(v))[^.!?\\n]{0,40}?(?<![\(l)])(?:\(n))(?![\(l)])" +
            "|(?<![\(l)])(?:\(n))(?![\(l)])[^.!?\\n]{0,40}?(?<![\(l)])(?:\(v))" +
            "|(?<![\(l)])(?:cvv2?|cvc2?)(?![\(l)])"
        )
    }()
    static let negationRe = Rx(negations.map(Rx.escape).joined(separator: "|"))
    static let sentenceSplitRe = Rx(#"[.!?\n;]+(?:\s|$)"#)
    static let domainSplitRe = Rx("[.-]")

    // MARK: Helpers
    static func levenshtein(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        var prev = Array(0...b.count)
        for (i, ca) in a.enumerated() {
            var cur = [i + 1]
            for (j, cb) in b.enumerated() {
                cur.append(min(prev[j + 1] + 1, cur[j] + 1, prev[j] + (ca == cb ? 0 : 1)))
            }
            prev = cur
        }
        return prev[b.count]
    }

    /// 'https://www.Kaspi-bonus.kz/x' -> 'kaspi-bonus.kz' (same as Python urlparse().hostname).
    public static func domain(of url: String) -> String {
        var s = url
        if let r = s.range(of: "://") { s = String(s[r.upperBound...]) }
        if let cut = s.firstIndex(where: { "/?#".contains($0) }) { s = String(s[..<cut]) }
        if let at = s.lastIndex(of: "@") { s = String(s[s.index(after: at)...]) }
        if let colon = s.firstIndex(of: ":") { s = String(s[..<colon]) }
        s = s.lowercased()
        return s.hasPrefix("www.") ? String(s.dropFirst(4)) : s
    }

    public static func isOfficial(_ domain: String) -> Bool {
        officialDomains.contains { domain == $0 || domain.hasSuffix("." + $0) }
    }

    /// All URLs/domains found in a (lower-cased) text.
    public static func links(in text: String) -> [String] {
        urlRe.matches(in: text).map(\.text)
    }

    /// Rule (a): links, short links, look-alike domains, suspicious TLDs.
    public static func checkLinks(_ text: String) -> [RuleHit] {
        var hits: [RuleHit] = []
        for url in links(in: text) {
            let d = domain(of: url)
            if d.isEmpty || isOfficial(d) { continue }
            if shorteners.contains(d) { hits.append(RuleHit(rule: .short_link, match: d)); continue }
            hits.append(RuleHit(rule: classify(domain: d), match: d))
        }
        return hits
    }

    /// Classifies a single non-official, non-shortener domain.
    static func classify(domain d: String) -> RuleID {
        let labels = d.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        let tld = labels.last ?? ""
        let name = labels.dropLast().joined(separator: ".")
        let normalised = String(name.map { leet[$0] ?? $0 })
        let parts = domainSplitRe.split(normalised)
        let lookalike = d.hasPrefix("xn--") || brandTokens.contains { brand in
            parts.contains { p in
                p.hasPrefix(brand) || p.hasSuffix(brand) || (p.count >= 4 && levenshtein(p, brand) == 1)
            }
        }
        if lookalike { return .lookalike }
        if suspiciousTLDs.contains(tld) { return .suspicious_tld }
        return .link
    }

    /// Verdict for a single link typed into the link checker.
    public static func inspect(link raw: String) -> RuleHit? {
        let d = domain(of: raw.trimmed)
        if d.isEmpty || isOfficial(d) { return nil }
        if shorteners.contains(d) { return RuleHit(rule: .short_link, match: d) }
        return RuleHit(rule: classify(domain: d), match: d)
    }

    /// Rule (c): asks for SMS code / CVV / password (warnings are skipped).
    static func checkSecretRequest(_ text: String) -> [RuleHit] {
        for sentence in sentenceSplitRe.split(text) {
            if negationRe.contains(sentence) { continue }
            if let m = secretRe.firstMatch(in: sentence) {
                return [RuleHit(rule: .secret_request, match: m.text.trimmed)]
            }
        }
        return []
    }

    /// Run every rule over preprocessed text; one hit per rule, strongest first.
    public static func check(_ clean: String) -> [RuleHit] {
        var hits = checkLinks(clean) + checkSecretRequest(clean)
        for (rule, pattern) in keywordPatterns {
            if let m = pattern.firstMatch(in: clean) { hits.append(RuleHit(rule: rule, match: m.text.trimmed)) }
        }
        if clean.contains("<CARD>") && hits.contains(where: { $0.rule == .pay_request }) {
            hits.append(RuleHit(rule: .card_transfer, match: "<CARD>"))
        }
        var seen = Set<RuleID>()
        let unique = hits.filter { seen.insert($0.rule).inserted }
        return unique.enumerated()
            .sorted { $0.element.weight != $1.element.weight ? $0.element.weight > $1.element.weight : $0.offset < $1.offset }
            .map(\.element)
    }

    /// P = 1 − Π(1 − w) over all hits (rules-only mode).
    public static func probability(_ hits: [RuleHit]) -> Double {
        1 - hits.reduce(1.0) { $0 * (1 - $1.weight) }
    }

    /// Raise the model probability with STRONG rules (never lowers it).
    public static func boost(_ pModel: Double, _ hits: [RuleHit]) -> Double {
        1 - hits.filter(\.strong).reduce(1 - pModel) { $0 * (1 - $1.weight) }
    }

    public static func scamType(_ hits: [RuleHit]) -> ScamType {
        let fired = Set(hits.map(\.rule))
        let linkish: Set<RuleID> = [.small_fee, .pay_request, .link, .short_link, .lookalike, .suspicious_tld]
        if fired.contains(.hijacked) || (fired.contains(.card_transfer) && fired.isDisjoint(with: [.bank, .courier])) {
            return .hijacked_account
        }
        if fired.contains(.prize) { return .prize_payout }
        if fired.contains(.courier) && !fired.isDisjoint(with: linkish) { return .delivery }
        if !fired.isDisjoint(with: [.bank, .security_service, .secret_request]) { return .bank_security }
        if fired.contains(.courier) { return .delivery }
        if fired.contains(.investment) { return .investment }
        return .other
    }

    // MARK: Reasons
    static let reasons: [RuleID: [AppLanguage: String]] = [
        .link: [
            .ru: "Содержит ссылку ({m}) — не переходите по ссылкам из неожиданных сообщений",
            .kk: "Сілтеме бар ({m}) — күтпеген хабарламадағы сілтемелерді ашпаңыз",
            .en: "Contains a link ({m}) — don't open links from unexpected messages"],
        .short_link: [
            .ru: "Короткая ссылка ({m}) скрывает настоящий адрес сайта",
            .kk: "Қысқа сілтеме ({m}) сайттың нақты мекенжайын жасырады",
            .en: "Short link ({m}) hides the real website address"],
        .lookalike: [
            .ru: "Поддельный домен ({m}) похож на сайт банка или госоргана, но не является им",
            .kk: "Жалған домен ({m}) банк не мемлекеттік сайтқа ұқсайды, бірақ олар емес",
            .en: "Look-alike domain ({m}) imitates a bank or state website but is not official"],
        .suspicious_tld: [
            .ru: "Подозрительная доменная зона ({m}) — банки Казахстана используют .kz",
            .kk: "Күдікті домен аймағы ({m}) — Қазақстан банктері .kz қолданады",
            .en: "Suspicious domain zone ({m}) — Kazakh banks use .kz"],
        .urgency: [
            .ru: "Давление срочностью («{m}») — мошенники торопят, чтобы вы не успели подумать",
            .kk: "Асықтыру («{m}») — алаяқтар ойлануға уақыт бермейді",
            .en: "Urgency pressure (\"{m}\") — scammers rush you so you don't stop to think"],
        .secret_request: [
            .ru: "Просят секретные данные («{m}») — банк никогда не спрашивает код из SMS, CVV или пароль",
            .kk: "Құпия деректерді сұрайды («{m}») — банк ешқашан SMS-кодты, CVV не құпия сөзді сұрамайды",
            .en: "Asks for secret data (\"{m}\") — banks never ask for SMS codes, CVV or passwords"],
        .prize: [
            .ru: "Обещание выигрыша, компенсации или выплаты («{m}»)",
            .kk: "Ұтыс, өтемақы не төлем уәдесі («{m}»)",
            .en: "Promise of a prize, refund or payment (\"{m}\")"],
        .pay_request: [
            .ru: "Просят перевести или оплатить деньги («{m}»)",
            .kk: "Ақша аударуды не төлеуді сұрайды («{m}»)",
            .en: "Asks you to pay or send money (\"{m}\")"],
        .small_fee: [
            .ru: "Требуют «небольшую» комиссию или доплату («{m}») — частый приём мошенников",
            .kk: "«Шағын» комиссия не қосымша төлем талап етеді («{m}») — алаяқтардың жиі тәсілі",
            .en: "Asks for a \"small\" fee (\"{m}\") — a common scam trick"],
        .card_transfer: [
            .ru: "Просят перевести деньги на номер карты, указанный в сообщении",
            .kk: "Хабарламада көрсетілген карта нөміріне ақша аударуды сұрайды",
            .en: "Asks you to send money to a card number given in the message"],
        .bank: [
            .ru: "Упоминает банк ({m}) — мошенники часто выдают себя за банки",
            .kk: "Банкті атайды ({m}) — алаяқтар жиі банк атын жамылады",
            .en: "Mentions a bank ({m}) — scammers often pose as banks"],
        .security_service: [
            .ru: "Выдаёт себя за «службу безопасности» или сообщает о подозрительной операции («{m}»)",
            .kk: "«Қауіпсіздік қызметі» атынан жазады не күдікті операция туралы айтады («{m}»)",
            .en: "Poses as a \"security department\" or reports a suspicious transaction (\"{m}\")"],
        .courier: [
            .ru: "Упоминает доставку или курьера ({m}) — частая тема фейковых SMS",
            .kk: "Жеткізу не курьер туралы ({m}) — жалған SMS-тің жиі тақырыбы",
            .en: "Mentions a delivery or courier ({m}) — a common fake-SMS theme"],
        .state: [
            .ru: "Ссылается на госорган ({m}) — проверяйте через egov.kz или 1414",
            .kk: "Мемлекеттік органға сілтейді ({m}) — egov.kz не 1414 арқылы тексеріңіз",
            .en: "Refers to a state body ({m}) — verify via egov.kz or 1414"],
        .investment: [
            .ru: "Обещание лёгкого заработка или инвестиций («{m}») — классическая финансовая пирамида",
            .kk: "Оңай табыс не инвестиция уәдесі («{m}») — классикалық қаржы пирамидасы",
            .en: "Promise of easy money or investment returns (\"{m}\") — a classic Ponzi pitch"],
        .hijacked: [
            .ru: "Похоже на взломанный аккаунт знакомого («{m}») — позвоните человеку напрямую",
            .kk: "Танысыңыздың бұзылған аккаунтына ұқсайды («{m}») — адамға тікелей қоңырау шалыңыз",
            .en: "Looks like a friend's hijacked account (\"{m}\") — call the person directly"],
        .blocklisted: [
            .ru: "{m} — в вашем чёрном списке мошенников",
            .kk: "{m} — алаяқтардың қара тізіміңізде бар",
            .en: "{m} is on your scam blocklist"],
    ]
}
