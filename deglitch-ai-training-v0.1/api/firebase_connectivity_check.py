import sys

from api.firebase_auth import _get_firebase_app
from firebase_admin import auth, firestore

print("\n=== FIREBASE ADMIN INITIALIZATION ===")

try:
    app = _get_firebase_app()
    print("Firebase Admin initialization: SUCCESS")
    print("Firebase project:", app.project_id)
except Exception as exc:
    print("Firebase Admin initialization: FAILED")
    print(type(exc).__name__, str(exc))
    sys.exit(1)

print("\n=== FIREBASE AUTHENTICATION ACCESS ===")

try:
    page = auth.list_users(max_results=1, app=app)
    print(
        "Firebase Authentication read: SUCCESS",
        f"({len(page.users)} account(s) returned)"
    )
except Exception as exc:
    print("Firebase Authentication read: FAILED")
    print(type(exc).__name__, str(exc))
    sys.exit(2)

print("\n=== FIRESTORE READ ACCESS ===")

try:
    db = firestore.client(app=app)

    documents = list(
        db.collection("deglitch_access_smoke_test")
        .limit(1)
        .stream()
    )

    print("Firestore read: SUCCESS")
    print("Diagnostic documents returned:", len(documents))

except Exception as exc:
    print("Firestore read: FAILED")
    print(type(exc).__name__, str(exc))
    sys.exit(3)

print("\nALL FIREBASE CONNECTIVITY CHECKS PASSED.")
