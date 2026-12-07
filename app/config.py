"""
Central configuration for ScamGuard KZ.

Every value can be overridden with an environment variable (or a line in .env),
so students can experiment without editing code, e.g.:

    SCAM_THRESHOLD=0.6 uvicorn app.main:app
"""
from __future__ import annotations

import os
from pathlib import Path

try:
    from dotenv import load_dotenv

    # Load variables from a local .env file if it exists (it is optional).
    load_dotenv()
except ImportError:  # e.g. the in-browser demo (Pyodide) has no python-dotenv
    pass

# Project root = the folder that contains app/, bot/, web/, data/ ...
BASE_DIR: Path = Path(__file__).resolve().parent.parent

# --- Classification -----------------------------------------------------------
# A message is labelled "scam" when the final scam probability >= THRESHOLD.
THRESHOLD: float = float(os.getenv("SCAM_THRESHOLD", "0.5"))

# Path to the trained scikit-learn pipeline produced by train.py.
MODEL_PATH: Path = Path(os.getenv("MODEL_PATH", str(BASE_DIR / "model.joblib")))

# --- Optional transformer upgrade ----------------------------------------------
# Set USE_TRANSFORMER=true and point TRANSFORMER_PATH to a folder saved with
# `model.save_pretrained()` (see notebooks/transformer_colab.ipynb).
USE_TRANSFORMER: bool = os.getenv("USE_TRANSFORMER", "false").lower() in {"1", "true", "yes"}
TRANSFORMER_PATH: Path = Path(os.getenv("TRANSFORMER_PATH", str(BASE_DIR / "transformer_model")))

# --- Input limits ---------------------------------------------------------------
# SMS/messenger messages are short; very long inputs are rejected by the API.
MAX_TEXT_CHARS: int = int(os.getenv("MAX_TEXT_CHARS", "5000"))

# --- Rule boosting --------------------------------------------------------------
# When a STRONG rule fires, the model probability is pushed towards 1:
#     p_final = 1 - (1 - p_model) * (1 - weight_1) * (1 - weight_2) ...
# Weights live next to each rule in rules.py. Set to false to see the raw model.
RULE_BOOST: bool = os.getenv("RULE_BOOST", "true").lower() in {"1", "true", "yes"}
