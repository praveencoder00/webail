
import os
import json
import time
import sqlite3
import logging
from pathlib import Path

import httpx
from cryptography.fernet import Fernet, InvalidToken
from dotenv import load_dotenv


logger = logging.getLogger(__name__)

BASE_DIR = Path(__file__).resolve().parents[2]
DB_PATH = BASE_DIR / "mailmind.db"

load_dotenv(BASE_DIR / ".env")

ENCRYPTION_KEY = os.getenv("GOOGLE_TOKEN_ENCRYPTION_KEY")
CLIENT_ID = os.getenv("GOOGLE_CLIENT_ID")
CLIENT_SECRET = os.getenv("GOOGLE_CLIENT_SECRET")

if not ENCRYPTION_KEY:
    raise RuntimeError("GOOGLE_TOKEN_ENCRYPTION_KEY is missing.")

cipher = Fernet(ENCRYPTION_KEY.encode())


def load_token_data(email: str) -> dict:
    with sqlite3.connect(DB_PATH) as connection:
        result = connection.execute(
            "SELECT encrypted_token FROM gmail_accounts WHERE email = ?",
            (email,)
        ).fetchone()

    if not result:
        raise ValueError("Gmail account is not connected.")

    try:
        return json.loads(
            cipher.decrypt(result[0].encode()).decode()
        )
    except (InvalidToken, ValueError, TypeError):
        raise ValueError("Could not decrypt Gmail authorization.")


def save_token_data(email: str, token_data: dict) -> None:
    encrypted_token = cipher.encrypt(
        json.dumps(token_data).encode()
    ).decode()

    with sqlite3.connect(DB_PATH) as connection:
        connection.execute(
            """
            UPDATE gmail_accounts
            SET encrypted_token = ?
            WHERE email = ?
            """,
            (encrypted_token, email)
        )
        connection.commit()


async def refresh_gmail_access_token(email: str) -> str:
    token_data = load_token_data(email)
    refresh_token = token_data.get("refresh_token")

    if not refresh_token:
        raise ValueError(
            "Google refresh token is missing. "
            "Reconnect Gmail using Google OAuth consent."
        )

    if not CLIENT_ID or not CLIENT_SECRET:
        raise RuntimeError("Google OAuth client configuration is missing.")

    async with httpx.AsyncClient(timeout=30) as client:
        response = await client.post(
            "https://oauth2.googleapis.com/token",
            data={
                "client_id": CLIENT_ID,
                "client_secret": CLIENT_SECRET,
                "refresh_token": refresh_token,
                "grant_type": "refresh_token",
            }
        )

    if response.status_code != 200:
        logger.error(
            "Google token refresh failed with HTTP %s",
            response.status_code
        )
        raise ValueError(
            "Google authorization could not be refreshed. "
            "Reconnect Gmail."
        )

    refreshed = response.json()

    new_access_token = refreshed.get("access_token")
    if not new_access_token:
        raise ValueError("Google did not return a new access token.")

    # Preserve refresh_token and other existing token metadata.
    token_data.update(refreshed)
    token_data["refresh_token"] = refresh_token
    token_data["expires_at"] = (
        time.time() + int(refreshed.get("expires_in", 3600))
    )

    save_token_data(email, token_data)

    logger.info("Successfully refreshed Gmail access token.")

    return new_access_token


async def get_valid_gmail_access_token(email: str) -> str:
    token_data = load_token_data(email)

    access_token = token_data.get("access_token")
    if not access_token:
        raise ValueError("Gmail access token is missing. Reconnect Gmail.")

    expires_at = token_data.get("expires_at")

    # Refresh slightly before expiry to avoid requests using
    # a token that is about to expire.
    if expires_at and float(expires_at) <= time.time() + 60:
        return await refresh_gmail_access_token(email)

    return access_token


async def fetch_gmail_messages(
    email: str,
    max_results: int = 10
) -> list[dict]:

    if not 1 <= max_results <= 50:
        raise ValueError("max_results must be between 1 and 50.")

    access_token = await get_valid_gmail_access_token(email)

    headers = {
        "Authorization": f"Bearer {access_token}"
    }

    async with httpx.AsyncClient(timeout=30) as client:

        response = await client.get(
            "https://gmail.googleapis.com/gmail/v1/users/me/messages",
            headers=headers,
            params={
                "maxResults": max_results,
                "labelIds": "INBOX"
            }
        )

        # If Google rejects the token, refresh and retry once.
        if response.status_code == 401:
            access_token = await refresh_gmail_access_token(email)
            headers["Authorization"] = f"Bearer {access_token}"

            response = await client.get(
                "https://gmail.googleapis.com/gmail/v1/users/me/messages",
                headers=headers,
                params={
                    "maxResults": max_results,
                    "labelIds": "INBOX"
                }
            )

        if response.status_code != 200:
            logger.error(
                "Gmail message list failed: HTTP %s",
                response.status_code
            )
            raise RuntimeError("Could not retrieve Gmail message IDs.")

        message_ids = response.json().get("messages", [])
        messages = []

        for item in message_ids:
            detail_response = await client.get(
                f"https://gmail.googleapis.com/gmail/v1/users/me/messages/{item['id']}",
                headers=headers,
                params={"format": "full"}
            )

            if detail_response.status_code == 401:
                access_token = await refresh_gmail_access_token(email)
                headers["Authorization"] = f"Bearer {access_token}"

                detail_response = await client.get(
                    f"https://gmail.googleapis.com/gmail/v1/users/me/messages/{item['id']}",
                    headers=headers,
                    params={"format": "full"}
                )

            if detail_response.status_code == 200:
                messages.append(detail_response.json())
            else:
                logger.warning(
                    "Could not retrieve Gmail message details: HTTP %s",
                    detail_response.status_code
                )

    return messages
