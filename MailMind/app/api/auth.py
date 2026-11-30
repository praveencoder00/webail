
import os
import json
import sqlite3
from pathlib import Path

from cryptography.fernet import Fernet, InvalidToken
from fastapi import APIRouter, Request, HTTPException
from authlib.integrations.starlette_client import OAuth

router = APIRouter(
    prefix="/api/auth",
    tags=["Google Authentication"]
)

# Project paths
BASE_DIR = Path(__file__).resolve().parents[2]
DB_PATH = BASE_DIR / "mailmind.db"

# Load encryption key
ENCRYPTION_KEY = os.getenv("GOOGLE_TOKEN_ENCRYPTION_KEY")

if not ENCRYPTION_KEY:
    raise RuntimeError(
        "GOOGLE_TOKEN_ENCRYPTION_KEY is missing from .env"
    )

cipher = Fernet(ENCRYPTION_KEY.encode())


# Create SQLite database table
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


# Google OAuth scopes: Gmail + Calendar
GOOGLE_SCOPES = [
    "openid",
    "email",
    "profile",
    "https://www.googleapis.com/auth/gmail.readonly",
    "https://www.googleapis.com/auth/calendar.events",
]

# Google OAuth setup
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

        # Encrypt the complete Google token
        token_json = json.dumps(dict(token), default=str)

        encrypted_token = cipher.encrypt(
            token_json.encode()
        ).decode()

        # Save encrypted token in existing SQLite table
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

        return {
            "success": True,
            "message": (
                "Google connected successfully! "
                "Gmail and Calendar permissions authorized."
            ),
            "email": email,
            "gmail_connected": True,
            "calendar_permission_requested": True
        }

    except InvalidToken:
        raise HTTPException(
            status_code=500,
            detail="Could not encrypt Google authorization"
        )

    except HTTPException:
        raise

    except Exception as error:
        raise HTTPException(
            status_code=400,
            detail=f"Google authentication failed: {str(error)}"
        )


@router.get("/gmail/status")
async def gmail_status(email: str):
    with sqlite3.connect(DB_PATH) as connection:
        result = connection.execute(
            "SELECT email FROM gmail_accounts WHERE email = ?",
            (email,)
        ).fetchone()

    return {
        "connected": result is not None,
        "email": result[0] if result else None
    }


@router.get("/calendar/status")
async def calendar_status(email: str):
    with sqlite3.connect(DB_PATH) as connection:
        result = connection.execute(
            "SELECT encrypted_token FROM gmail_accounts WHERE email = ?",
            (email,)
        ).fetchone()

    if not result:
        return {
            "connected": False,
            "email": email
        }

    try:
        token_json = cipher.decrypt(
            result[0].encode()
        ).decode()

        token_data = json.loads(token_json)

        scopes = token_data.get("scope", "")

        calendar_scope = (
            "https://www.googleapis.com/auth/calendar.events"
        )

        connected = calendar_scope in scopes.split()

        return {
            "connected": connected,
            "email": email
        }

    except (InvalidToken, ValueError, TypeError):
        return {
            "connected": False,
            "email": email
        }
