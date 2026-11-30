from app.services.gmail_email_processor import (
    gmail_message_to_request,
)

from app.services.email_intelligence_service import (
    analyze_email,
)


async def process_gmail_message(message: dict):
    """
    Process a Gmail API message through MailMind's
    email intelligence pipeline.
    """

    # Step 1: Convert Gmail response to our schema
    email_request = gmail_message_to_request(message)

    # Step 2: Analyze using Groq AI
    analysis = await analyze_email(email_request)

    return analysis