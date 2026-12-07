"""
Train the scikit-learn model and report metrics.

    python train.py                         # uses data/dataset.csv, writes model.joblib
    python train.py --data my.csv --seed 7  # other dataset / random split

Dataset columns: text, label (scam|safe), language, scam_type, source (real|synthetic)

Split strategy (important for an honest report):
  * TEST  = real messages only (a stratified share of the `real` rows). Synthetic
            examples are easier than real life, so they must never inflate test scores.
  * TRAIN / VAL = everything else (remaining real + all synthetic), stratified.
  * Exact duplicates (after preprocessing) are removed from train/val if they
    also appear in test, so the model is never tested on what it memorised.

Model: TF-IDF char n-grams (2-5) + TF-IDF word n-grams (1-2) -> LogisticRegression.
The text is preprocessed with the SAME function the API uses (app.preprocess).
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import joblib
import pandas as pd
from sklearn.metrics import classification_report, confusion_matrix, precision_recall_fscore_support
from sklearn.model_selection import train_test_split

from app import config
from app.pipeline import build_pipeline  # model definition (shared with the browser demo)
from app.preprocess import preprocess


def split(df: pd.DataFrame, test_share: float, val_share: float, seed: int
          ) -> tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Return train, val, test. Test contains ONLY source == 'real' rows."""
    real = df[df["source"] == "real"]
    if real["y"].nunique() < 2 or len(real) < 4:
        raise SystemExit("Need real messages of BOTH classes to build a real-only test set.")
    rest_real, test = train_test_split(real, test_size=test_share, stratify=real["y"],
                                       random_state=seed)
    pool = pd.concat([rest_real, df[df["source"] != "real"]])
    pool = pool[~pool["clean"].isin(set(test["clean"]))]          # no test leakage
    train, val = train_test_split(pool, test_size=val_share, stratify=pool["y"], random_state=seed)
    return train, val, test


def report(name: str, y_true: pd.Series, y_pred: list[int]) -> dict[str, float]:
    """Print precision / recall / F1 for the SCAM class and the confusion matrix."""
    p, r, f1, _ = precision_recall_fscore_support(y_true, y_pred, average="binary",
                                                  pos_label=1, zero_division=0)
    tn, fp, fn, tp = confusion_matrix(y_true, y_pred, labels=[0, 1]).ravel()
    print(f"\n=== {name} ({len(y_true)} messages) ===")
    print(f"precision (scam) = {p:.3f}   recall (scam) = {r:.3f}   F1 (scam) = {f1:.3f}")
    print("confusion matrix (rows = true, cols = predicted):")
    print("              pred safe  pred scam")
    print(f"  true safe   {tn:9d}  {fp:9d}")
    print(f"  true scam   {fn:9d}  {tp:9d}")
    print(classification_report(y_true, y_pred, labels=[0, 1], target_names=["safe", "scam"],
                                zero_division=0))
    return {"precision": p, "recall": r, "f1": f1, "tn": int(tn), "fp": int(fp),
            "fn": int(fn), "tp": int(tp), "n": int(len(y_true))}


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", type=Path, default=config.BASE_DIR / "data" / "dataset.csv")
    ap.add_argument("--out", type=Path, default=config.MODEL_PATH)
    ap.add_argument("--test-share", type=float, default=0.5, help="share of REAL rows used for test")
    ap.add_argument("--val-share", type=float, default=0.2, help="share of the rest used for val")
    ap.add_argument("--seed", type=int, default=42)
    args = ap.parse_args()

    df = pd.read_csv(args.data, keep_default_na=False)
    df["y"] = (df["label"].str.strip().str.lower() == "scam").astype(int)
    df["clean"] = df["text"].astype(str).map(preprocess)   # anonymised + lowercased
    df = df.drop_duplicates("clean")
    print(f"Loaded {len(df)} messages: {df['y'].sum()} scam / {(1 - df['y']).sum()} safe; "
          f"{(df['source'] == 'real').sum()} real / {(df['source'] != 'real').sum()} synthetic")
    if len(df) < 200:
        print("NOTE: tiny dataset — metrics are a smoke test, not results for a report.")

    train, val, test = split(df, args.test_share, args.val_share, args.seed)
    print(f"Split: train={len(train)}  val={len(val)}  test={len(test)} (test = real only)")

    model = build_pipeline()
    model.fit(train["clean"].tolist(), train["y"])

    # Metrics use the raw model at the configured threshold (no rule boost), so
    # they measure the ML part. Run evaluate.py to measure the full API pipeline.
    def predict(frame: pd.DataFrame) -> list[int]:
        proba = model.predict_proba(frame["clean"].tolist())[:, 1]
        return [int(p >= config.THRESHOLD) for p in proba]

    metrics = {"val": report("VALIDATION", val["y"], predict(val)),
               "test": report("TEST (real messages only)", test["y"], predict(test))}

    # Final model: refit on train + val (test stays untouched) and save it.
    final = build_pipeline().fit(pd.concat([train, val])["clean"].tolist(),
                                 pd.concat([train, val])["y"])
    joblib.dump(final, args.out)
    print(f"Saved model to {args.out}")

    # Keep the split + metrics so the report can be reproduced exactly.
    meta_path = args.out.with_suffix(".metrics.json")
    meta_path.write_text(json.dumps({"seed": args.seed, "data": str(args.data),
                                     "threshold": config.THRESHOLD, "metrics": metrics},
                                    indent=2, default=float))
    test[["clean", "label", "language", "scam_type"]].to_csv(
        args.out.with_suffix(".test_split.csv"), index=False)  # anonymised text only
    print(f"Saved metrics to {meta_path}")


if __name__ == "__main__":
    main()
