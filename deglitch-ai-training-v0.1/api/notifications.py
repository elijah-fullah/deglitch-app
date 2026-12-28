from __future__ import annotations

import hashlib
import logging
from typing import Literal

from firebase_admin import firestore, messaging
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field

from api.firebase_auth import _get_firebase_app, require_firebase_user

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/v1/notifications", tags=["notifications"])


@router.get("/health")
def notification_api_health():
    """Non-sensitive route check; confirms this router is deployed and mounted."""
    return {
        "service": "deglitch-notifications",
        "status": "ok",
        "routes": [
            "/v1/notifications/register-device",
            "/v1/notifications/unregister-device",
            "/v1/notifications/publish",
        ],
    }


class PublishNotificationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(min_length=1, max_length=120)
    body: str = Field(min_length=1, max_length=1500)
    category: str = Field(default="General", min_length=1, max_length=40)
    audience: Literal["all", "personal"]
    recipient_uid: str | None = Field(default=None, max_length=128)


class RegisterDeviceRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    token: str = Field(min_length=100, max_length=4096)
    platform: str = Field(default="unknown", min_length=1, max_length=24)


class UnregisterDeviceRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    token: str = Field(min_length=100, max_length=4096)


def _db_and_app():
    app = _get_firebase_app()
    return firestore.client(app=app), app


def _profile_for_uid(db, uid: str):
    """Resolve both current UID-keyed and legacy auto-ID user profiles."""
    direct = db.collection("users").document(uid)
    direct_snapshot = direct.get()
    if direct_snapshot.exists and (direct_snapshot.to_dict() or {}).get("id") == uid:
        return direct, direct_snapshot.to_dict() or {}

    matches = list(db.collection("users").where("id", "==", uid).limit(2).stream())
    if not matches:
        raise HTTPException(status_code=404, detail="The requested DēGlitch user profile was not found.")
    if len(matches) > 1:
        raise HTTPException(status_code=409, detail="Multiple user profiles were found for this account.")
    return matches[0].reference, matches[0].to_dict() or {}


def _normalized_role(value: object) -> str:
    if not isinstance(value, str):
        return ""
    return "".join(ch for ch in value.strip().lower() if ch.isalnum())


def _require_super_profile(db, uid: str):
    profile_ref, profile = _profile_for_uid(db, uid)
    role = _normalized_role(profile.get("role"))
    if role not in {"super", "superadmin", "superuser"}:
        raise HTTPException(status_code=403, detail="Only an authorized DēGlitch super account can publish notifications.")
    if profile.get("isDeleted") is True or str(profile.get("status", "active")).strip().lower() not in {"active", "enabled"}:
        raise HTTPException(status_code=403, detail="This super account is not active and cannot publish notifications.")
    return profile_ref, profile


def _token_document_id(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def _device_token_records(db, profile_ref=None):
    if profile_ref is not None:
        snapshots = profile_ref.collection("device_tokens").stream()
    else:
        snapshots = db.collection_group("device_tokens").stream()
    records = []
    seen = set()
    for snapshot in snapshots:
        data = snapshot.to_dict() or {}
        token = data.get("token")
        if isinstance(token, str) and token and token not in seen:
            seen.add(token)
            records.append((token, snapshot.reference))
    return records


@router.post("/register-device")
def register_device(
    payload: RegisterDeviceRequest,
    current_user: dict = Depends(require_firebase_user),
):
    """Bind this installation's FCM token to the authenticated Firebase UID."""
    db, _ = _db_and_app()
    uid = current_user["uid"]
    profile_ref, _ = _profile_for_uid(db, uid)
    token = payload.token.strip()

    # An FCM token represents one app installation. Remove any stale owner
    # records before assigning it to the currently authenticated account.
    matches = list(db.collection_group("device_tokens").where("token", "==", token).stream())
    batch = db.batch()
    for snapshot in matches:
        batch.delete(snapshot.reference)
    token_ref = profile_ref.collection("device_tokens").document(_token_document_id(token))
    batch.set(token_ref, {
        "token": token,
        "platform": payload.platform,
        "updatedAt": firestore.SERVER_TIMESTAMP,
        "schemaVersion": 1,
    })
    batch.commit()
    return {"registered": True}


@router.post("/unregister-device")
def unregister_device(
    payload: UnregisterDeviceRequest,
    current_user: dict = Depends(require_firebase_user),
):
    """Remove this app installation's FCM token on explicit sign-out."""
    db, _ = _db_and_app()
    profile_ref, _ = _profile_for_uid(db, current_user["uid"])
    token = payload.token.strip()
    reference = profile_ref.collection("device_tokens").document(_token_document_id(token))
    reference.delete()
    return {"unregistered": True}


@router.post("/publish")
def publish_notification(
    payload: PublishNotificationRequest,
    current_user: dict = Depends(require_firebase_user),
):
    """Create an in-app notification and send the matching FCM notification."""
    db, app = _db_and_app()
    _require_super_profile(db, current_user["uid"])

    title = payload.title.strip()
    body = payload.body.strip()
    category = payload.category.strip() or "General"
    if not title or not body:
        raise HTTPException(status_code=422, detail="Notification title and message cannot be empty.")

    if payload.audience == "all":
        notice_ref = db.collection("app_notifications").document()
        notice_ref.set({
            "title": title,
            "body": body,
            "category": category,
            "published": True,
            "createdAt": firestore.SERVER_TIMESTAMP,
            "createdBy": current_user["uid"],
            "schemaVersion": 1,
        })
        token_records = _device_token_records(db)
    else:
        recipient_uid = (payload.recipient_uid or "").strip()
        if not recipient_uid:
            raise HTTPException(status_code=422, detail="recipient_uid is required for a personal notification.")
        recipient_ref, _ = _profile_for_uid(db, recipient_uid)
        notice_ref = recipient_ref.collection("notifications").document()
        notice_ref.set({
            "title": title,
            "body": body,
            "category": category,
            "createdAt": firestore.SERVER_TIMESTAMP,
            "createdBy": current_user["uid"],
            "readAt": None,
            "schemaVersion": 1,
        })
        token_records = _device_token_records(db, recipient_ref)

    unique_tokens = []
    token_refs = {}
    for token, reference in token_records:
        if token not in token_refs:
            unique_tokens.append(token)
            token_refs[token] = reference

    push_sent = 0
    push_failed = 0
    invalid_token_refs = []
    if unique_tokens:
        # FCM accepts at most 500 registration tokens per multicast request.
        for start in range(0, len(unique_tokens), 500):
            token_batch = unique_tokens[start:start + 500]
            message = messaging.MulticastMessage(
                notification=messaging.Notification(title=title, body=body),
                data={
                    "type": "deglitch_notification",
                    "notification_id": notice_ref.id,
                    "category": category[:40],
                },
                tokens=token_batch,
            )
            try:
                result = messaging.send_each_for_multicast(message, app=app)
                push_sent += result.success_count
                push_failed += result.failure_count
                for index, response in enumerate(result.responses):
                    if response.success:
                        continue
                    exception = response.exception
                    error_code = getattr(exception, "code", None)
                    exception_name = type(exception).__name__ if exception else ""
                    if exception_name == "UnregisteredError" or error_code == "registration-token-not-registered":
                        token_ref = token_refs.get(token_batch[index])
                        if token_ref is not None:
                            invalid_token_refs.append(token_ref)
            except Exception as exc:  # saved feed remains usable even if FCM is unavailable
                logger.exception("FCM notification batch failed: %s", type(exc).__name__)
                push_failed += len(token_batch)

    for reference in invalid_token_refs:
        try:
            reference.delete()
        except Exception:
            logger.warning("Could not remove an invalid FCM token record.")

    if not unique_tokens:
        message = "Notification published to the in-app feed. No registered devices were available for push delivery."
    elif push_failed:
        message = f"Notification published. Push delivered to {push_sent} device(s); {push_failed} could not be reached."
    else:
        message = f"Notification published and delivered to {push_sent} device(s)."

    return {
        "notification_id": notice_ref.id,
        "saved": True,
        "push_sent": push_sent,
        "push_failed": push_failed,
        "token_count": len(unique_tokens),
        "message": message,
    }
