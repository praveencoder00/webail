import asyncio

from app.services.gmail_api_service import (
    fetch_gmail_messages
)


async def main():

    email = input("Enter connected Gmail address: ")

    messages = await fetch_gmail_messages(
        email=email,
        max_results=3
    )

    print("Messages fetched:", len(messages))

    for message in messages:
        print({
            "id": message.get("id"),
            "threadId": message.get("threadId"),
            "has_payload": bool(message.get("payload"))
        })


asyncio.run(main())