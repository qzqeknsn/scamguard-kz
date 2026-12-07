"""
OPTIONAL transformer upgrade (off by default).

Enable with:
    pip install -r requirements-transformer.txt
    USE_TRANSFORMER=true TRANSFORMER_PATH=./transformer_model uvicorn app.main:app

TRANSFORMER_PATH must be a folder created by `model.save_pretrained(...)` and
`tokenizer.save_pretrained(...)` after fine-tuning cointegrated/rubert-tiny2 or
xlm-roberta-base (see notebooks/transformer_colab.ipynb). Label 1 = scam.

The class exposes the same `predict_proba` shape as a scikit-learn pipeline,
so app/predictor.py does not care which model it is talking to.
"""
from __future__ import annotations

from pathlib import Path


class TransformerScorer:
    """Wraps a Hugging Face sequence classifier behind a sklearn-like interface."""

    def __init__(self, path: Path) -> None:
        # Imported here so the base project does not need torch/transformers.
        import torch
        from transformers import AutoModelForSequenceClassification, AutoTokenizer

        self._torch = torch
        self.tokenizer = AutoTokenizer.from_pretrained(str(path))
        self.model = AutoModelForSequenceClassification.from_pretrained(str(path))
        self.model.eval()

    def predict_proba(self, texts: list[str]) -> list[list[float]]:
        """Return [[p_safe, p_scam], ...] for preprocessed texts."""
        batch = self.tokenizer(texts, truncation=True, max_length=256, padding=True,
                               return_tensors="pt")
        with self._torch.no_grad():
            logits = self.model(**batch).logits
        return self._torch.softmax(logits, dim=-1).tolist()
