"""Shared pytest fixtures."""
from __future__ import annotations

from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient

from app import main


@pytest.fixture(params=["model+rules", "rules_only"])
def client(request: pytest.FixtureRequest) -> Iterator[TestClient]:
    """API client, run once WITH the trained model and once in rules-only mode.

    Verdict tests must pass in both modes. The model variant is skipped if
    model.joblib has not been created yet (run `python train.py`).
    """
    saved_model, saved_name = main.predictor.model, main.predictor.model_name
    if request.param == "rules_only":
        main.predictor.model, main.predictor.model_name = None, "none"
    elif saved_model is None:
        pytest.skip("model.joblib not found — run `python train.py`")
    yield TestClient(main.app)
    main.predictor.model, main.predictor.model_name = saved_model, saved_name
