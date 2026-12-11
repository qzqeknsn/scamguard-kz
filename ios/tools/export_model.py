"""Export model.joblib (TF-IDF + LogisticRegression) to JSON for the iOS app.

    cd scamguard-kz && .venv/bin/python ios/tools/export_model.py model.joblib \
        ios/Packages/ScamGuardCore/Sources/ScamGuardCore/Resources/model.json

Run it after every `python train.py`, then rebuild the app.
"""
import json, sys, joblib, math
m = joblib.load(sys.argv[1])
feats = dict(m.named_steps["features"].transformer_list)
clf = m.named_steps["clf"]
coef = clf.coef_[0]
out = {"intercept": float(clf.intercept_[0])}
off = 0
for name in ("char", "word"):
    v = feats[name]
    vocab = v.vocabulary_
    idf = v.idf_
    out[name] = {g: [round(float(idf[i]), 6), round(float(coef[off + i]), 6)] for g, i in vocab.items()}
    off += len(vocab)
    print(name, len(vocab), v.analyzer, v.ngram_range, v.lowercase, v.sublinear_tf, v.norm)
json.dump(out, open(sys.argv[2], "w"), ensure_ascii=False, separators=(",", ":"))
