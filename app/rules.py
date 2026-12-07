"""
Rule layer: transparent, human-readable scam signals.

Every rule returns a RuleHit with:
  * a reason the user can read (in RU / KK / EN),
  * a weight in [0, 1] = how strongly it suggests a scam,
  * strong=True if it may raise the model's probability (see config.RULE_BOOST).

All keyword lists live in KEYWORDS below, one list per language. Matching runs
over ALL languages at once, because real messages often mix Russian and Kazakh.
Keywords are word *beginnings* (stems): "срочн" matches "срочно", "срочная".

Rules work on preprocessed text (lower-case, personal data replaced by <PHONE>,
<CARD>, <NAME>), so they never see the raw message.
"""
from __future__ import annotations

import re
from dataclasses import dataclass, field
from urllib.parse import urlparse

LETTERS = "a-zа-яёәғқңөұүһі"

# ---------------------------------------------------------------------------
# 1. Keyword lists per language
# ---------------------------------------------------------------------------
KEYWORDS: dict[str, dict[str, list[str]]] = {
    # (b) urgency / pressure
    "urgency": {
        "ru": ["срочн", "немедленно", "незамедлительно", "в течение 24", "в течение часа",
               "последнее предупреждение", "заблокирован", "будет заблокирован", "блокировк",
               "успейте", "только сегодня", "осталось"],
        "kk": ["шұғыл", "дереу", "тез арада", "жедел", "бұғатта", "бұғаттал", "соңғы ескерту",
               "бүгін ғана", "24 сағат"],
        "en": ["urgent", "immediately", "right now", "within 24", "final notice", "last warning",
               "suspended", "will be blocked", "act now", "expires today", "asap"],
    },
    # (d) prize, refund or state-payment promises
    "prize": {
        "ru": ["вы выиграли", "выигрыш", "приз", "розыгрыш", "победител", "компенсаци",
               "положена выплата", "положен возврат", "получите выплату", "получить выплату",
               "социальная выплата", "социальную выплату", "возврат налога", "подарок",
               "бесплатно получ", "единовременн"],
        "kk": ["ұтыс", "ұтып алдыңыз", "ұттыңыз", "сыйлық", "жүлде", "өтемақы", "төлем аласыз",
               "әлеуметтік төлем", "ақшалай көмек", "тегін ал"],
        "en": ["you won", "you have won", "winner", "prize", "compensation", "gift card",
               "claim your", "reward", "lottery", "refund is pending", "eligible for a payment"],
    },
    # (e) requests to send / pay money
    "pay_request": {
        "ru": ["оплатите", "оплатить", "переведите", "перевести", "перевод на карту", "скиньте", "скинь",
               "кинь на",
               "отправьте деньги", "внесите", "пополните"],
        "kk": ["төлеңіз", "төлеу керек", "аударыңыз", "ақша жіберіңіз", "ақша аударыңыз",
               "салып жіберіңіз"],
        "en": ["pay ", "payment required", "transfer", "send money", "top up", "wire "],
    },
    # (e) "small fee" tricks: the victim pays a little to "unlock" something big
    "small_fee": {
        "ru": ["комисси", "пошлин", "доплат", "растаможк", "таможенный сбор", "сбор за",
               "плата за доставку", "оплатить доставку", "страховой взнос", "активаци"],
        "kk": ["комиссия", "баж", "алым", "қосымша төлем", "жеткізу ақысы", "жеткізу үшін төле"],
        "en": ["small fee", "delivery fee", "customs fee", "processing fee", "shipping fee",
               "redelivery fee", "release fee", "activation fee"],
    },
    # (f) impersonation: banks
    "bank": {
        "ru": ["kaspi", "каспи", "halyk", "халык", "народный банк", "jusan", "жусан", "forte",
               "форте", "freedom", "фридом", "центркредит", "bcc", "home credit", "хоум кредит",
               "bereke", "береке", "отбасы", "otbasy", "сбербанк", "банк"],
        "kk": ["банкі", "банкіңіз"],
        "en": ["bank"],
    },
    # (f) impersonation: "security department" — a classic phone/SMS scam opener
    "security_service": {
        "ru": ["служба безопасности", "службы безопасности", "отдел безопасности",
               "служба финансового мониторинга", "финмониторинг", "подозрительная операция",
               "подозрительную операцию", "попытка входа", "несанкционирован"],
        "kk": ["қауіпсіздік қызметі", "қауіпсіздік бөлімі", "күдікті операция", "күдікті әрекет"],
        "en": ["security department", "security team", "fraud department",
               "suspicious transaction", "suspicious activity", "unauthorized"],
    },
    # (f) impersonation: couriers / postal services
    "courier": {
        "ru": ["казпочта", "kazpost", "qazpost", "cdek", "сдэк", "dhl", "курьер", "посылк",
               "доставк", "отправлени", "склад"],
        "kk": ["қазпошта", "сәлемдеме", "жеткізу", "курьер", "сәлемдемеңіз"],
        "en": ["parcel", "package", "courier", "delivery", "shipment", "kazpost"],
    },
    # (f) impersonation: state bodies
    "state": {
        "ru": ["egov", "егов", "госуслуг", "налогов", "мвд", "полици", "кнб", "цон", "прокуратур",
               "суд ", "акимат", "министерств", "государствен"],
        "kk": ["мемлекеттік", "салық", "полиция", "әкімдік", "министрлі", "ішкі істер"],
        "en": ["government", "tax office", "police", "ministry", "court"],
    },
    # Investment / crypto "get rich quick" offers (scam_type = other)
    "investment": {
        "ru": ["инвестируй", "инвестици", "% в день", "доход в день", "пассивный доход",
               "криптовалют", "крипт", "гарантированный доход", "заработок без вложений"],
        "kk": ["инвестиция", "күніне", "табыс табу", "кепілдендірілген табыс", "крипто"],
        "en": ["double your", "crypto", "investment opportunity", "guaranteed profit",
               "guaranteed return", "per day profit"],
    },
    # Hijacked friend's account: "lend me money", "vote for my niece"
    "hijacked": {
        "ru": ["займи", "одолжи", "скинь на карту", "скинь денег", "нужны деньги", "верну завтра",
               "верну вечером", "проголосуй", "голосуй", "мой новый номер", "это мой новый"],
        "kk": ["қарызға бер", "қарыз бере тұр", "ақша салып жібер", "ақша керек", "дауыс бер",
               "ертең қайтарам", "жаңа нөмірім"],
        "en": ["lend me", "can you send me", "vote for", "my new number", "i'll pay you back",
               "need money"],
    },
}

# (c) Requests for secret data: a REQUEST verb near a SECRET noun.
SECRET_VERBS: dict[str, list[str]] = {
    "ru": ["сообщите", "сообщить", "назовите", "назвать", "продиктуйте", "продиктовать",
           "отправьте", "отправить", "пришлите", "прислать", "скиньте", "введите", "ввести",
           "укажите", "указать", "подтвердите", "напишите", "нужен", "нужно", "требуется"],
    "kk": ["айтыңыз", "жіберіңіз", "жазыңыз", "енгізіңіз", "көрсетіңіз", "хабарлаңыз",
           "растаңыз", "беріңіз", "айтып"],
    "en": ["send", "tell", "give", "share", "provide", "enter", "confirm", "reply with",
           "verify"],
}
SECRET_NOUNS: dict[str, list[str]] = {
    "ru": ["код", "смс-код", "sms-код", "cvv", "cvc", "пароль", "пин", "данные карты",
           "номер карты", "срок действия", "три цифры", "3 цифры", "логин"],
    "kk": ["код", "кодты", "құпия сөз", "құпиясөз", "пароль", "карта нөмір", "картаның деректер",
           "cvv"],
    "en": ["code", "otp", "cvv", "cvc", "password", "pin", "card number", "card details",
           "expiry"],
}
# A sentence containing one of these is a WARNING ("never share your code"),
# which genuine banks send, so the secret-data rule is skipped for it.
NEGATIONS: list[str] = [
    "никому не", "не сообщайте", "не передавайте", "не называйте", "никогда не",
    "ешкімге", "айтпаңыз", "бермеңіз", "хабарламаңыз",
    "never", "do not share", "don't share", "do not tell", "don't tell",
]

# ---------------------------------------------------------------------------
# 2. Link knowledge (a)
# ---------------------------------------------------------------------------
SHORTENERS = {
    "bit.ly", "tinyurl.com", "goo.gl", "t.ly", "cutt.ly", "is.gd", "ow.ly", "rb.gy", "clck.ru",
    "u.to", "shorturl.at", "tiny.cc", "rebrand.ly", "s.id", "v.gd", "bit.do", "vk.cc", "qps.ru",
}
# Official domains (a link to these or their sub-domains is not suspicious by itself).
OFFICIAL_DOMAINS = {
    "kaspi.kz", "halykbank.kz", "homebank.kz", "jusan.kz", "forte.kz", "ffin.kz",
    "freedombank.kz", "bcc.kz", "berekebank.kz", "homecredit.kz", "otbasybank.kz",
    "egov.kz", "gov.kz", "kazpost.kz", "post.kz", "cdek.kz",
}
# Brand tokens that scammers copy into fake domains (kaspi-bonus.kz, ha1yk.top ...).
BRAND_TOKENS = {"kaspi", "halyk", "homebank", "jusan", "forte", "egov", "kazpost", "cdek",
                "freedom", "bereke", "otbasy"}
SUSPICIOUS_TLDS = {"top", "xyz", "click", "online", "site", "icu", "live", "shop", "info", "pw",
                   "cc", "tk", "ml", "ga", "cf", "gq", "vip", "win", "bid", "link", "store"}
KNOWN_TLDS = SUSPICIOUS_TLDS | {"kz", "ru", "com", "net", "org", "ly", "me", "io", "co", "su",
                                "biz", "app", "to", "gl", "gd", "at", "by", "uz", "kg", "pro",
                                "cn", "id"}
URL_RE = re.compile(
    r"(?:https?://\S+)"                                        # anything with a scheme
    r"|(?<![\w@.-])(?:www\.)?(?:[a-z0-9-]+\.)+(?:" + "|".join(sorted(KNOWN_TLDS)) + r")\b(?:/\S*)?"
)
# Digits that scammers use instead of letters: ha1yk -> halyk, kasp1 -> kaspi.
LEET = str.maketrans({"0": "o", "1": "l", "3": "e", "4": "a", "5": "s", "7": "t"})


# ---------------------------------------------------------------------------
# 3. Human-readable reasons. {m} = the text fragment that triggered the rule.
# ---------------------------------------------------------------------------
REASONS: dict[str, dict[str, str]] = {
    "link": {
        "ru": "Содержит ссылку ({m}) — не переходите по ссылкам из неожиданных сообщений",
        "kk": "Сілтеме бар ({m}) — күтпеген хабарламадағы сілтемелерді ашпаңыз",
        "en": "Contains a link ({m}) — don't open links from unexpected messages",
    },
    "short_link": {
        "ru": "Короткая ссылка ({m}) скрывает настоящий адрес сайта",
        "kk": "Қысқа сілтеме ({m}) сайттың нақты мекенжайын жасырады",
        "en": "Short link ({m}) hides the real website address",
    },
    "lookalike": {
        "ru": "Поддельный домен ({m}) похож на сайт банка или госоргана, но не является им",
        "kk": "Жалған домен ({m}) банк не мемлекеттік сайтқа ұқсайды, бірақ олар емес",
        "en": "Look-alike domain ({m}) imitates a bank or state website but is not official",
    },
    "suspicious_tld": {
        "ru": "Подозрительная доменная зона ({m}) — банки Казахстана используют .kz",
        "kk": "Күдікті домен аймағы ({m}) — Қазақстан банктері .kz қолданады",
        "en": "Suspicious domain zone ({m}) — Kazakh banks use .kz",
    },
    "urgency": {
        "ru": "Давление срочностью («{m}») — мошенники торопят, чтобы вы не успели подумать",
        "kk": "Асықтыру («{m}») — алаяқтар ойлануға уақыт бермейді",
        "en": "Urgency pressure (\"{m}\") — scammers rush you so you don't stop to think",
    },
    "secret_request": {
        "ru": "Просят секретные данные («{m}») — банк никогда не спрашивает код из SMS, CVV или пароль",
        "kk": "Құпия деректерді сұрайды («{m}») — банк ешқашан SMS-кодты, CVV не құпия сөзді сұрамайды",
        "en": "Asks for secret data (\"{m}\") — banks never ask for SMS codes, CVV or passwords",
    },
    "prize": {
        "ru": "Обещание выигрыша, компенсации или выплаты («{m}»)",
        "kk": "Ұтыс, өтемақы не төлем уәдесі («{m}»)",
        "en": "Promise of a prize, refund or payment (\"{m}\")",
    },
    "pay_request": {
        "ru": "Просят перевести или оплатить деньги («{m}»)",
        "kk": "Ақша аударуды не төлеуді сұрайды («{m}»)",
        "en": "Asks you to pay or send money (\"{m}\")",
    },
    "small_fee": {
        "ru": "Требуют «небольшую» комиссию или доплату («{m}») — частый приём мошенников",
        "kk": "«Шағын» комиссия не қосымша төлем талап етеді («{m}») — алаяқтардың жиі тәсілі",
        "en": "Asks for a \"small\" fee (\"{m}\") — a common scam trick",
    },
    "card_transfer": {
        "ru": "Просят перевести деньги на номер карты, указанный в сообщении",
        "kk": "Хабарламада көрсетілген карта нөміріне ақша аударуды сұрайды",
        "en": "Asks you to send money to a card number given in the message",
    },
    "bank": {
        "ru": "Упоминает банк ({m}) — мошенники часто выдают себя за банки",
        "kk": "Банкті атайды ({m}) — алаяқтар жиі банк атын жамылады",
        "en": "Mentions a bank ({m}) — scammers often pose as banks",
    },
    "security_service": {
        "ru": "Выдаёт себя за «службу безопасности» или сообщает о подозрительной операции («{m}»)",
        "kk": "«Қауіпсіздік қызметі» атынан жазады не күдікті операция туралы айтады («{m}»)",
        "en": "Poses as a \"security department\" or reports a suspicious transaction (\"{m}\")",
    },
    "courier": {
        "ru": "Упоминает доставку или курьера ({m}) — частая тема фейковых SMS",
        "kk": "Жеткізу не курьер туралы ({m}) — жалған SMS-тің жиі тақырыбы",
        "en": "Mentions a delivery or courier ({m}) — a common fake-SMS theme",
    },
    "state": {
        "ru": "Ссылается на госорган ({m}) — проверяйте через egov.kz или 1414",
        "kk": "Мемлекеттік органға сілтейді ({m}) — egov.kz не 1414 арқылы тексеріңіз",
        "en": "Refers to a state body ({m}) — verify via egov.kz or 1414",
    },
    "investment": {
        "ru": "Обещание лёгкого заработка или инвестиций («{m}») — классическая финансовая пирамида",
        "kk": "Оңай табыс не инвестиция уәдесі («{m}») — классикалық қаржы пирамидасы",
        "en": "Promise of easy money or investment returns (\"{m}\") — a classic Ponzi pitch",
    },
    "hijacked": {
        "ru": "Похоже на взломанный аккаунт знакомого («{m}») — позвоните человеку напрямую",
        "kk": "Танысыңыздың бұзылған аккаунтына ұқсайды («{m}») — адамға тікелей қоңырау шалыңыз",
        "en": "Looks like a friend's hijacked account (\"{m}\") — call the person directly",
    },
}

# Weight of each rule and whether it is "strong" (allowed to raise the model score).
RULE_WEIGHTS: dict[str, tuple[float, bool]] = {
    "link": (0.15, False),
    "short_link": (0.45, True),
    "lookalike": (0.55, True),
    "suspicious_tld": (0.35, True),
    "urgency": (0.20, False),
    "secret_request": (0.60, True),
    "prize": (0.35, True),
    "pay_request": (0.20, False),
    "small_fee": (0.40, True),
    "card_transfer": (0.45, True),
    "bank": (0.10, False),
    "security_service": (0.45, True),
    "courier": (0.10, False),
    "state": (0.15, False),
    "investment": (0.50, True),
    "hijacked": (0.50, True),
}


@dataclass
class RuleHit:
    """One fired rule."""

    rule: str                 # key from RULE_WEIGHTS / REASONS
    match: str                # fragment of the (anonymised) text that triggered it
    weight: float = 0.0
    strong: bool = False
    meta: dict[str, str] = field(default_factory=dict)

    def reason(self, lang: str) -> str:
        """Human-readable explanation in "ru", "kk" or "en" ("mixed" -> Russian)."""
        lang = lang if lang in ("ru", "kk", "en") else "ru"
        return REASONS[self.rule][lang].format(m=self.match)


# ---------------------------------------------------------------------------
# 4. Helpers
# ---------------------------------------------------------------------------
def _stem_pattern(words: list[str]) -> re.Pattern[str]:
    """Regex that matches any of `words` at the START of a word.

    The rest of the word is included in the match, so the reason quotes what the
    user actually saw ("срочно", not the stem "срочн").
    """
    alternatives = "|".join(re.escape(w) for w in sorted(words, key=len, reverse=True))
    return re.compile(rf"(?<![{LETTERS}])(?:{alternatives})[{LETTERS}]*")


def _all_langs(table: dict[str, list[str]]) -> list[str]:
    return [w for words in table.values() for w in words]


# Pre-compiled patterns (built once at import time).
KEYWORD_PATTERNS = {cat: _stem_pattern(_all_langs(table)) for cat, table in KEYWORDS.items()}
_VERBS = "|".join(re.escape(v) for v in _all_langs(SECRET_VERBS))
_NOUNS = "|".join(re.escape(n) for n in _all_langs(SECRET_NOUNS))
SECRET_RE = re.compile(
    rf"(?<![{LETTERS}])(?:{_VERBS})[^.!?\n]{{0,40}}?(?<![{LETTERS}])(?:{_NOUNS})(?![{LETTERS}])"
    rf"|(?<![{LETTERS}])(?:{_NOUNS})(?![{LETTERS}])[^.!?\n]{{0,40}}?(?<![{LETTERS}])(?:{_VERBS})"
    rf"|(?<![{LETTERS}])(?:cvv2?|cvc2?)(?![{LETTERS}])"      # CVV mentioned at all
)
NEGATION_RE = re.compile("|".join(re.escape(n) for n in NEGATIONS))


def _levenshtein(a: str, b: str) -> int:
    """Edit distance (number of single-letter changes) between two short strings."""
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        cur = [i]
        for j, cb in enumerate(b, 1):
            cur.append(min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (ca != cb)))
        prev = cur
    return prev[-1]


def _domain_of(url: str) -> str:
    """'https://www.Kaspi-bonus.kz/x' -> 'kaspi-bonus.kz'."""
    if "://" not in url:
        url = "http://" + url
    host = (urlparse(url).hostname or "").lower()
    return host[4:] if host.startswith("www.") else host


def _is_official(domain: str) -> bool:
    return any(domain == d or domain.endswith("." + d) for d in OFFICIAL_DOMAINS)


def check_links(text: str) -> list[RuleHit]:
    """Rule (a): links, short links, look-alike domains, suspicious TLDs."""
    hits: list[RuleHit] = []
    for m in URL_RE.finditer(text):
        domain = _domain_of(m.group(0))
        if not domain or _is_official(domain):
            continue  # a link to the real kaspi.kz is fine on its own
        if domain in SHORTENERS:
            hits.append(RuleHit("short_link", domain))
            continue

        labels = domain.split(".")
        tld, name = labels[-1], ".".join(labels[:-1])
        normalised = name.translate(LEET)
        parts = re.split(r"[.-]", normalised)
        # Look-alike if: punycode (xn--, fake Cyrillic letters), a part that starts or
        # ends with a brand ("kaspi-bonus", "mykaspi"), or a brand with one typo ("kaspl").
        lookalike = domain.startswith("xn--") or any(
            p.startswith(brand) or p.endswith(brand) or (len(p) >= 4 and _levenshtein(p, brand) == 1)
            for brand in BRAND_TOKENS
            for p in parts
        )
        if lookalike:
            hits.append(RuleHit("lookalike", domain))
        elif tld in SUSPICIOUS_TLDS:
            hits.append(RuleHit("suspicious_tld", domain))
        else:
            hits.append(RuleHit("link", domain))
    return hits


def check_secret_request(text: str) -> list[RuleHit]:
    """Rule (c): asks for SMS code / CVV / password / card data (warnings skipped)."""
    for sentence in re.split(r"[.!?\n;]+(?:\s|$)", text):
        if NEGATION_RE.search(sentence):
            continue  # "никому не сообщайте код" is advice, not a request
        m = SECRET_RE.search(sentence)
        if m:
            return [RuleHit("secret_request", m.group(0).strip())]
    return []


# ---------------------------------------------------------------------------
# 5. Public API used by app/predictor.py
# ---------------------------------------------------------------------------
def check_rules(clean_text: str) -> list[RuleHit]:
    """Run every rule over preprocessed text; return the hits (one per rule at most)."""
    hits = check_links(clean_text) + check_secret_request(clean_text)
    for category, pattern in KEYWORD_PATTERNS.items():
        m = pattern.search(clean_text)
        if m:
            hits.append(RuleHit(category, m.group(0).strip()))

    # Combination: "send/pay" + a card number in the same message.
    if "<CARD>" in clean_text and any(h.rule == "pay_request" for h in hits):
        hits.append(RuleHit("card_transfer", "<CARD>"))

    # Keep only the first hit of each rule, then attach weights.
    unique: dict[str, RuleHit] = {}
    for hit in hits:
        unique.setdefault(hit.rule, hit)
    for hit in unique.values():
        hit.weight, hit.strong = RULE_WEIGHTS[hit.rule]
    # Strongest signals first, so the most important reason is shown on top.
    return sorted(unique.values(), key=lambda h: h.weight, reverse=True)


def rules_probability(hits: list[RuleHit]) -> float:
    """Scam probability from rules alone (used when there is no model).

    Treat each rule as independent evidence: P = 1 - Π(1 - weight).
    """
    p_safe = 1.0
    for hit in hits:
        p_safe *= 1.0 - hit.weight
    return 1.0 - p_safe


def boost(p_model: float, hits: list[RuleHit]) -> float:
    """Raise the model probability when STRONG rules fire (never lowers it)."""
    p_safe = 1.0 - p_model
    for hit in hits:
        if hit.strong:
            p_safe *= 1.0 - hit.weight
    return 1.0 - p_safe


def guess_scam_type(hits: list[RuleHit]) -> str:
    """Map fired rules to a scam category (only called for messages labelled scam)."""
    fired = {h.rule for h in hits}
    if "hijacked" in fired or ("card_transfer" in fired and not fired & {"bank", "courier"}):
        return "hijacked_account"
    if "prize" in fired:
        return "prize_payout"
    if "courier" in fired and fired & {"small_fee", "pay_request", "link", "short_link",
                                       "lookalike", "suspicious_tld"}:
        return "delivery"
    if fired & {"bank", "security_service", "secret_request"}:
        return "bank_security"
    if "courier" in fired:
        return "delivery"
    return "other"
