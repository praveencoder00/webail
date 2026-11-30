
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

from app.schemas.calendar import (
    CalendarEvent,
    AvailabilityRequest,
    AvailabilityResponse,
    TimeSlot,
)


def parse_datetime(value: str, timezone: str) -> datetime:
    """
    Parse an ISO datetime and ensure it is timezone-aware.
    """
    parsed = datetime.fromisoformat(value)

    if parsed.tzinfo is None:
        parsed = parsed.replace(
            tzinfo=ZoneInfo(timezone)
        )

    return parsed


def find_conflicts(
    requested_start: datetime,
    requested_end: datetime,
    events: list[CalendarEvent],
) -> list[CalendarEvent]:
    """
    Find events that overlap with the requested time.
    """
    conflicts = []

    for event in events:
        event_start = parse_datetime(
            event.start_time,
            event.timezone
        )

        event_end = parse_datetime(
            event.end_time,
            event.timezone
        )

        # Two intervals overlap when:
        # requested_start < event_end AND
        # requested_end > event_start
        if (
            requested_start < event_end
            and requested_end > event_start
        ):
            conflicts.append(event)

    return conflicts


def check_availability(
    request: AvailabilityRequest,
    events: list[CalendarEvent],
) -> AvailabilityResponse:

    requested_start = parse_datetime(
        request.start_time,
        request.timezone
    )

    requested_end = parse_datetime(
        request.end_time,
        request.timezone
    )

    if requested_end <= requested_start:
        raise ValueError(
            "End time must be after start time."
        )

    conflicts = find_conflicts(
        requested_start,
        requested_end,
        events
    )

    return AvailabilityResponse(
        available=len(conflicts) == 0,
        conflicts=conflicts
    )


def suggest_available_slots(
    date: str,
    events: list[CalendarEvent],
    duration_minutes: int = 60,
    timezone: str = "Asia/Kolkata",
    work_start_hour: int = 9,
    work_end_hour: int = 18,
    interval_minutes: int = 30,
    max_suggestions: int = 5,
) -> list[TimeSlot]:

    tz = ZoneInfo(timezone)

    day = datetime.strptime(
        date,
        "%Y-%m-%d"
    ).date()

    day_start = datetime(
        day.year,
        day.month,
        day.day,
        work_start_hour,
        0,
        tzinfo=tz
    )

    day_end = datetime(
        day.year,
        day.month,
        day.day,
        work_end_hour,
        0,
        tzinfo=tz
    )

    suggestions = []
    current = day_start

    while current + timedelta(
        minutes=duration_minutes
    ) <= day_end:

        proposed_end = current + timedelta(
            minutes=duration_minutes
        )

        conflicts = find_conflicts(
            current,
            proposed_end,
            events
        )

        if not conflicts:
            suggestions.append(
                TimeSlot(
                    start_time=current.isoformat(),
                    end_time=proposed_end.isoformat()
                )
            )

            if len(suggestions) >= max_suggestions:
                break

        current += timedelta(
            minutes=interval_minutes
        )

    return suggestions



from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

from app.schemas.email_intelligence import EmailIntelligenceResponse


def check_email_meeting_request(
    email_analysis: EmailIntelligenceResponse,
    events: list[CalendarEvent],
    duration_minutes: int = 60,
) -> AvailabilityResponse:
    """
    Check an email meeting request against existing calendar events.

    If the proposed time conflicts, suggest alternative slots
    on the same date.
    """

    meeting = email_analysis.meeting

    if not meeting.is_meeting_request:
        raise ValueError("This email does not contain a meeting request.")

    if not meeting.proposed_date or not meeting.proposed_time:
        raise ValueError(
            "Meeting date or time is missing from the email analysis."
        )

    timezone = "Asia/Kolkata"

    # Parse the proposed meeting time.
    parsed_time = None

    for time_format in ("%I:%M %p", "%H:%M"):
        try:
            parsed_time = datetime.strptime(
                meeting.proposed_time.strip(),
                time_format
            ).time()
            break
        except ValueError:
            continue

    if parsed_time is None:
        raise ValueError(
            f"Unsupported meeting time: {meeting.proposed_time}"
        )

    tz = ZoneInfo(timezone)

    meeting_date = datetime.strptime(
        meeting.proposed_date,
        "%Y-%m-%d"
    ).date()

    start = datetime.combine(
        meeting_date,
        parsed_time,
        tzinfo=tz
    )

    end = start + timedelta(minutes=duration_minutes)

    request = AvailabilityRequest(
        start_time=start.isoformat(),
        end_time=end.isoformat(),
        timezone=timezone
    )

    # Check the proposed time.
    result = check_availability(
        request,
        events
    )

    # If unavailable, find alternative slots.
    if not result.available:
        result.suggested_slots = suggest_available_slots(
            date=meeting.proposed_date,
            events=events,
            duration_minutes=duration_minutes,
            timezone=timezone,
            max_suggestions=5
        )

    return result
