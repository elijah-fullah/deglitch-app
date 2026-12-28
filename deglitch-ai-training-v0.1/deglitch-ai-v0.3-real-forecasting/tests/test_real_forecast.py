import csv
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).parents[1]
sys.path.insert(0, str(ROOT / "src"))

from real_forecast import FEATURE_COLUMNS, build_pairs, read_observations, write_pairs


def _row(i: int, *, activity: str = "unknown", data_class: str = "real_observation", profile: str = "Singapore-01"):
    seconds = i * 60
    minute = 32 + seconds // 60
    second = seconds % 60
    return {
        "schema_version": "0.1.0",
        "measurement_method_version": "windows-client-probes-0.1.0",
        "observation_id": f"obs-{i}",
        "capture_id": "capture-1",
        "window_end_utc": f"2026-11-17T09:{minute:02d}:{second:02d}.000Z",
        "data_class": data_class,
        "endpoint_id": "",
        "profile_id": profile,
        "session_id": "",
        "interface_alias": profile,
        "gateway_probe_target": "10.66.0.1",
        "gateway_ipv4": "10.66.0.1",
        "activity": activity,
        "gateway_rtt_mean_ms": str(150 + i),
        "gateway_rtt_p95_ms": str(170 + i),
        "gateway_packet_loss_pct": "0",
        "gateway_mean_abs_successive_rtt_delta_ms": "8.5",
        "dns_queries_sent": "5",
        "dns_queries_succeeded": "5",
        "dns_rtt_mean_ms": "210",
        "tcp_connect_success": "true",
        "tcp_connect_ms": "220",
        "https_status_code": "204",
        "https_total_ms": "900",
        "interface_rx_bytes_delta": "1000",
        "interface_tx_bytes_delta": "2000",
        "interface_rx_packets_delta": "10",
        "interface_tx_packets_delta": "12",
    }


def test_build_pairs_uses_next_window_as_target_not_same_window():
    rows = [_row(i) for i in range(4)]
    pairs, report = build_pairs(rows)
    assert len(pairs) == 3
    assert pairs[0]["source_observation_id"] == "obs-0"
    assert pairs[0]["target_observation_id"] == "obs-1"
    assert pairs[0]["feature_gateway_rtt_mean_ms"] == 150.0
    assert pairs[0]["next_gateway_rtt_mean_ms"] == 151.0
    assert report["training_ready"] is False


def test_synthetic_rows_are_excluded():
    rows = [_row(i, data_class="synthetic") for i in range(3)]
    pairs, report = build_pairs(rows)
    assert pairs == []
    assert report["real_observations_accepted"] == 0
    assert report["excluded_counts"]["not_real_observation"] == 3


def test_unknown_activity_is_reported_but_not_a_feature():
    pairs, report = build_pairs([_row(i) for i in range(3)])
    assert pairs[0]["activity"] == "unknown"
    assert "feature_activity" not in pairs[0]
    assert "unknown" in report["activity_values"]
    assert "unknown" not in FEATURE_COLUMNS


def test_large_gap_does_not_create_pair():
    first = _row(0)
    second = _row(1)
    second["window_end_utc"] = "2026-11-17T12:00:00.000Z"
    pairs, report = build_pairs([first, second], max_gap_seconds=300)
    assert pairs == []
    assert report["pairs_excluded_for_gap"] == 1


def test_streams_are_not_mixed_between_profiles():
    rows = [_row(0, profile="profile-a"), _row(1, profile="profile-b")]
    pairs, _ = build_pairs(rows)
    assert pairs == []


def test_missing_session_id_does_not_bridge_separate_capture_runs():
    first = _row(0)
    second = _row(1)
    second["capture_id"] = "capture-2"
    pairs, _ = build_pairs([first, second])
    assert pairs == []


def test_same_explicit_session_can_continue_across_capture_runs():
    first = _row(0)
    second = _row(1)
    first["session_id"] = "lab-session-1"
    second["session_id"] = "lab-session-1"
    second["capture_id"] = "capture-2"
    pairs, _ = build_pairs([first, second])
    assert len(pairs) == 1
    assert pairs[0]["source_observation_id"] == "obs-0"
    assert pairs[0]["target_observation_id"] == "obs-1"


def test_write_pairs_creates_csv_header_for_empty_dataset(tmp_path):
    output = tmp_path / "pairs.csv"
    write_pairs(output, [])
    with output.open(encoding="utf-8") as handle:
        header = next(csv.reader(handle))
    assert "next_gateway_rtt_mean_ms" in header
    assert "feature_gateway_rtt_mean_ms" in header
