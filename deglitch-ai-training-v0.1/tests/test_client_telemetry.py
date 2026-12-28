from copy import deepcopy
from datetime import datetime, timedelta, timezone
from uuid import uuid4

import pytest

from api.client_telemetry import ClientObservation


def valid_observation():
    window_start = datetime(2026, 11, 21, 2, 44, 38, 808000, tzinfo=timezone.utc)
    window_end = datetime(2026, 11, 21, 2, 44, 52, 278000, tzinfo=timezone.utc)

    return {
        "schema_version": "0.1.0",
        "measurement_method_version": "windows-client-probes-0.1.0",
        "capture_id": str(uuid4()),
        "observation_id": str(uuid4()),
        "observed_at_utc": window_end.isoformat(),
        "window_start_utc": window_start.isoformat(),
        "window_end_utc": window_end.isoformat(),
        "data_class": "real_observation",
        "source": "windows_client_probe",
        "profile_id": "Singapore-01",
        "activity": "browsing",
        "interface_status": "Up",
        "connection_state": "interface_up_gateway_reachable",
        "gateway_reachable": True,
        "gateway_probes_sent": 10,
        "gateway_probes_received": 10,
        "gateway_packet_loss_pct": 0.0,
        "gateway_rtt_min_ms": 66.0,
        "gateway_rtt_mean_ms": 69.1,
        "gateway_rtt_median_ms": 67.0,
        "gateway_rtt_p95_ms": 77.0,
        "gateway_rtt_max_ms": 77.0,
        "gateway_mean_abs_successive_rtt_delta_ms": 3.0,
        "dns_queries_sent": 5,
        "dns_queries_succeeded": 5,
        "dns_rtt_mean_ms": 71.67,
        "dns_rtt_median_ms": 70.879,
        "dns_rtt_p95_ms": 74.611,
        "tcp_connect_success": True,
        "tcp_connect_ms": 93.825,
        "https_status_code": 204,
        "https_total_ms": 290.837,
        "interface_rx_bytes_delta": 12740312,
        "interface_tx_bytes_delta": 622960,
        "interface_rx_packets_delta": 12408,
        "interface_tx_packets_delta": 6532,
    }


def test_accepts_real_collector_observation():
    parsed = ClientObservation(**valid_observation())

    assert parsed.data_class == "real_observation"
    assert parsed.activity == "browsing"
    assert parsed.gateway_probes_received == 10
    assert parsed.gateway_packet_loss_pct == 0.0
    assert parsed.https_status_code == 204


def test_rejects_invalid_observation_uuid():
    payload = valid_observation()
    payload["observation_id"] = "not-a-uuid"

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_unsupported_activity():
    payload = valid_observation()
    payload["activity"] = "torrenting"

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_timezone_naive_timestamps():
    payload = valid_observation()
    payload["observed_at_utc"] = "2026-11-21T02:44:52"
    payload["window_start_utc"] = "2026-11-21T02:44:38"
    payload["window_end_utc"] = "2026-11-21T02:44:52"

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_window_longer_than_ten_minutes():
    payload = valid_observation()
    start = datetime(2026, 11, 21, 2, 0, tzinfo=timezone.utc)
    end = start + timedelta(minutes=11)

    payload["window_start_utc"] = start.isoformat()
    payload["window_end_utc"] = end.isoformat()
    payload["observed_at_utc"] = end.isoformat()

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_received_probes_exceeding_sent_probes():
    payload = valid_observation()
    payload["gateway_probes_received"] = 11

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_inconsistent_packet_loss():
    payload = valid_observation()
    payload["gateway_probes_received"] = 9
    payload["gateway_packet_loss_pct"] = 0.0

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_gateway_reachability_mismatch():
    payload = valid_observation()
    payload["gateway_reachable"] = False

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_rtt_mean_below_minimum():
    payload = valid_observation()
    payload["gateway_rtt_mean_ms"] = 50.0

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_dns_successes_exceeding_queries():
    payload = valid_observation()
    payload["dns_queries_succeeded"] = 6

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_successful_tcp_without_duration():
    payload = valid_observation()
    payload["tcp_connect_ms"] = None

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_extra_sensitive_fields():
    forbidden_fields = [
        "tunnel_source_ipv4",
        "gateway_ipv4",
        "gateway_probe_target",
        "dns_server_ipv4",
        "dns_query_name",
        "tcp_target",
        "https_target",
        "interface_index",
        "interface_alias",
    ]

    for field in forbidden_fields:
        payload = valid_observation()
        payload[field] = "sensitive-value"

        with pytest.raises(ValueError):
            ClientObservation(**payload)


def test_rejects_unknown_fields():
    payload = valid_observation()
    payload["unexpected_field"] = "not-allowed"

    with pytest.raises(ValueError):
        ClientObservation(**payload)

@pytest.mark.parametrize("invalid_value", [float("nan"), float("inf"), float("-inf")])
def test_rejects_non_finite_gateway_rtt(invalid_value):
    payload = valid_observation()
    payload["gateway_rtt_mean_ms"] = invalid_value

    with pytest.raises(ValueError):
        ClientObservation(**payload)


@pytest.mark.parametrize("invalid_value", [float("nan"), float("inf"), float("-inf")])
def test_rejects_non_finite_dns_rtt(invalid_value):
    payload = valid_observation()
    payload["dns_rtt_mean_ms"] = invalid_value

    with pytest.raises(ValueError):
        ClientObservation(**payload)

def test_rejects_median_rtt_greater_than_p95():
    payload = valid_observation()
    payload["gateway_rtt_median_ms"] = 78.0
    payload["gateway_rtt_p95_ms"] = 75.0

    with pytest.raises(ValueError):
        ClientObservation(**payload)


def test_rejects_p95_rtt_greater_than_maximum():
    payload = valid_observation()
    payload["gateway_rtt_p95_ms"] = 80.0
    payload["gateway_rtt_max_ms"] = 77.0

    with pytest.raises(ValueError):
        ClientObservation(**payload)

def test_rejects_packet_loss_when_no_gateway_probes_were_sent():
    payload = valid_observation()
    payload["gateway_probes_sent"] = 0
    payload["gateway_probes_received"] = 0
    payload["gateway_packet_loss_pct"] = 50.0
    payload["gateway_reachable"] = False

    payload["gateway_rtt_min_ms"] = None
    payload["gateway_rtt_mean_ms"] = None
    payload["gateway_rtt_median_ms"] = None
    payload["gateway_rtt_p95_ms"] = None
    payload["gateway_rtt_max_ms"] = None
    payload["gateway_mean_abs_successive_rtt_delta_ms"] = None

    with pytest.raises(ValueError):
        ClientObservation(**payload)

def test_rejects_dns_timing_when_no_queries_were_sent():
    payload = valid_observation()
    payload["dns_queries_sent"] = 0
    payload["dns_queries_succeeded"] = 0
    payload["dns_rtt_mean_ms"] = 50.0
    payload["dns_rtt_median_ms"] = None
    payload["dns_rtt_p95_ms"] = None

    with pytest.raises(ValueError):
        ClientObservation(**payload)

def test_rejects_dns_median_greater_than_p95():
    payload = valid_observation()
    payload["dns_rtt_median_ms"] = 80.0
    payload["dns_rtt_p95_ms"] = 70.0

    with pytest.raises(ValueError):
        ClientObservation(**payload)

def test_rejects_incomplete_dns_statistics_when_queries_succeed():
    payload = valid_observation()
    payload["dns_queries_sent"] = 5
    payload["dns_queries_succeeded"] = 5
    payload["dns_rtt_mean_ms"] = 71.67
    payload["dns_rtt_median_ms"] = 70.88
    payload["dns_rtt_p95_ms"] = None

    with pytest.raises(ValueError):
        ClientObservation(**payload)
