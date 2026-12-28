from api.main import FEATURE_COLUMNS, ForecastFeatures, ForecastRequest


def test_feature_schema_has_fourteen_inputs_in_training_order():
    assert len(FEATURE_COLUMNS) == 14
    values = {name: 1.0 for name in FEATURE_COLUMNS}
    parsed = ForecastFeatures(**values)
    assert list(parsed.model_dump().keys()) == FEATURE_COLUMNS


def test_missing_values_are_allowed_for_pipeline_imputation():
    parsed = ForecastFeatures(feature_gateway_rtt_mean_ms=101.0)
    assert parsed.feature_gateway_rtt_mean_ms == 101.0
    assert parsed.feature_gateway_packet_loss_pct is None


def test_extra_feature_is_rejected():
    try:
        ForecastFeatures(feature_not_in_training=1.0)
    except Exception:
        return
    raise AssertionError("Unexpected feature key should be rejected.")


def test_forecast_request_accepts_profile_and_features():
    parsed = ForecastRequest(
        profile_id="Singapore-01",
        features=ForecastFeatures(feature_gateway_rtt_mean_ms=101.0),
    )
    assert parsed.profile_id == "Singapore-01"
