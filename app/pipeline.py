"""
The scikit-learn model definition, shared by train.py and the in-browser demo.

TF-IDF char n-grams (2-5) + TF-IDF word n-grams (1-2) -> LogisticRegression.
Kept in its own file (no pandas import) so it also runs inside Pyodide.
"""
from __future__ import annotations

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import FeatureUnion, Pipeline


def build_pipeline() -> Pipeline:
    """TF-IDF (characters + words) followed by logistic regression."""
    features = FeatureUnion([
        # Character n-grams survive typos, Kazakh suffixes and "kasp1"-style tricks.
        ("char", TfidfVectorizer(analyzer="char_wb", ngram_range=(2, 5), min_df=1, sublinear_tf=True)),
        # Word n-grams capture phrases like "назовите код" or "small fee".
        ("word", TfidfVectorizer(analyzer="word", ngram_range=(1, 2), min_df=1, sublinear_tf=True,
                                 token_pattern=r"(?u)<?\b\w+\b>?")),
    ])
    clf = LogisticRegression(max_iter=2000, class_weight="balanced", C=20.0)
    return Pipeline([("features", features), ("clf", clf)])
