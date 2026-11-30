
import asyncio

from app.services.gmail_api_service import fetch_gmail_messages
from app.services.gmail_batch_service import process_gmail_batch


async def main():

    email = input("Enter connected Gmail address: ").strip()

    print("\n1. Fetching Gmail messages...")

    messages = await fetch_gmail_messages(
        email=email,
        max_results=3
    )

    print(f"Fetched {len(messages)} messages.")

    if not messages:
        print("No messages found.")
        return

    # Retry only the previously failed email
    failed_email_id = "1a22b1a64fb64bc3"

    messages = [
        message
        for message in messages
        if message.get("id") == failed_email_id
    ]

    print(
        f"Messages selected for analysis: {len(messages)}"
    )

    if not messages:
        print("Previously failed email was not found.")
        return

    print("\n2. Sending selected email to MailMind AI...")

    batch_result = await process_gmail_batch(
        messages,
        max_concurrent=1
    )

    print("\n3. AI processing results")
    print("-" * 40)

    print("Total:", batch_result["total"])
    print("Successful:", batch_result["successful"])
    print("Failed:", batch_result["failed"])

    for index, item in enumerate(batch_result["results"], 1):

        print(f"\nEmail {index}")
        print("Email ID:", item["email_id"])
        print("Success:", item["success"])

        if item["success"]:

            analysis = item["analysis"]

            print("Priority:", analysis["priority"])
            print("Needs reply:", analysis["needs_reply"])
            print(
                "Security concern:",
                analysis["security_concern"]
            )
            print(
                "Tasks extracted:",
                len(analysis["tasks"])
            )
            print(
                "Meeting request:",
                analysis["meeting"]["is_meeting_request"]
            )

        else:
            print("Error:", item["error"])

    print("\nPipeline test completed.")


if __name__ == "__main__":
    asyncio.run(main())
