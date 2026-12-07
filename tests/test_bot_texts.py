"""Tests for the bot's reply formatting (no Telegram connection needed)."""
from __future__ import annotations

from bot.texts import format_reply, pick_lang


def test_scam_reply_has_all_parts() -> None:
    result = {"label": "scam", "confidence": 0.873, "scam_type": "delivery",
              "reasons": ["Короткая ссылка (bit.ly) <скрывает> адрес"], "notes": []}
    reply = format_reply(result, "ru")
    assert "🔴" in reply and "87%" in reply and "доставка" in reply
    assert "&lt;скрывает&gt;" in reply          # reasons are HTML-escaped
    assert "второе мнение" in reply


def test_safe_reply_in_kazakh_and_english() -> None:
    result = {"label": "safe", "confidence": 0.9, "scam_type": None, "reasons": ["ok"], "notes": []}
    assert "🟢 Қауіпсіз" in format_reply(result, "kk")
    assert "This is a second opinion, not proof" in format_reply(result, "en")


def test_pick_lang() -> None:
    assert pick_lang("kk") == "kk" and pick_lang("en-US") == "en"
    assert pick_lang("mixed") == "ru" and pick_lang(None) == "ru"
