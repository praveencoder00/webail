
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

from app.schemas.assistant import AssistantAction
from app.schemas.calendar import (
    CalendarEvent,
    AvailabilityRequest,
)
from app.services.gmail_query_service import (
    filter_emails,
    get_priority_emails,
    get_emails_needing_reply,
    get_email_tasks,
)
from app.services.calendar_service import (
    check_availability,
    suggest_available_slots,
)


TIMEZONE = "Asia/Kolkata"


def normalize_calendar_events(calendar_events):
    """Convert calendar event dictionaries into CalendarEvent objects."""
    return [
        CalendarEvent.model_validate(event)
        if isinstance(event, dict)
        else event
        for event in calendar_events
    ]


def resolve_date(date_value):
    """Resolve today/tomorrow or return an ISO date."""
    today = datetime.now(ZoneInfo(TIMEZONE)).date()

    if date_value == "today":
        return today.isoformat()

    if date_value == "tomorrow":
        return (today + timedelta(days=1)).isoformat()

    return date_value


def combine_date_and_time(date_value, time_value):
    """Combine an ISO date and clock time into an ISO datetime."""
    if not time_value:
        raise ValueError("A start time and end time are required.")

    if "T" in time_value:
        return datetime.fromisoformat(time_value).isoformat()

    if not date_value:
        raise ValueError(
            "A date is required when providing only a clock time."
        )

    date_value = resolve_date(date_value)
    combined = f"{date_value}T{time_value}"

    return datetime.fromisoformat(combined).isoformat()


def execute_assistant_action(
    action: AssistantAction,
    emails: list[dict] | None = None,
    calendar_events: list[CalendarEvent | dict] | None = None,
) -> dict:

    emails = emails or []
    calendar_events = calendar_events or []

    action_type = action.type
    params = action.parameters

    # 1. List all emails
    if action_type == "list_emails":
        return {
            "success": True,
            "action": action_type,
            "data": emails,
            "count": len(emails),
        }

    # 2. Search emails
    if action_type == "search_emails":
        if params.get("filter") == "priority":
            results = get_priority_emails(emails)

        elif params.get("filter") == "needs_reply":
            results = get_emails_needing_reply(emails)

        else:
            results = filter_emails(
                emails,
                priority=params.get("priority"),
                needs_reply=params.get("needs_reply"),
                sender=params.get("sender"),
                security_concern=params.get("security_concern"),
            )

        return {
            "success": True,
            "action": action_type,
            "data": results,
            "count": len(results),
        }

    # 3. Summarize emails
    if action_type == "summarize_emails":
        results = [
            {
                "email_id": email.get("email_id"),
                "subject": email.get("subject"),
                "summary": email.get("analysis", {}).get("summary"),
                "priority": email.get("analysis", {}).get("priority"),
            }
            for email in emails
        ]

        return {
            "success": True,
            "action": action_type,
            "data": results,
            "count": len(results),
        }

    # 4. List extracted tasks
    if action_type == "list_tasks":
        tasks = get_email_tasks(emails)

        date_filter = params.get("date")

        if date_filter:
            target_date = resolve_date(date_filter)

            tasks = [
                task for task in tasks
                if task.get("deadline") == target_date
            ]

        return {
            "success": True,
            "action": action_type,
            "data": tasks,
            "count": len(tasks),
        }

    # 5. List calendar events
    if action_type == "list_calendar_events":
        normalized_events = normalize_calendar_events(
            calendar_events
        )

        date_filter = params.get("date")
        results = normalized_events

        if date_filter:
            target_date = resolve_date(date_filter)

            results = [
                event for event in normalized_events
                if datetime.fromisoformat(
                    event.start_time
                ).date().isoformat() == target_date
            ]

        return {
            "success": True,
            "action": action_type,
            "data": [
                event.model_dump()
                for event in results
            ],
            "count": len(results),
        }

    # 6. Check calendar availability
    if action_type == "check_availability":
        date_value = params.get("date")
        start_value = params.get("start_time")
        end_value = params.get("end_time")

        if not start_value or not end_value:
            return {
                "success": False,
                "action": action_type,
                "message": "Start time and end time are required.",
            }

        start_datetime = combine_date_and_time(
            date_value,
            start_value,
        )

        end_datetime = combine_date_and_time(
            date_value,
            end_value,
        )

        availability_request = AvailabilityRequest(
            start_time=start_datetime,
            end_time=end_datetime,
            timezone=params.get("timezone", TIMEZONE),
        )

        normalized_events = normalize_calendar_events(
            calendar_events
        )

        result = check_availability(
            availability_request,
            normalized_events,
        )

        return {
            "success": True,
            "action": action_type,
            "data": result.model_dump(),
        }

    # 7. Suggest available meeting slots
    if action_type == "suggest_meeting_slots":
        date_value = params.get("date")

        if not date_value:
            return {
                "success": False,
                "action": action_type,
                "message": "Please specify the date for the meeting.",
            }

        target_date = resolve_date(date_value)

        # Validate the date.
        datetime.strptime(target_date, "%Y-%m-%d")

        duration_minutes = int(
            params.get("duration_minutes", 60)
        )

        max_suggestions = int(
            params.get("max_suggestions", 3)
        )

        timezone = params.get("timezone", TIMEZONE)

        if not 15 <= duration_minutes <= 480:
            raise ValueError(
                "Meeting duration must be between 15 and 480 minutes."
            )

        if not 1 <= max_suggestions <= 10:
            raise ValueError(
                "Maximum suggestions must be between 1 and 10."
            )

        normalized_events = normalize_calendar_events(
            calendar_events
        )

        slots = suggest_available_slots(
            date=target_date,
            events=normalized_events,
            duration_minutes=duration_minutes,
            timezone=timezone,
            max_suggestions=max_suggestions,
        )

        return {
            "success": True,
            "action": action_type,
            "data": {
                "date": target_date,
                "duration_minutes": duration_minutes,
                "timezone": timezone,
                "suggested_slots": [
                    slot.model_dump()
                    for slot in slots
                ],
                "count": len(slots),
            },
        }

    # 8. Draft reply — no sending
    if action_type == "draft_reply":
        return {
            "success": False,
            "action": action_type,
            "message": (
                "Reply drafting is not connected yet. "
                "No email was sent."
            ),
        }

    # 9. No action
    return {
        "success": True,
        "action": "none",
        "data": None,
    }
