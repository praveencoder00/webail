
from datetime import datetime, timezone, time
from zoneinfo import ZoneInfo

from google.oauth2.credentials import Credentials
from googleapiclient.discovery import build

from app.schemas.calendar import CalendarEvent
from app.services.gmail_api_service import (
    get_valid_gmail_access_token,
    load_token_data,
)


CALENDAR_SCOPE = "https://www.googleapis.com/auth/calendar.events"
DEFAULT_TIMEZONE = "Asia/Kolkata"


async def fetch_calendar_events(
    email: str,
    max_results: int = 50,
) -> list[CalendarEvent]:
    """
    Fetch upcoming Google Calendar events using the
    existing Gmail OAuth token and refresh mechanism.
    """

    token_data = load_token_data(email)

    scopes = token_data.get("scope", "").split()

    if CALENDAR_SCOPE not in scopes:
        raise PermissionError(
            "Google Calendar permission is missing. Reconnect Google."
        )

    access_token = await get_valid_gmail_access_token(email)

    credentials = Credentials(
        token=access_token,
        scopes=scopes,
    )

    service = build(
        "calendar",
        "v3",
        credentials=credentials,
        cache_discovery=False,
    )

    now = datetime.now(timezone.utc).isoformat()

    result_events = []
    page_token = None

    while len(result_events) < max_results:
        response = service.events().list(
            calendarId="primary",
            timeMin=now,
            maxResults=min(max_results - len(result_events), 250),
            singleEvents=True,
            orderBy="startTime",
            pageToken=page_token,
        ).execute()

        for event in response.get("items", []):
            if event.get("status") == "cancelled":
                continue

            start = event.get("start", {})
            end = event.get("end", {})

            event_timezone = (
                start.get("timeZone")
                or end.get("timeZone")
                or DEFAULT_TIMEZONE
            )

            # Google all-day events use date-only values.
            if "date" in start and "date" in end:
                tz = ZoneInfo(event_timezone)

                start_date = datetime.strptime(
                    start["date"], "%Y-%m-%d"
                ).date()

                end_date = datetime.strptime(
                    end["date"], "%Y-%m-%d"
                ).date()

                start_time = datetime.combine(
                    start_date, time.min, tzinfo=tz
                ).isoformat()

                end_time = datetime.combine(
                    end_date, time.min, tzinfo=tz
                ).isoformat()

            else:
                start_time = start.get("dateTime")
                end_time = end.get("dateTime")

                if not start_time or not end_time:
                    continue

            result_events.append(
                CalendarEvent(
                    event_id=event.get("id"),
                    title=event.get("summary", "(No title)"),
                    description=event.get("description"),
                    start_time=start_time,
                    end_time=end_time,
                    timezone=event_timezone,
                    location=event.get("location"),
                    source="assistant",
                )
            )

        page_token = response.get("nextPageToken")

        if not page_token:
            break

    return result_events
