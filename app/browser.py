"""
Entry point for the in-browser demo (GitHub Pages + Pyodide, no server).

The page copies app/*.py and data/dataset.csv into Pyodide's virtual file
system, then calls `load()` once and `predict_json()` for every check.
The model is trained right in the browser (about 1-2 s) from the seed dataset,
so there is no pickle file and no version mismatch between scikit-learn builds.
Nothing leaves the user's browser.
"""
from __future__ import annotations

import csv
import json
from pathlib import Path

from app.pipeline import build_pipeline
from app.predictor import Predictor
from app.preprocess import preprocess

_predictor: Predictor | None = None


def load(dataset: str = "data/dataset.csv") -> str:
    """Train on the whole dataset and keep a ready Predictor. Returns a status line."""
    global _predictor
    with Path(dataset).open(encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    texts = [preprocess(r["text"]) for r in rows]
    labels = [int(r["label"].strip().lower() == "scam") for r in rows]

    _predictor = Predictor()                       # no model.joblib here -> rules only ...
    _predictor.model = build_pipeline().fit(texts, labels)
    _predictor.model_name = "browser (TF-IDF + LR)"  # ... then plug in the fresh model
    return f"trained on {len(rows)} messages"


def predict_json(text: str, lang: str | None = None) -> str:
    """Same result as POST /predict, returned as a JSON string for JavaScript."""
    assert _predictor is not None, "call load() first"
    return json.dumps(_predictor.predict(text, reason_lang=lang or None), ensure_ascii=False)
