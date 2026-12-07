"""
Tiny, dependency-free language detector for RU / KK / EN / mixed.

Idea: count "marker" words for each language and the letters that exist only
in the Kazakh alphabet (ә ғ қ ң ө ұ ү һ і). Short SMS texts are too short for
statistical detectors, but these markers work well for our three languages.
"""
from __future__ import annotations

import re

KAZAKH_LETTERS = set("әғқңөұүһі")

# Frequent function words. Brand names and loanwords (банк, карта, код) are
# deliberately absent because they appear in both Russian and Kazakh messages.
RU_MARKERS = {
    "вы", "вам", "вас", "ваш", "ваша", "ваше", "ваши", "вашего", "вашей", "мы", "это", "что",
    "для", "на", "по", "от", "из", "и", "в", "с", "к", "у", "если", "или", "нужно",
    "срочно", "пожалуйста", "будет", "был", "была", "сейчас", "чтобы", "только",
    "я", "ты", "мне", "тебе", "до", "за", "через", "как", "где", "уже", "ещё", "при",
}
KK_MARKERS = {
    "сіз", "сізге", "сізді", "сіздің", "және", "үшін", "бұл", "мен", "бар", "жоқ", "керек",
    "арқылы", "бойынша", "кейін", "дейін", "осы", "біз", "біздің", "сілтеме", "сілтемеге",
    "өтіңіз", "басыңыз", "жіберіңіз", "төлеңіз", "сәлем", "рахмет", "ақша", "шұғыл", "тез",
    "ма", "ме", "ба", "бе", "па", "пе", "ертең", "бүгін",
}
EN_MARKERS = {
    "you", "your", "the", "a", "an", "is", "are", "to", "of", "for", "and", "or", "on", "in",
    "we", "our", "please", "now", "has", "have", "been", "will", "this", "click", "here",
}

WORD_RE = re.compile(r"[a-zа-яёәғқңөұүһі]+")


# Links and placeholders are removed first: "kaspi.kz" or "<PHONE>" say nothing about language.
NOISE_RE = re.compile(r"https?://\S+|\b[\w.-]+\.[a-z]{2,}\b(?:/\S*)?|<[A-Z]+>")


def detect_language(text: str) -> str:
    """Return "ru", "kk", "en" or "mixed" for a (lower- or mixed-case) text."""
    words = WORD_RE.findall(NOISE_RE.sub(" ", text).lower())
    if not words:
        return "en"  # nothing to go on (only digits/emoji) -> English UI by default

    scores = {
        "ru": sum(w in RU_MARKERS for w in words),
        # A word with a Kazakh-only letter counts as Kazakh evidence.
        "kk": sum(w in KK_MARKERS or bool(KAZAKH_LETTERS & set(w)) for w in words),
        "en": sum(w in EN_MARKERS for w in words),
    }
    ranked = sorted(scores.items(), key=lambda kv: kv[1], reverse=True)
    (top, top_score), (_, second_score) = ranked[0], ranked[1]

    if top_score == 0:
        # No markers: decide by alphabet.
        latin = sum(w.isascii() for w in words)
        return "en" if latin > len(words) / 2 else "ru"

    # Two languages with real evidence in one SMS -> "mixed".
    # RU + KK share an alphabet and are often mixed, so one marker of each is enough;
    # anything involving English needs at least two English markers.
    second = ranked[1][0]
    needed = 1 if {top, second} == {"ru", "kk"} else 2
    if second_score >= needed and second_score >= 0.25 * top_score:
        return "mixed"
    return top
