
import asyncio
from app.services.gmail_email_processor import get_received_at, extract_headers
from app.services.email_pipeline_service import (
    process_gmail_message,
)


async def process_gmail_batch(
    messages: list[dict],
    max_concurrent: int = 3,
):
    semaphore = asyncio.Semaphore(max_concurrent)

    async def process_one(message):
        async with semaphore:
            try:
                result = await process_gmail_message(message)

                payload = message.get("payload", {})
                headers = extract_headers(payload)

                received_at = get_received_at(message, headers)

                return {
                    "success": True,
                    "email_id": message.get("id"),
                    "thread_id": message.get("threadId"),
                    "sender": headers.get("from", "Unknown sender"),
                    "subject": headers.get("subject", "(No subject)"),
                    "received_at": received_at,
                    "analysis": result.model_dump(),
                    "error": None,
                    }

            except Exception as error:
                return {
                    "success": False,
                    "email_id": message.get("id"),
                    "thread_id": message.get("threadId"),
                    "sender": None,
                    "subject": None,
                    "received_at": None,
                    "analysis": None,
                    "error": str(error),
                }

    results = await asyncio.gather(
        *(process_one(message) for message in messages)
    )

    return {
        "total": len(messages),
        "successful": sum(r["success"] for r in results),
        "failed": sum(not r["success"] for r in results),
        "results": results,
    }
