
async def get_assistant_data(user_id: str) -> dict:
    """
    Temporary data provider.

    Replace this implementation when Gmail,
    Calendar and Firestore integrations are ready.
    """

    return {
        "connected": False,
        "emails": [],
        "calendar_events": [],
    }
