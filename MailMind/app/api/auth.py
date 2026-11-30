
import os
import json
import sqlite3
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parents[2]
DB_PATH = BASE_DIR / "mailmind.db"

load_dotenv(BASE_DIR / ".env")

from cryptography.fernet import Fernet, InvalidToken
from fastapi import APIRouter, Request, HTTPException
from authlib.integrations.starlette_client import OAuth


router = APIRouter(
    prefix="/api/auth",
    tags=["Google Authentication"]
)

ENCRYPTION_KEY = os.getenv("GOOGLE_TOKEN_ENCRYPTION_KEY")

if not ENCRYPTION_KEY:
    raise RuntimeError("GOOGLE_TOKEN_ENCRYPTION_KEY is missing from .env")

cipher = Fernet(ENCRYPTION_KEY.encode())


def initialize_database():
    with sqlite3.connect(DB_PATH) as connection:
        connection.execute("""
            CREATE TABLE IF NOT EXISTS gmail_accounts (
                email TEXT PRIMARY KEY,
                encrypted_token TEXT NOT NULL
            )
        """)
        connection.commit()


initialize_database()


GOOGLE_SCOPES = [
    "openid",
    "email",
    "profile",
    "https://www.googleapis.com/auth/gmail.readonly",
    "https://www.googleapis.com/auth/calendar.events",
]


oauth = OAuth()

oauth.register(
    name="google",
    client_id=os.getenv("GOOGLE_CLIENT_ID"),
    client_secret=os.getenv("GOOGLE_CLIENT_SECRET"),
    server_metadata_url=(
        "https://accounts.google.com/.well-known/openid-configuration"
    ),
    client_kwargs={
        "scope": " ".join(GOOGLE_SCOPES)
    },
)


def get_saved_token(email: str) -> dict | None:
    with sqlite3.connect(DB_PATH) as connection:
        result = connection.execute(
            "SELECT encrypted_token FROM gmail_accounts WHERE email = ?",
            (email,)
        ).fetchone()

    if not result:
        return None

    try:
        return json.loads(
            cipher.decrypt(result[0].encode()).decode()
        )
    except (InvalidToken, ValueError, TypeError):
        return None


def save_token(email: str, token_data: dict):
    encrypted_token = cipher.encrypt(
        json.dumps(token_data).encode()
    ).decode()

    with sqlite3.connect(DB_PATH) as connection:
        connection.execute(
            """
            INSERT INTO gmail_accounts (email, encrypted_token)
            VALUES (?, ?)
            ON CONFLICT(email)
            DO UPDATE SET encrypted_token = excluded.encrypted_token
            """,
            (email, encrypted_token)
        )
        connection.commit()


@router.get("/google")
async def google_login(request: Request):
    redirect_uri = os.getenv("GOOGLE_REDIRECT_URI")

    if not redirect_uri:
        raise HTTPException(
            status_code=500,
            detail="Google redirect URI is missing"
        )

    return await oauth.google.authorize_redirect(
        request,
        redirect_uri,
        access_type="offline",
        prompt="consent"
    )


@router.get("/google/callback")
async def google_callback(request: Request):
    try:
        token = await oauth.google.authorize_access_token(request)

        user_info = token.get("userinfo")

        if not user_info:
            user_info = await oauth.google.userinfo(token=token)

        email = user_info.get("email")

        if not email:
            raise HTTPException(
                status_code=400,
                detail="Google account email not received"
            )

        token_data = dict(token)

        # Google may omit refresh_token on subsequent authorizations.
        # Preserve the previously saved one when that happens.
        previous_token = get_saved_token(email)

        if not token_data.get("refresh_token") and previous_token:
            token_data["refresh_token"] = previous_token.get("refresh_token")

        if not token_data.get("refresh_token"):
            raise HTTPException(
                status_code=400,
                detail=(
                    "Google did not provide a refresh token. "
                    "Please revoke the existing MailMind Google access "
                    "and reconnect using consent."
                )
            )

        save_token(email, token_data)

        return {
            "success": True,
            "message": "Google connected successfully.",
            "email": email,
            "gmail_connected": True,
            "calendar_permission_requested": True,
            "refresh_token_available": True
        }

    except HTTPException:
        raise

    except Exception:
        raise HTTPException(
            status_code=400,
            detail="Google authentication failed."
        )


@router.get("/gmail/status")
async def gmail_status(email: str):
    token_data = get_saved_token(email)

    return {
        "connected": token_data is not None,
        "email": email if token_data else None,
        "refresh_token_available": bool(
            token_data and token_data.get("refresh_token")
        )
    }


@router.get("/calendar/status")
async def calendar_status(email: str):
    token_data = get_saved_token(email)

    if not token_data:
        return {
            "connected": False,
            "email": email
        }

    scopes = token_data.get("scope", "")

    calendar_scope = (
        "https://www.googleapis.com/auth/calendar.events"
    )

    return {
        "connected": calendar_scope in scopes.split(),
        "email": email
    }
