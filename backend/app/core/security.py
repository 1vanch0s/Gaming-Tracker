from __future__ import annotations

import json
from functools import lru_cache

import firebase_admin
from firebase_admin import auth, credentials

from app.core.config import settings


@lru_cache
def init_firebase() -> bool:
    if firebase_admin._apps:
        return True

    if settings.auth_mode != 'firebase':
        return False

    if settings.firebase_credentials_json:
        cred_payload = json.loads(settings.firebase_credentials_json)
        cred = credentials.Certificate(cred_payload)
        firebase_admin.initialize_app(cred)
        return True

    firebase_admin.initialize_app()
    return True


class FirebaseTokenVerifier:
    def verify(self, token: str) -> dict:
        init_firebase()
        return auth.verify_id_token(token, check_revoked=False)
