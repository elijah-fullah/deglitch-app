"""DēGlitch AI domain scope and request classification."""

import re

SUPPORTED_TOPICS = {
    "vpn", "network", "networking", "wireguard", "tunneling",
    "dns", "connectivity", "latency", "packet loss", "gateway",
    "server", "internet connection", "network security", "cybersecurity",
    "encryption", "privacy", "firewall", "proxy", "routing",
    "network profile", "vpn profile", "vpn settings", "vpn connection",
    "deglitch", "dēglitch", "lite mode", "speed", "bandwidth",
    "telemetry", "network traffic", "connection", "wifi", "wi-fi",
    "tcp", "https", "ip address", "ip", "vpn protocol",
    "troubleshoot", "troubleshooting", "network monitoring",
    "network performance", "online safety", "secure connection",
}

OUT_OF_SCOPE_MESSAGE = (
    "I'm DēGlitch AI, your VPN, networking, and network-security assistant. "
    "I can help with VPN connections, connectivity, privacy, network performance, "
    "security, troubleshooting, and DēGlitch features. This question appears to "
    "be outside my supported area, so I can't provide a reliable answer to it."
)


def classify_request(message: str) -> dict:
    """Conservative keyword scope check. Unknown requests are not treated as supported."""
    text = re.sub(r"\s+", " ", (message or "").strip().lower())

    if not text:
        return {
            "in_scope": False,
            "category": "empty",
            "reason": "No question provided",
        }

    matches = sorted(
        (topic for topic in SUPPORTED_TOPICS if topic in text),
        key=len,
        reverse=True,
    )

    if matches:
        return {
            "in_scope": True,
            "category": "network_and_deglitch",
            "matched_topics": matches[:5],
        }

    return {
        "in_scope": False,
        "category": "out_of_scope",
        "reason": "No supported domain was identified",
    }


def get_scope_response(message: str) -> dict:
    result = classify_request(message)
    if not result["in_scope"]:
        result["response"] = OUT_OF_SCOPE_MESSAGE
    return result
