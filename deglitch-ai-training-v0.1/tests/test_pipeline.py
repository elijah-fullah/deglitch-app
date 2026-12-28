from pathlib import Path
import sys

import pandas as pd
import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from generate_synthetic_data import generate_synthetic_data
from train_suitability import validate_training_frame
from scoring_reference import MODEL_FEATURES, TARGET


def test_synthetic_data_has_expected_schema_and_bounds():
    df = generate_synthetic_data(500, seed=7)
    assert set(MODEL_FEATURES + [TARGET, "data_provenance"]).issubset(df.columns)
    assert df[TARGET].between(0, 100).all()
    assert df["data_provenance"].eq("synthetic_simulator_not_live_telemetry").all()


def test_training_validator_accepts_synthetic_frame():
    validate_training_frame(generate_synthetic_data(500, seed=9))


def test_training_validator_rejects_non_synthetic_provenance():
    df = generate_synthetic_data(500, seed=11)
    df.loc[0, "data_provenance"] = "live"
    with pytest.raises(ValueError, match="limited to the synthetic"):
        validate_training_frame(df)


def test_training_validator_rejects_unknown_activity():
    df = generate_synthetic_data(500, seed=12)
    df.loc[0, "activity"] = "UnknownActivity"
    with pytest.raises(ValueError, match="Unknown activity"):
        validate_training_frame(df)
