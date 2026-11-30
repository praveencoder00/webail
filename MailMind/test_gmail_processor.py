
import asyncio
import base64

from app.services.gmail_batch_service import process_gmail_batch


def encode_body(text):
    return base64.urlsafe_b64encode(
        text.encode("utf-8")
    ).decode("utf-8").rstrip("=")


def create_message(email_id, sender, subject, body):
    return {
        "id": email_id,
        "threadId": f"thread_{email_id}",
        "internalDate": "1795946400000",
        "snippet": body[:100],
        "payload": {
            "mimeType": "text/plain",
            "headers": [
                {"name": "From", "value": sender},
                {"name": "Subject", "value": subject},
            ],
            "body": {
                "data": encode_body(body)
            }
        }
    }


messages = [
    create_message(
        "email_001",
        "professor@example.com",
        "Project submission",
        "Please submit your electronics project report by December 5, 2026."
    ),
    create_message(
        "email_002",
        "manager@example.com",
        "Meeting invitation",
        "Can we schedule a project discussion on December 3, 2026 at 10:30 AM?"
    ),
    create_message(
        "email_003",
        "offers@example.com",
        "Special discount",
        "Get 50 percent off on our latest products. Shop now!"
    )
]


async def main():
    result = await process_gmail_batch(messages)

    print(
        __import__("json").dumps(
            result,
            indent=2,
            default=str
        )
    )


if __name__ == "__main__":
    asyncio.run(main())
