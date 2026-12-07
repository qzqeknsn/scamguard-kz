"""Unit tests for anonymisation, language detection and individual rules."""
from __future__ import annotations

import re

from app.language import detect_language
from app.preprocess import preprocess
from app.rules import check_rules


def test_card_number_is_anonymised() -> None:
    out = preprocess("Переведите на карту 4400 4300 1234 5678 или 4400-4300-1234-5678")
    assert out.count("<CARD>") == 2
    assert not re.search(r"\d{4}", out)


def test_masked_card_and_phone_are_anonymised() -> None:
    out = preprocess("Карта 4400 **** **** 1234, звоните +7 (701) 123-45-67 или 8 777 000 11 22")
    assert out.count("<CARD>") == 1 and out.count("<PHONE>") == 2
    assert "123-45-67" not in out


def test_names_are_anonymised() -> None:
    assert "<NAME>" in preprocess("Здравствуйте, Ерлан! Ваша заявка готова")
    assert "<NAME>" in preprocess("Перевод от Айгерим Б. на сумму 5 000 ₸")
    assert "<NAME>" in preprocess("Dear Sarah, your order is ready")
    # Bank names must survive anonymisation (rules need them).
    assert "kaspi" in preprocess("Здравствуйте, Kaspi Bank сообщает")


def test_lowercase_and_placeholders_kept() -> None:
    out = preprocess("СРОЧНО звоните +7 701 123 45 67")
    assert out == "срочно звоните <PHONE>"


def test_links_survive_preprocessing() -> None:
    assert "bit.ly/a1234b" in preprocess("Go to bit.ly/A1234B")


def test_language_detection() -> None:
    assert detect_language("Ваша карта заблокирована, позвоните в банк") == "ru"
    assert detect_language("Сіздің картаңыз бұғатталды, банкке хабарласыңыз") == "kk"
    assert detect_language("Your card has been blocked, please call the bank") == "en"
    assert detect_language("Сәлем! Я задержусь, кешке келемін") == "mixed"


def test_short_link_and_official_domain() -> None:
    assert "short_link" in {h.rule for h in check_rules("перейдите: tinyurl.com/abc")}
    # A link to the real kaspi.kz is not a signal by itself.
    rules = {h.rule for h in check_rules("подробнее в приложении kaspi.kz")}
    assert not rules & {"link", "lookalike", "short_link", "suspicious_tld"}
