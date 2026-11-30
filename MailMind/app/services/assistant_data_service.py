
import logging
import sqlite3
from pathlib import Path

from app.services.gmail_api_service import fetch_gmail_messages
from app.services.gmail_batch_service import process_gmail_batch
from app.services.calendar_api_service import fetch_calendar_events


logger = logging.getLogger(__name__)

BASE_DIR = Path(__file__).resolve().parents[2]
DB_PATH = BASE_DIR / "mailmind.db"

MAX_EMAILS = 3
MAX_CALENDAR_EVENTS = 50

# Temporary in-memory email analysis cache.
_email_analysis_cache = {}


def get_connected_gmail_email() -> str | None:
    """Find the currently connected Google account."""

    with sqlite3.connect(DB_PATH) as connection:
        result = connection.execute(
            """
            SELECT email
            FROM gmail_accounts
            ORDER BY email
            LIMIT 1
            """
        ).fetchone()

    return result[0] if result else None


async def get_assistant_data(user_id: str) -> dict:
    """
    Fetch Gmail and Calendar data independently
    for the MailMind assistant.
    """

    email = get_connected_gmail_email()

    if not email:
        return {
            "connected": False,
            "email": None,
            "emails": [],
            "calendar_events": [],
            "calendar_connected": False,
            "warnings": ["No Google account is connected."]
        }

    warnings = []
    analyzed_emails = []
    calendar_events = []
    calendar_connected = False

    # -----------------------------------
    # 1. Fetch and analyze Gmail messages
    # -----------------------------------

    try:
        messages = await fetch_gmail_messages(
            email=email,
            max_results=MAX_EMAILS
        )

        if email not in _email_analysis_cache:
            _email_analysis_cache[email] = {}

        account_cache = _email_analysis_cache[email]

        new_messages = [
            message
            for message in messages
            if message.get("id") not in account_cache
        ]

        if new_messages:
            logger.info(
                "Analyzing %s new Gmail messages.",
                len(new_messages)
            )

            batch_result = await process_gmail_batch(
                new_messages,
                max_concurrent=1
            )

            for item in batch_result["results"]:
                if item["success"]:
                    account_cache[item["email_id"]] = item
                else:
                    warnings.append(
                        f"Could not analyze email "
                        f"{item['email_id']}: {item['error']}"
                    )

        analyzed_emails = [
            account_cache[message["id"]]
            for message in messages
            if message.get("id") in account_cache
        ]

    except Exception:
        logger.exception("Failed to retrieve Gmail data.")
        warnings.append(
            "Unable to retrieve Gmail data. Please try again."
        )

    # -----------------------------------
    # 2. Fetch Google Calendar events
    # -----------------------------------

    try:
        calendar_events = await fetch_calendar_events(
            email=email,
            max_results=MAX_CALENDAR_EVENTS
        )

        calendar_connected = True

        logger.info(
            "Retrieved %s Google Calendar events.",
            len(calendar_events)
        )

    except Exception:
        logger.exception("Failed to retrieve Calendar data.")
        warnings.append(
            "Unable to retrieve Google Calendar data. "
            "Please check Calendar authorization."
        )

    # -----------------------------------
    # 3. Return combined assistant data
    # -----------------------------------

    return {
        "connected": True,
        "email": email,
        "emails": analyzed_emails,
        "calendar_events": [
            event.model_dump()
            for event in calendar_events
        ],
        "calendar_connected": calendar_connected,
        "warnings": warnings
    }
