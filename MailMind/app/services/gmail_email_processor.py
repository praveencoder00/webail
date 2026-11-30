
import base64
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from html.parser import HTMLParser

from app.schemas.email_intelligence import (
    EmailIntelligenceRequest,
)


class HTMLTextExtractor(HTMLParser):

    def __init__(self):
        super().__init__()
        self.text_parts = []

    def handle_data(self, data):
        text = data.strip()

        if text:
            self.text_parts.append(text)

    def get_text(self):
        return "\n".join(self.text_parts)


def decode_gmail_body(encoded_data: str) -> str:
    """Decode Gmail's URL-safe Base64 message body."""

    try:
        missing_padding = len(encoded_data) % 4

        if missing_padding:
            encoded_data += "=" * (4 - missing_padding)

        decoded = base64.urlsafe_b64decode(
            encoded_data
        )

        return decoded.decode(
            "utf-8",
            errors="replace"
        )

    except Exception as error:
        print(f"Email body decoding error: {error}")
        return ""


def extract_headers(payload: dict) -> dict:
    """Convert Gmail headers into a dictionary."""

    headers = {}

    for header in payload.get("headers", []):
        name = header.get("name", "").lower()
        value = header.get("value", "")

        if name:
            headers[name] = value

    return headers


def extract_email_body(payload: dict) -> str:
    """
    Recursively extract email content.

    Prefer text/plain over text/html.
    """

    plain_parts = []
    html_parts = []

    def walk(part):

        mime_type = part.get("mimeType", "")

        body = part.get("body", {})
        data = body.get("data")

        if data and mime_type == "text/plain":
            plain_parts.append(
                decode_gmail_body(data)
            )

        elif data and mime_type == "text/html":
            html_parts.append(
                decode_gmail_body(data)
            )

        for child in part.get("parts", []):
            walk(child)

    walk(payload)

    if plain_parts:
        return "\n".join(plain_parts).strip()

    if html_parts:
        extractor = HTMLTextExtractor()
        extractor.feed("\n".join(html_parts))

        return extractor.get_text().strip()

    return ""


def get_received_at(
    message: dict,
    headers: dict
) -> str | None:

    internal_date = message.get("internalDate")

    if internal_date:
        try:
            timestamp = int(internal_date) / 1000

            return datetime.fromtimestamp(
                timestamp,
                tz=timezone.utc
            ).isoformat()

        except (ValueError, TypeError, OSError):
            pass

    date_header = headers.get("date")

    if date_header:
        try:
            parsed_date = parsedate_to_datetime(
                date_header
            )

            return parsed_date.isoformat()

        except (ValueError, TypeError, OverflowError):
            pass

    return None


def gmail_message_to_request(
    message: dict
) -> EmailIntelligenceRequest:
    """
    Convert a Gmail API message into the
    Email Intelligence Engine request format.
    """

    payload = message.get("payload", {})

    headers = extract_headers(payload)

    sender = headers.get("from", "Unknown sender")
    subject = headers.get("subject", "(No subject)")

    body = extract_email_body(payload)

    if not body:
        body = message.get("snippet", "")

    return EmailIntelligenceRequest(
        email_id=message.get("id"),
        thread_id=message.get("threadId"),
        sender=sender,
        subject=subject,
        body=body,
        received_at=get_received_at(
            message,
            headers
        )
    )
