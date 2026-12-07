"""
Evaluate the FULL pipeline (what /predict returns) on the real-only test split
saved by train.py — and compare it with rules alone and the model alone.

    python train.py      # creates model.joblib + model.test_split.csv
    python evaluate.py   # prints a comparison table for the report

The split file contains anonymised text only.
"""
from __future__ import annotations

import pandas as pd
from sklearn.metrics import precision_recall_fscore_support

from app import config
from app.predictor import Predictor
from app.rules import check_rules, rules_probability


def scores(y_true: list[int], y_pred: list[int]) -> str:
    p, r, f1, _ = precision_recall_fscore_support(y_true, y_pred, average="binary",
                                                  pos_label=1, zero_division=0)
    return f"P={p:.3f}  R={r:.3f}  F1={f1:.3f}"


def main() -> None:
    split_path = config.MODEL_PATH.with_suffix(".test_split.csv")
    if not split_path.exists():
        raise SystemExit(f"{split_path} not found — run `python train.py` first.")
    test = pd.read_csv(split_path, keep_default_na=False)
    y = (test["label"] == "scam").astype(int).tolist()

    predictor = Predictor()
    if predictor.model is None:
        raise SystemExit("model.joblib not found — run `python train.py` first.")

    texts = test["clean"].tolist()
    t = config.THRESHOLD
    rules_only = [int(rules_probability(check_rules(x)) >= t) for x in texts]
    model_only = [int(p >= t) for p in predictor.model.predict_proba(texts)[:, 1]]
    results = [predictor.predict(x) for x in texts]
    combined = [int(r["label"] == "scam") for r in results]

    print(f"Test set: {len(y)} real messages ({sum(y)} scam), threshold={t}")
    print(f"  rules only      {scores(y, rules_only)}")
    print(f"  model only      {scores(y, model_only)}")
    print(f"  model + rules   {scores(y, combined)}   <- what the API returns")

    # Per-language breakdown of the full pipeline.
    print("\nPer language (model + rules):")
    for lang, idx in test.groupby("language").groups.items():
        ys = [y[i] for i in idx]
        ps = [combined[i] for i in idx]
        print(f"  {lang:6s} n={len(ys):3d}  {scores(ys, ps)}")

    # Scam-type accuracy on correctly detected scams.
    hit = [(test["scam_type"][i], results[i]["scam_type"]) for i in range(len(y))
           if y[i] == 1 and combined[i] == 1]
    if hit:
        acc = sum(a == b for a, b in hit) / len(hit)
        print(f"\nScam-type accuracy on detected scams: {acc:.2%} ({len(hit)} messages)")

    errors = [(texts[i], y[i]) for i in range(len(y)) if combined[i] != y[i]]
    if errors:
        print("\nErrors (anonymised text, true label):")
        for text, label in errors:
            print(f"  [{'scam' if label else 'safe'}] {text[:100]}")


if __name__ == "__main__":
    main()
