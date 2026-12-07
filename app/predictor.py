"""
Prediction logic: preprocessing -> rules -> model -> final verdict.

    raw text
      │  preprocess()           anonymise + lowercase (raw text is dropped here)
      ▼
    clean text ──► check_rules() ──► reasons + strong-rule boost
      │
      ▼
    model.predict_proba()   (TF-IDF + LogisticRegression, or optional transformer)
      │
      ▼
    p_final = boost(p_model, rules)  →  label = scam if p_final >= THRESHOLD
"""
from __future__ import annotations

import logging
from typing import Any, Protocol

import joblib

from app import config
from app.language import detect_language
from app.preprocess import preprocess
from app.rules import RuleHit, boost, check_rules, guess_scam_type, rules_probability

log = logging.getLogger("scamguard")


class ProbaModel(Protocol):
    """Anything with a scikit-learn style predict_proba (sklearn pipeline or transformer)."""

    def predict_proba(self, texts: list[str]) -> Any: ...


NOTES = {
    "rules_only": {
        "ru": "Модель не найдена (model.joblib) — проверка только по правилам.",
        "kk": "Модель табылмады (model.joblib) — тек ережелер бойынша тексерілді.",
        "en": "Model not found (model.joblib) — rules-only check.",
    },
    "no_signals": {
        "ru": "Явных признаков мошенничества не найдено.",
        "kk": "Алаяқтықтың айқын белгілері табылмады.",
        "en": "No obvious scam signals found.",
    },
}


class Predictor:
    """Loads the model once and classifies messages."""

    def __init__(self) -> None:
        self.model: ProbaModel | None = None
        self.model_name: str = "none"
        self.load_model()

    def load_model(self) -> None:
        """Load transformer (if enabled) or model.joblib; otherwise stay in rules-only mode."""
        self.model, self.model_name = None, "none"
        if config.USE_TRANSFORMER:
            try:
                from app.transformer_model import TransformerScorer

                self.model = TransformerScorer(config.TRANSFORMER_PATH)
                self.model_name = f"transformer:{config.TRANSFORMER_PATH.name}"
                log.info("Loaded transformer from %s", config.TRANSFORMER_PATH)
                return
            except Exception as exc:  # missing torch, wrong path, ...
                log.warning("Transformer requested but failed to load (%s); trying model.joblib", exc)
        if config.MODEL_PATH.exists():
            self.model = joblib.load(config.MODEL_PATH)
            self.model_name = config.MODEL_PATH.name
            log.info("Loaded model from %s", config.MODEL_PATH)
        else:
            log.warning("%s not found — running in RULES-ONLY mode. Run `python train.py`.",
                        config.MODEL_PATH)

    @property
    def mode(self) -> str:
        return "model+rules" if self.model is not None else "rules_only"

    def predict(self, text: str, reason_lang: str | None = None) -> dict[str, Any]:
        """Classify one message. `reason_lang` forces the language of the reasons."""
        clean = preprocess(text)        # from here on we only use the anonymised text
        language = detect_language(clean)
        lang = reason_lang or (language if language != "mixed" else "ru")

        hits: list[RuleHit] = check_rules(clean)
        if self.model is not None:
            p_model = float(self.model.predict_proba([clean])[0][1])
            p_scam = boost(p_model, hits) if config.RULE_BOOST else p_model
        else:
            p_model = None
            p_scam = rules_probability(hits)

        is_scam = p_scam >= config.THRESHOLD
        reasons = [h.reason(lang) for h in hits] or [NOTES["no_signals"][lang]]
        notes = [] if self.model is not None else [NOTES["rules_only"][lang]]

        # Only the anonymised text is ever logged.
        log.info("predict lang=%s scam=%.2f rules=%s text=%r",
                 language, p_scam, [h.rule for h in hits], clean[:200])

        return {
            "label": "scam" if is_scam else "safe",
            # Confidence in the label that was chosen (0.5 .. 1.0).
            "confidence": round(p_scam if is_scam else 1.0 - p_scam, 4),
            "scam_type": guess_scam_type(hits) if is_scam else None,
            "reasons": reasons,
            "language": language,
            # Extra fields (not required by clients, but useful for students):
            "scam_probability": round(p_scam, 4),
            "model_probability": None if p_model is None else round(p_model, 4),
            "rules_fired": [h.rule for h in hits],
            "mode": self.mode,
            "model": self.model_name,
            "notes": notes,
        }
