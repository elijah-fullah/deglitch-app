import importlib.util
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "src" / "collect_live_telemetry.py"
spec = importlib.util.spec_from_file_location("collect_live_telemetry", SCRIPT)
mod = importlib.util.module_from_spec(spec)
assert spec and spec.loader
spec.loader.exec_module(mod)


def test_percentile_nearest_rank():
    assert mod.percentile([10, 20, 30, 40], 0.50) == 20
    assert mod.percentile([10, 20, 30, 40], 0.95) == 40
    assert mod.percentile([], 0.95) is None


def test_mean_abs_successive_delta():
    assert mod.mean_abs_successive_delta([100, 110, 105]) == 7.5
    assert mod.mean_abs_successive_delta([100]) is None


def test_parse_windows_ping_output():
    sample = """Pinging 10.66.0.1 with 32 bytes of data:\nReply from 10.66.0.1: bytes=32 time=180ms TTL=64\nRequest timed out.\nReply from 10.66.0.1: bytes=32 time<1ms TTL=64\n"""
    rtts, rows = mod.parse_ping_output(sample)
    assert rtts == [180.0, 0.5]
    assert rows == [(True, 180.0, "reply"), (False, None, "timeout_or_unreachable"), (True, 0.5, "reply")]


def test_dns_query_packet_has_valid_header_and_question():
    txid, packet = mod.encode_dns_query("example.com", transaction_id=1234)
    assert txid == 1234
    assert len(packet) > 20
    assert packet[:2] == b"\x04\xd2"
    assert packet[4:6] == b"\x00\x01"  # one question
    assert packet.endswith(b"\x00\x01\x00\x01")  # A / IN


def test_dns_query_rejects_empty_label():
    try:
        mod.encode_dns_query("example..com")
    except ValueError:
        return
    raise AssertionError("Invalid DNS name should be rejected")
