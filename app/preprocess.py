"""
Text preprocessing and anonymisation.

PRIVACY RULE OF THIS PROJECT: the raw message text is never logged or stored.
`anonymise()` replaces personal data with placeholders, and only its output may
be written to logs, files or datasets.

    "Айгерим Б., переведите 5000 на 4400 4300 1234 5678, звоните +7 701 123 45 67"
 -> "<NAME>, переведите 5000 на <CARD>, звоните <PHONE>"

`preprocess()` = anonymise + lowercase. It is used both in training (train.py)
and at prediction time, so the model always sees text in the same form.
"""
from __future__ import annotations

import re

# Placeholders are upper-case so they stand out; preprocess() keeps them upper-case.
PLACEHOLDERS: tuple[str, ...] = ("<CARD>", "<PHONE>", "<NAME>", "<EMAIL>", "<NUM>")

# Upper/lower-case letters of the Russian + Kazakh Cyrillic alphabets, plus Latin.
UPPER = "A-ZА-ЯЁӘҒҚҢӨҰҮҺІ"
LOWER = "a-zа-яёәғқңөұүһі"

# --- Regular expressions (order matters: cards before phones before numbers) ----

# E-mail addresses.
EMAIL_RE = re.compile(r"[\w.+-]+@[\w-]+\.[\w.-]+")

# Card numbers: 13-19 digits, optionally split by spaces or dashes
# (4400 4300 1234 5678), and masked cards such as "4400 **** **** 1234" or "*1234".
CARD_RE = re.compile(
    r"(?<!\d)(?:\d[ -]?){12,18}\d(?!\d)"           # full card number
    r"|(?<!\w)\d{4}[ -]?(?:\*{4}[ -]?){1,2}\d{4}"  # 4400 **** **** 1234
    r"|(?<![\w*])\*{1,4}\d{4}(?!\d)"               # *1234 (masked tail)
)

# Phone numbers: Kazakhstan / Russia (+7 / 8 ...) and generic international.
PHONE_RE = re.compile(
    r"(?<![\w/])(?:\+7|8|7)[\s(-]*\d{3}[\s)-]*\d{3}[\s-]*\d{2}[\s-]*\d{2}(?!\d)"
    r"|(?<![\w/])\+\d[\d\s-]{8,15}\d(?!\d)"
)

# Personal names.
# 1) A capitalised word after a greeting: "Здравствуйте, Ерлан", "Dear John".
GREETINGS = (
    "здравствуйте|привет|добрый день|добрый вечер|уважаемый|уважаемая|дорогой|дорогая"
    "|сәлем|сәлеметсіз бе|құрметті|қымбатты"
    "|hello|hi|hey|dear"
)
GREETING_NAME_RE = re.compile(
    rf"(?i:\b(?:{GREETINGS}))(,?\s+)([{UPPER}][{LOWER}]+(?:\s+[{UPPER}][{LOWER}]+)?)"
)
# 2) "Имя Ф." — how Kazakh banking apps show transfer recipients ("Айгерим Б.").
NAME_INITIAL_RE = re.compile(rf"\b[{UPPER}][{LOWER}]{{2,}}\s[{UPPER}]\.")
# 3) A short list of common first names (invented examples use these too).
#    Extend it for your own data. Matching is case-insensitive, whole words only.
COMMON_NAMES = (
    "айгерим|асель|айжан|алия|динара|жанар|гульнара|мадина|аружан|сауле"
    "|ерлан|нурлан|асхат|бауыржан|данияр|ержан|арман|айбек|болат|марат|тимур|руслан"
    "|анна|мария|елена|ольга|наталья|ирина|татьяна|светлана"
    "|александр|алексей|дмитрий|сергей|андрей|иван|максим|николай"
    "|john|mary|james|anna|david|sarah|michael|emma"
)
COMMON_NAME_RE = re.compile(rf"(?<![{LOWER}{UPPER}])(?i:{COMMON_NAMES})(?![{LOWER}{UPPER}])")

# Any other long digit run (order IDs, amounts, OTP codes) -> <NUM>.
# This helps the model generalise ("код 4821" and "код 1937" look the same).
# Digits inside links (bit.ly/a1234) are left alone because of the look-behind.
NUM_RE = re.compile(r"(?<![\w/.\-])\d{4,}(?!\w)")


# Capitalised words after a greeting that are NOT personal names ("Здравствуйте, Kaspi Bank").
NOT_NAMES = {
    "kaspi", "halyk", "jusan", "forte", "freedom", "bereke", "home", "kazpost", "egov", "bank",
    "каспи", "халык", "жусан", "казпочта", "банк", "клиент", "клиенты", "уважаемый", "уважаемая",
    "дорогой", "дорогая", "құрметті", "customer", "client", "all", "team", "друзья",
}


def _replace_greeting_name(m: re.Match[str]) -> str:
    """Keep the greeting, replace the name after it — unless it is a brand/common word."""
    first_word = m.group(2).split()[0].lower()
    if first_word in NOT_NAMES:
        return m.group(0)
    return m.group(0)[: m.start(2) - m.start(0)] + "<NAME>"


def anonymise(text: str) -> str:
    """Replace e-mails, card numbers, phones, names and long numbers with placeholders.

    Case is preserved here (we need capital letters to spot names).
    """
    text = EMAIL_RE.sub("<EMAIL>", text)
    text = CARD_RE.sub("<CARD>", text)
    text = PHONE_RE.sub("<PHONE>", text)
    text = GREETING_NAME_RE.sub(_replace_greeting_name, text)
    text = NAME_INITIAL_RE.sub("<NAME>", text)
    text = COMMON_NAME_RE.sub("<NAME>", text)
    text = NUM_RE.sub("<NUM>", text)
    return text


def preprocess(text: str) -> str:
    """Anonymise, lowercase and squeeze whitespace. Placeholders stay upper-case."""
    clean = anonymise(text).lower()
    for tag in PLACEHOLDERS:
        clean = clean.replace(tag.lower(), tag)
    return re.sub(r"\s+", " ", clean).strip()
