
from __future__ import annotations

import logging
import os
from threading import RLock
from typing import Any

import firebase_admin
from firebase_admin import auth
from firebase_admin import exceptions as firebase_exceptions
from fastapi import Header, HTTPException
from google.auth.exceptions import DefaultCredentialsError


logger = logging.getLogger(__name__)

FIREBASE_APP_NAME = "deglitch-api"
_APP_LOCK = RLock()


def _get_firebase_app() -> firebase_admin.App:
    """Initialize Firebase Admin using server-side ADC credentials."""

    project_id = os.getenv("FIREBASE_PROJECT_ID", "").strip()

    if not project_id:
        raise HTTPException(
            status_code=503,
            detail="Firebase project configuration is missing.",
        )

    try:
        return firebase_admin.get_app(FIREBASE_APP_NAME)
    except ValueError:
        pass

    with _APP_LOCK:
        try:
            return firebase_admin.get_app(FIREBASE_APP_NAME)
        except ValueError:
            pass

        try:
            return firebase_admin.initialize_app(
                options={"projectId": project_id},
                name=FIREBASE_APP_NAME,
            )

        except DefaultCredentialsError:
            logger.error(
                "Firebase Application Default Credentials are unavailable."
            )
            raise HTTPException(
                status_code=503,
                detail="Firebase server credentials are not configured.",
            ) from None

        except Exception as exc:
            logger.exception(
                "Firebase Admin initialization failed: %s",
                type(exc).__name__,
            )
            raise HTTPException(
                status_code=503,
                detail="Firebase authentication is temporarily unavailable.",
            ) from None


def require_firebase_user(
    authorization: str | None = Header(default=None, alias="Authorization"),
) -> dict[str, Any]:
    """Require and verify a Firebase Bearer ID token."""

    unauthorized = HTTPException(
        status_code=401,
        detail="A valid Firebase Bearer token is required.",
        headers={"WWW-Authenticate": "Bearer"},
    )

    if not authorization:
        logger.warning(
            "Firebase authentication rejected: Authorization header missing."
        )
        raise unauthorized

    scheme, separator, token = authorization.partition(" ")

    token = token.strip()

    if (
        not separator
        or scheme.lower() != "bearer"
        or not token
        or " " in token
    ):
        raise unauthorized

    app = _get_firebase_app()

    try:
        decoded = auth.verify_id_token(
            token,
            app=app,
            check_revoked=True,
        )

    except (
        auth.InvalidIdTokenError,
        auth.UserDisabledError,
        auth.UserNotFoundError,
        ValueError,
    ) as exc:
        logger.warning(
            "Firebase ID token verification rejected: %s",
            type(exc).__name__,
        )
        raise unauthorized from None

    except DefaultCredentialsError:
        logger.error("Firebase credentials are unavailable during verification.")
        raise HTTPException(
            status_code=503,
            detail="Firebase server credentials are not configured.",
        ) from None

    except firebase_exceptions.FirebaseError as exc:
        logger.warning(
            "Firebase token verification failed: %s",
            type(exc).__name__,
        )
        raise HTTPException(
            status_code=503,
            detail="Firebase token verification is temporarily unavailable.",
        ) from None

    uid = decoded.get("uid")

    if not isinstance(uid, str) or not uid:
        raise unauthorized

    firebase_claims = decoded.get("firebase") or {}

    return {
        "uid": uid,
        "email": decoded.get("email"),
        "email_verified": bool(decoded.get("email_verified", False)),
        "auth_time": decoded.get("auth_time"),
        "sign_in_provider": (
            firebase_claims.get("sign_in_provider")
            if isinstance(firebase_claims, dict)
            else None
        ),
    }
