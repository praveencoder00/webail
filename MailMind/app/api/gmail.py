
import os
import json
import sqlite3
from pathlib import Path

import httpx
from cryptography.fernet import Fernet
from fastapi import APIRouter, HTTPException

router = APIRouter(
    prefix="/api/gmail",
    tags=["Gmail"]
)

BASE_DIR = Path(__file__).resolve().parents[2]
DB_PATH = BASE_DIR / "mailmind.db"

cipher = Fernet(
    os.getenv("GOOGLE_TOKEN_ENCRYPTION_KEY", "").encode()
)


@router.get("/inbox")
async def get_inbox(email: str):
    # Find the saved Gmail authorization
    with sqlite3.connect(DB_PATH) as connection:
        result = connection.execute(
            "SELECT encrypted_token FROM gmail_accounts WHERE email = ?",
            (email,)
        ).fetchone()

    if not result:
        raise HTTPException(
            status_code=404,
            detail="Gmail account is not connected"
        )

    try:
        encrypted_token = result[0].encode()
        token_data = json.loads(cipher.decrypt(encrypted_token))

    except Exception:
        raise HTTPException(
            status_code=500,
            detail="Could not read saved Gmail authorization"
        )

    access_token = token_data.get("access_token")

    if not access_token:
        raise HTTPException(
            status_code=401,
            detail="Google access token is missing. Reconnect Gmail."
        )

    headers = {
        "Authorization": f"Bearer {access_token}"
    }

    async with httpx.AsyncClient(timeout=20) as client:
        # Get the latest 10 email IDs
        response = await client.get(
            "https://gmail.googleapis.com/gmail/v1/users/me/messages",
            headers=headers,
            params={"maxResults": 10}
        )

        if response.status_code == 401:
            raise HTTPException(
                status_code=401,
                detail="Gmail authorization expired. Reconnect Gmail."
            )

        if response.status_code != 200:
            raise HTTPException(
                status_code=502,
                detail="Could not retrieve Gmail messages"
            )

        message_data = response.json()
        messages = []

        # Retrieve details for each email
        for item in message_data.get("messages", []):
            detail_response = await client.get(
                f"https://gmail.googleapis.com/gmail/v1/users/me/messages/{item['id']}",
                headers=headers,
                params={
                    "format": "metadata",
                    "metadataHeaders": ["Subject", "From", "Date"]
                }
            )

            if detail_response.status_code != 200:
                continue

            detail = detail_response.json()

            headers_list = detail.get("payload", {}).get("headers", [])

            email_headers = {
                header["name"].lower(): header["value"]
                for header in headers_list
            }

            messages.append({
                "id": detail.get("id"),
                "subject": email_headers.get("subject", "(No subject)"),
                "from": email_headers.get("from", "Unknown sender"),
                "date": email_headers.get("date", ""),
                "snippet": detail.get("snippet", "")
            })

    return {
        "success": True,
        "email": email,
        "total": len(messages),
        "messages": messages
    }
