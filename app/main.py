"""
FastAPI application.

Run:   uvicorn app.main:app --reload
Docs:  http://localhost:8000/docs      Web demo: http://localhost:8000/
"""
from __future__ import annotations

import logging
from typing import Literal

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import RedirectResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field, field_validator

from app import config
from app.predictor import Predictor

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")

app = FastAPI(title="ScamGuard KZ", version="0.1.0",
              description="Checks whether an SMS / messenger message is a scam (RU / KK / EN).")

# The web demo may be opened as a local file or from another port, so allow CORS.
# (Fine for a local prototype; restrict allow_origins in production.)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

predictor = Predictor()


# --- Request / response schemas ------------------------------------------------------
class PredictRequest(BaseModel):
    text: str = Field(..., max_length=config.MAX_TEXT_CHARS, description="Message to check")
    # Optional: language for the reasons (the web demo sends its UI language).
    lang: Literal["ru", "kk", "en"] | None = None

    @field_validator("text")
    @classmethod
    def not_blank(cls, value: str) -> str:
        if not value.strip():
            raise ValueError("text must not be empty")
        return value


class PredictResponse(BaseModel):
    label: Literal["scam", "safe"]
    confidence: float = Field(..., ge=0.0, le=1.0)
    scam_type: Literal["bank_security", "prize_payout", "delivery", "hijacked_account", "other"] | None
    reasons: list[str]
    language: Literal["ru", "kk", "en", "mixed"]
    scam_probability: float
    model_probability: float | None
    rules_fired: list[str]
    mode: Literal["model+rules", "rules_only"]
    model: str
    notes: list[str]


# --- Endpoints ---------------------------------------------------------------------------
@app.get("/health")
def health() -> dict[str, object]:
    """Liveness check + which mode the service runs in."""
    return {"status": "ok", "mode": predictor.mode, "model": predictor.model_name,
            "threshold": config.THRESHOLD}


@app.post("/predict", response_model=PredictResponse)
def predict(req: PredictRequest) -> dict[str, object]:
    """Classify a message. The raw text is never stored or logged."""
    return predictor.predict(req.text, reason_lang=req.lang)


# --- Web demo (served from web/) ---------------------------------------------------------
WEB_DIR = config.BASE_DIR / "web"
if WEB_DIR.exists():
    app.mount("/web", StaticFiles(directory=WEB_DIR, html=True), name="web")

    @app.get("/", include_in_schema=False)
    def root() -> RedirectResponse:
        return RedirectResponse("/web/")
