"""DēGlitch AI assistant endpoint — bounded domain and network-aware context."""

from typing import Any

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from api.ai_scope import get_scope_response
from api.network_context import build_network_context
from api.firebase_auth import require_firebase_user

router = APIRouter(prefix="/v1/ai", tags=["DēGlitch AI Assistant"])


class AssistantRequest(BaseModel):
    message: str = Field(min_length=1, max_length=2000)
    network: dict = Field(default_factory=dict)
    vpn: dict = Field(default_factory=dict)
    gateway: dict = Field(default_factory=dict)
    activity: dict = Field(default_factory=dict)
    telemetry_history: list[dict] = Field(default_factory=list)


@router.post("/assistant")
def assistant(
    request: AssistantRequest,
    current_user: dict[str, Any] = Depends(require_firebase_user),
) -> dict:
    scope = get_scope_response(request.message)

    if not scope["in_scope"]:
        return {
            "assistant": "DēGlitch AI",
            "status": "out_of_scope",
            "scope": scope,
            "answer": scope["response"],
            "network_context": None,
        }

    context = build_network_context(
        network=request.network,
        vpn=request.vpn,
        gateway=request.gateway,
        activity=request.activity,
        telemetry_history=request.telemetry_history,
    )

    measurements = context["network"]["measurements"]
    vpn = context["vpn"]
    gateway = context["gateway"]

    observations = []

    if measurements.get("latency_ms") is not None:
        observations.append(
            f"Measured network latency is {measurements['latency_ms']} ms."
        )

    if measurements.get("packet_loss_pct") is not None:
        observations.append(
            f"Measured packet loss is {measurements['packet_loss_pct']}%."
        )

    if measurements.get("dns_latency_ms") is not None:
        observations.append(
            f"Measured DNS response time is {measurements['dns_latency_ms']} ms."
        )

    if measurements.get("dns_success_rate") is not None:
        success_percent = round(float(measurements["dns_success_rate"]) * 100, 1)
        observations.append(
            f"DNS probe success rate was {success_percent}%."
        )

    if measurements.get("tcp_connect_success") is False:
        observations.append(
            "The device's TCP connection probe failed."
        )
    elif measurements.get("tcp_connect_success") is True:
        tcp_time = measurements.get("tcp_connect_ms")
        if tcp_time is None:
            observations.append("The device's TCP connection probe succeeded.")
        else:
            observations.append(
                f"The device's TCP connection probe succeeded in {tcp_time} ms."
            )

    if measurements.get("https_status_code") is not None:
        observations.append(
            f"The HTTPS diagnostic returned HTTP status "
            f"{measurements['https_status_code']}."
        )

    if vpn.get("connected") is not None:
        observations.append(
            f"DēGlitch connection active: {vpn['connected']}."
        )

    if vpn.get("connected") is True and vpn.get("protocol"):
        observations.append("Connection service: DēGlitch Secure Tunnel.")

    if vpn.get("gateway_location"):
        observations.append(
            f"VPN gateway location: {vpn['gateway_location']}."
        )

    if gateway.get("status"):
        observations.append(
            f"Gateway status: {gateway['status']}."
        )

    if vpn.get("received_bytes") is not None:
        observations.append(
            f"DēGlitch secure-connection received-byte counter: {vpn['received_bytes']} bytes."
        )

    if vpn.get("sent_bytes") is not None:
        observations.append(
            f"DēGlitch secure-connection sent-byte counter: {vpn['sent_bytes']} bytes."
        )

    if observations:
        recommendations = []

        dns_success_rate = measurements.get("dns_success_rate")
        if dns_success_rate is not None and float(dns_success_rate) < 1.0:
            recommendations.append(
                "Some DNS probes failed. Re-run Diagnostics and check resolver "
                "reachability before changing VPN servers."
            )

        if measurements.get("tcp_connect_success") is False:
            recommendations.append(
                "The TCP probe failed. Check basic internet reachability and "
                "run Diagnostics again; this result alone does not identify "
                "the VPN as the cause."
            )

        https_status = measurements.get("https_status_code")
        if https_status is not None and int(https_status) != 204:
            recommendations.append(
                "The HTTPS diagnostic did not return its expected HTTP 204 "
                "status. Repeat the check and review the detailed diagnostic."
            )

        if (
            measurements.get("tcp_connect_success") is True
            and dns_success_rate is not None
            and float(dns_success_rate) >= 1.0
            and (https_status is None or int(https_status) == 204)
        ):
            recommendations.append(
                "The available DNS, TCP and HTTPS probes succeeded. These "
                "checks do not measure call quality, throughput, gateway RTT, "
                "packet loss or jitter."
            )

        answer = (
            "Here is what I can determine from the network information provided:\\n"
            + "\\n".join(observations)
            + (
                "\\nRECOMMENDED NEXT STEP\\n" + "\\n".join(recommendations)
                if recommendations
                else ""
            )
            + "\\nThese measurements describe the reported connection. "
            "They do not alone establish the cause of a network problem."
        )
    else:
        answer = (
            "I can help with VPNs, networking, connectivity, security, and "
            "DēGlitch. However, I don't currently have network measurements "
            "available in this request. Connect or enable network diagnostics "
            "to help me analyze your current connection. I can still explain "
            "general networking concepts."
        )

    return {
        "assistant": "DēGlitch AI",
        "status": "in_scope",
        "scope": scope,
        "answer": answer,
        "network_context": context,
        "capabilities": {
            "live_internet_retrieval": False,
            "language_model_reasoning": False,
            "network_context_analysis": True,
            "forecast_models_available": True,
        },
    }
