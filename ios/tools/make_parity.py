"""Write Python reference verdicts for the Swift parity test.

    cd scamguard-kz && .venv/bin/python ios/tools/make_parity.py

Run after changing app/rules.py, app/preprocess.py or the model; then `swift test`.
"""
import csv, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from app.predictor import Predictor  # noqa: E402
from app.preprocess import preprocess  # noqa: E402

EXTRA = [
    "Никому не сообщайте код 4821. Kaspi.kz",
    "Мама, это мой новый номер, скинь 5000 на 4400 4300 1234 5678",
    "Your parcel is held. Pay the delivery fee at dhl-redelivery.top",
    "Сәлем! Ертең кездесеміз бе?",
    "Здравствуйте, Ерлан! Ваш заказ доставлен.",
    "Перейдите на ha1yk-bonus.kz для получения приза",
    "Сіздің картаңыз бұғатталды, тез арада bit.ly/x1 сілтемесіне өтіңіз",
]

p = Predictor()
texts = [r["text"] for r in csv.DictReader(open(ROOT / "data" / "dataset.csv"))] + EXTRA
out = []
for t in texts:
    r = p.predict(t)
    out.append({"text": t, "clean": preprocess(t), "language": r["language"], "p_model": r["model_probability"],
                "p": r["scam_probability"], "rules": r["rules_fired"], "type": r["scam_type"],
                "reasons_ru": p.predict(t, "ru")["reasons"]})
dest = ROOT / "ios" / "Packages" / "ScamGuardCore" / "Tests" / "ScamGuardCoreTests" / "parity.json"
dest.write_text(json.dumps(out, ensure_ascii=False, indent=1))
print(f"wrote {len(out)} cases to {dest}")
