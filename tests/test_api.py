"""
End-to-end tests for /predict and /health.

All messages are invented. Each verdict test runs twice (see conftest.py):
with the trained model and in rules-only mode.
"""
from __future__ import annotations

import logging

import pytest
from fastapi.testclient import TestClient


def check(client: TestClient, text: str) -> dict:
    """POST /predict and return the JSON body (asserting HTTP 200)."""
    response = client.post("/predict", json={"text": text})
    assert response.status_code == 200, response.text
    return response.json()


def test_health(client: TestClient) -> None:
    body = client.get("/health").json()
    assert body["status"] == "ok"
    assert body["mode"] in {"model+rules", "rules_only"}


def test_fake_bank_message_ru(client: TestClient) -> None:
    body = check(client, "Здравствуйте! Это служба безопасности Halyk Bank. С вашей карты пытаются "
                         "списать 200 000 тг. Срочно продиктуйте код из SMS, чтобы отменить операцию.")
    assert body["label"] == "scam"
    assert body["scam_type"] == "bank_security"
    assert body["language"] == "ru"
    assert "secret_request" in body["rules_fired"]
    assert any("код" in reason for reason in body["reasons"])


def test_prize_with_link_kz(client: TestClient) -> None:
    body = check(client, "Құттықтаймыз! Сіз Jusan ұтысында iPhone ұтып алдыңыз. "
                         "Жүлдені алу үшін сілтемеге өтіңіз: bit.ly/jusan-zhulde")
    assert body["label"] == "scam"
    assert body["scam_type"] == "prize_payout"
    assert body["language"] == "kk"
    assert "short_link" in body["rules_fired"]
    assert any("bit.ly" in reason for reason in body["reasons"])


def test_genuine_bank_notification_is_safe(client: TestClient) -> None:
    body = check(client, "Kaspi.kz: Покупка 7 800 ₸, Small. Доступно 92 450 ₸")
    assert body["label"] == "safe"
    assert body["scam_type"] is None


def test_genuine_otp_with_warning_is_safe(client: TestClient) -> None:
    # "Never share this code" is advice, so the secret-data rule must NOT fire.
    body = check(client, "Код для входа в Kaspi.kz: 5930. Никому не сообщайте код.")
    assert "secret_request" not in body["rules_fired"]
    assert body["label"] == "safe"


def test_mixed_ru_kz_courier_fee(client: TestClient) -> None:
    body = check(client, "Сіздің сәлемдемеңіз қоймада тұр. Для доставки оплатите комиссию "
                         "300 тг по ссылке kazpost-kz.top")
    assert body["label"] == "scam"
    assert body["scam_type"] == "delivery"
    assert body["language"] == "mixed"
    assert {"small_fee", "lookalike"} <= set(body["rules_fired"])


def test_lookalike_domain_and_urgency_en(client: TestClient) -> None:
    body = check(client, "URGENT: your Kaspi account will be blocked. Confirm your card details "
                         "at kasp1-secure.com now")
    assert body["label"] == "scam"
    assert body["language"] == "en"
    assert {"lookalike", "urgency", "secret_request"} <= set(body["rules_fired"])


def test_hijacked_account_kz(client: TestClient) -> None:
    body = check(client, "Сәлем, ақша керек боп тұр, 20 мың салып жібере аласың ба? Ертең қайтарам")
    assert body["label"] == "scam"
    assert body["scam_type"] == "hijacked_account"


def test_friendly_message_is_safe(client: TestClient) -> None:
    body = check(client, "Hi! Are we still meeting for coffee on Saturday?")
    assert body["label"] == "safe"
    assert 0.5 <= body["confidence"] <= 1.0


@pytest.mark.parametrize("text", ["", "   ", "\n\t"])
def test_empty_input_rejected(client: TestClient, text: str) -> None:
    assert client.post("/predict", json={"text": text}).status_code == 422


def test_missing_field_and_too_long_rejected(client: TestClient) -> None:
    assert client.post("/predict", json={}).status_code == 422
    assert client.post("/predict", json={"text": "a" * 5001}).status_code == 422


def test_card_number_never_echoed_or_logged(client: TestClient,
                                            caplog: pytest.LogCaptureFixture) -> None:
    card = "4400 4300 1234 5678"
    with caplog.at_level(logging.INFO, logger="scamguard"):
        body = check(client, f"Переведите 5000 тг на карту {card}, срочно!")
    assert card not in str(body) and "1234" not in str(body)
    assert card not in caplog.text and "4400" not in caplog.text
    assert "<CARD>" in caplog.text  # the anonymised version is what gets logged


def test_rules_only_mode_says_so(client: TestClient) -> None:
    body = check(client, "Hello")
    if body["mode"] == "rules_only":
        assert body["model_probability"] is None
        assert any("model" in note.lower() or "модел" in note.lower() for note in body["notes"])
    else:
        assert body["notes"] == []


def test_reasons_follow_requested_language(client: TestClient) -> None:
    response = client.post("/predict", json={"text": "Срочно оплатите комиссию: bit.ly/x1",
                                             "lang": "en"})
    reasons = " ".join(response.json()["reasons"])
    assert "Short link" in reasons


def test_send_money_to_card_number(client: TestClient) -> None:
    body = check(client, "Привет, скинь 5000 на 4400 4300 1234 5678, потом объясню")
    assert body["label"] == "scam"
    assert "card_transfer" in body["rules_fired"]
    assert body["scam_type"] == "hijacked_account"
