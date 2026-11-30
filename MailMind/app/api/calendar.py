
import json
import sqlite3
from pathlib import Path
from datetime import datetime, timezone

from fastapi import APIRouter, HTTPException
from cryptography.fernet import Fernet, InvalidToken
from google.oauth2.credentials import Credentials
from googleapiclient.discovery import build
from googleapiclient.errors import HttpError

import os

router = APIRouter(
    prefix="/api/calendar",
    tags=["Google Calendar"]
)

BASE_DIR = Path(__file__).resolve().parents[2]
DB_PATH = BASE_DIR / "mailmind.db"

ENCRYPTION_KEY = os.getenv("GOOGLE_TOKEN_ENCRYPTION_KEY")

if not ENCRYPTION_KEY:
    raise RuntimeError("GOOGLE_TOKEN_ENCRYPTION_KEY is missing")

cipher = Fernet(ENCRYPTION_KEY.encode())


def get_google_credentials(email: str):
    with sqlite3.connect(DB_PATH) as connection:
        result = connection.execute(
            "SELECT encrypted_token FROM gmail_accounts WHERE email = ?",
            (email,)
        ).fetchone()

    if not result:
        raise HTTPException(
            status_code=404,
            detail="Google account is not connected"
        )

    try:
        token_json = cipher.decrypt(
            result[0].encode()
        ).decode()

        token_data = json.loads(token_json)

        scopes = token_data.get("scope", "")

        required_scope = (
            "https://www.googleapis.com/auth/calendar.events"
        )

        if required_scope not in scopes.split():
            raise HTTPException(
                status_code=403,
                detail="Calendar permission missing. Reconnect Google."
            )

        credentials = Credentials(
            token=token_data.get("access_token"),
            refresh_token=token_data.get("refresh_token"),
            token_uri="https://oauth2.googleapis.com/token",
            client_id=os.getenv("GOOGLE_CLIENT_ID"),
            client_secret=os.getenv("GOOGLE_CLIENT_SECRET"),
            scopes=scopes.split()
        )

        return credentials

    except InvalidToken:
        raise HTTPException(
            status_code=500,
            detail="Could not decrypt Google authorization"
        )


@router.get("/events")
def get_calendar_events(email: str, max_results: int = 20):
    try:
        credentials = get_google_credentials(email)

        service = build(
            "calendar",
            "v3",
            credentials=credentials,
            cache_discovery=False
        )

        now = datetime.now(timezone.utc).isoformat()

        result = service.events().list(
            calendarId="primary",
            timeMin=now,
            maxResults=min(max_results, 100),
            singleEvents=True,
            orderBy="startTime"
        ).execute()

        events = []

        for event in result.get("items", []):
            start = event.get("start", {})
            end = event.get("end", {})

            events.append({
                "id": event.get("id"),
                "title": event.get("summary", "(No title)"),
                "description": event.get("description", ""),
                "start": start.get("dateTime", start.get("date")),
                "end": end.get("dateTime", end.get("date")),
                "location": event.get("location", ""),
                "status": event.get("status", "")
            })

        return {
            "success": True,
            "email": email,
            "total": len(events),
            "events": events
        }

    except HTTPException:
        raise

    except HttpError as error:
        raise HTTPException(
            status_code=502,
            detail=f"Google Calendar API error: {error}"
        )

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=f"Could not fetch calendar events: {str(error)}"
        )
