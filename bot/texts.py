"""
All bot texts in RU / KK / EN, plus the function that formats a /predict result.

Kept separate from bot.py (and free of aiogram imports) so it can be unit-tested
without Telegram.
"""
from __future__ import annotations

from html import escape
from typing import Any

LANGS = ("ru", "kk", "en")

HELP = (
    "🛡 <b>ScamGuard KZ</b>\n\n"
    "🇷🇺 Перешлите или вставьте подозрительное SMS или сообщение — я оценю, похоже ли оно "
    "на мошенничество, и объясню почему.\n\n"
    "🇰🇿 Күдікті SMS не хабарламаны жіберіңіз не қойыңыз — мен оның алаяқтыққа ұқсайтынын "
    "бағалап, себебін түсіндіремін.\n\n"
    "🇬🇧 Forward or paste a suspicious SMS or message — I'll estimate whether it looks like "
    "a scam and explain why.\n\n"
    "🔒 Номера карт, телефоны и имена удаляются до проверки; текст не сохраняется. / "
    "Карта, телефон нөмірлері мен есімдер өшіріледі; мәтін сақталмайды. / "
    "Card numbers, phones and names are removed; the text is not stored."
)

T: dict[str, dict[str, str]] = {
    "scam": {"ru": "🔴 Скорее всего мошенничество", "kk": "🔴 Алаяқтық болуы ықтимал",
             "en": "🔴 Likely scam"},
    "safe": {"ru": "🟢 Выглядит безопасно", "kk": "🟢 Қауіпсіз сияқты", "en": "🟢 Looks safe"},
    "confidence": {"ru": "Уверенность", "kk": "Сенімділік", "en": "Confidence"},
    "type": {"ru": "Тип", "kk": "Түрі", "en": "Type"},
    "reasons": {"ru": "Почему", "kk": "Себебі", "en": "Why"},
    "reminder": {
        "ru": "ℹ️ Это второе мнение, а не доказательство. Проверьте, связавшись с банком или "
              "отправителем напрямую.",
        "kk": "ℹ️ Бұл дәлел емес, екінші пікір ғана. Банкпен не жіберушімен тікелей "
              "байланысып тексеріңіз.",
        "en": "ℹ️ This is a second opinion, not proof. Verify with your bank or contact.",
    },
    "empty": {"ru": "Пришлите текст сообщения, которое нужно проверить.",
              "kk": "Тексеретін хабарламаның мәтінін жіберіңіз.",
              "en": "Please send the text of the message you want to check."},
    "not_text": {"ru": "Я проверяю только текст. Скопируйте текст сообщения или перешлите его.",
                 "kk": "Мен тек мәтінді тексеремін. Хабарлама мәтінін көшіріп не қайта жіберіңіз.",
                 "en": "I can only check text. Copy the message text or forward it."},
    "truncated": {"ru": "✂️ Сообщение длинное — проверены первые {n} символов.",
                  "kk": "✂️ Хабарлама ұзын — алғашқы {n} таңба тексерілді.",
                  "en": "✂️ The message is long — only the first {n} characters were checked."},
    "error": {"ru": "⚠️ Сервис проверки недоступен. Попробуйте позже.",
              "kk": "⚠️ Тексеру қызметі қолжетімсіз. Кейінірек қайталаңыз.",
              "en": "⚠️ The checking service is unavailable. Please try again later."},
}

SCAM_TYPES: dict[str, dict[str, str]] = {
    "bank_security": {"ru": "фейковая «служба безопасности банка»",
                      "kk": "жалған «банк қауіпсіздік қызметі»",
                      "en": "fake bank security call/SMS"},
    "prize_payout": {"ru": "фейковый выигрыш / выплата", "kk": "жалған ұтыс / төлем",
                     "en": "fake prize / payout"},
    "delivery": {"ru": "фейковая доставка", "kk": "жалған жеткізу", "en": "fake delivery"},
    "hijacked_account": {"ru": "взломанный аккаунт знакомого", "kk": "танысыңыздың бұзылған аккаунты",
                         "en": "friend's hijacked account"},
    "other": {"ru": "другое", "kk": "басқа", "en": "other"},
}


def pick_lang(lang: str | None) -> str:
    """Normalise a language code ("kk", "ru-RU", "mixed", None ...) to ru / kk / en."""
    code = (lang or "").lower()[:2]
    return code if code in LANGS else "ru"


def format_reply(result: dict[str, Any], lang: str) -> str:
    """Build the HTML reply for a /predict result."""
    lang = pick_lang(lang)
    lines = [f"<b>{T[result['label']][lang]}</b>",
             f"{T['confidence'][lang]}: <b>{round(result['confidence'] * 100)}%</b>"]
    if result.get("scam_type"):
        lines.append(f"{T['type'][lang]}: {SCAM_TYPES[result['scam_type']][lang]}")
    lines.append(f"\n<b>{T['reasons'][lang]}:</b>")
    lines += [f"• {escape(reason)}" for reason in result.get("reasons", [])]
    lines += [f"<i>{escape(note)}</i>" for note in result.get("notes", [])]
    lines.append(f"\n{T['reminder'][lang]}")
    return "\n".join(lines)
