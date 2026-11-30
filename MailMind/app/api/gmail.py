
import base64
import logging
from html.parser import HTMLParser

import httpx
from fastapi import APIRouter, HTTPException

from app.services.gmail_api_service import get_valid_gmail_access_token


logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/api/gmail",
    tags=["Gmail"]
)

GMAIL_API = "https://gmail.googleapis.com/gmail/v1/users/me"


class HTMLTextExtractor(HTMLParser):
    """Convert HTML email content into readable plain text."""

    def __init__(self):
        super().__init__()
        self.text_parts = []

    def handle_data(self, data):
        text = data.strip()
        if text:
            self.text_parts.append(text)

    def get_text(self):
        return "\n".join(self.text_parts)


def decode_body(data: str) -> str:
    """Decode Gmail's URL-safe Base64 message body."""
    if not data:
        return ""

    try:
        padding = "=" * (-len(data) % 4)
        decoded = base64.urlsafe_b64decode(data + padding)
        return decoded.decode("utf-8", errors="replace")
    except Exception:
        logger.exception("Could not decode Gmail message body.")
        return ""


def extract_message_body(payload: dict) -> str:
    """Extract plain text, falling back to HTML if necessary."""

    plain_parts = []
    html_parts = []

    def process_part(part):
        mime_type = part.get("mimeType", "")
        body_data = part.get("body", {}).get("data")

        if body_data:
            decoded = decode_body(body_data)

            if mime_type == "text/plain":
                plain_parts.append(decoded)
            elif mime_type == "text/html":
                html_parts.append(decoded)

        for child in part.get("parts", []):
            process_part(child)

    process_part(payload)

    if plain_parts:
        return "\n\n".join(plain_parts).strip()

    if html_parts:
        extractor = HTMLTextExtractor()
        extractor.feed("\n".join(html_parts))
        return extractor.get_text().strip()

    return ""


def get_headers(payload: dict) -> dict:
    headers = payload.get("headers", [])

    return {
        header.get("name", "").lower(): header.get("value", "")
        for header in headers
    }


async def get_access_token(email: str) -> str:
    try:
        token = await get_valid_gmail_access_token(email)

        if not token:
            raise HTTPException(
                status_code=401,
                detail="Could not obtain Gmail access token. Reconnect Gmail."
            )

        return token

    except HTTPException:
        raise
    except Exception:
        logger.exception("Failed to obtain Gmail access token.")
        raise HTTPException(
            status_code=401,
            detail="Gmail authorization failed. Reconnect Gmail."
        )


async def gmail_request(email: str, endpoint: str, params: dict = None):
    access_token = await get_access_token(email)

    headers = {
        "Authorization": f"Bearer {access_token}"
    }

    async with httpx.AsyncClient(timeout=30) as client:
        response = await client.get(
            f"{GMAIL_API}/{endpoint}",
            headers=headers,
            params=params
        )

    if response.status_code == 401:
        raise HTTPException(
            status_code=401,
            detail="Gmail authorization expired. Reconnect Gmail."
        )

    if response.status_code == 404:
        raise HTTPException(
            status_code=404,
            detail="Email not found."
        )

    if response.status_code != 200:
        logger.error(
            "Gmail API error: %s %s",
            response.status_code,
            response.text[:500]
        )
        raise HTTPException(
            status_code=502,
            detail="Could not retrieve Gmail message."
        )

    return response.json()


@router.get("/inbox")
async def get_inbox(email: str):
    """Retrieve the latest 10 emails with metadata."""

    message_data = await gmail_request(
        email=email,
        endpoint="messages",
        params={"maxResults": 10}
    )

    messages = []

    for item in message_data.get("messages", []):
        try:
            detail = await gmail_request(
                email=email,
                endpoint=f"messages/{item['id']}",
                params={
                    "format": "metadata",
                    "metadataHeaders": ["Subject", "From", "Date"]
                }
            )

            headers = get_headers(detail.get("payload", {}))

            messages.append({
                "id": detail.get("id"),
                "thread_id": detail.get("threadId"),
                "subject": headers.get("subject", "(No subject)"),
                "from": headers.get("from", "Unknown sender"),
                "date": headers.get("date", ""),
                "snippet": detail.get("snippet", "")
            })

        except HTTPException:
            logger.exception(
                "Could not retrieve inbox metadata for message %s",
                item.get("id")
            )
            continue

    return {
        "success": True,
        "email": email,
        "total": len(messages),
        "messages": messages
    }


@router.get("/message/{message_id}")
async def get_email_details(message_id: str, email: str):
    """Retrieve the full content of one Gmail message."""

    detail = await gmail_request(
        email=email,
        endpoint=f"messages/{message_id}",
        params={"format": "full"}
    )

    payload = detail.get("payload", {})
    headers = get_headers(payload)

    body_text = extract_message_body(payload)

    return {
        "success": True,
        "email": email,
        "message": {
            "id": detail.get("id"),
            "thread_id": detail.get("threadId"),
            "subject": headers.get("subject", "(No subject)"),
            "from": headers.get("from", "Unknown sender"),
            "to": headers.get("to", ""),
            "cc": headers.get("cc", ""),
            "date": headers.get("date", ""),
            "snippet": detail.get("snippet", ""),
            "body_text": body_text,
            "labels": detail.get("labelIds", [])
        }
    }
