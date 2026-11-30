
from datetime import datetime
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
from app.services.calendar_service import check_availability


TIMEZONE = "Asia/Kolkata"


def execute_assistant_action(
    action: AssistantAction,
    emails: list[dict] | None = None,
    calendar_events: list[CalendarEvent] | None = None,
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
            today = datetime.now(
                ZoneInfo(TIMEZONE)
            ).date()

            if date_filter == "today":
                target_date = today.isoformat()

            elif date_filter == "tomorrow":
                from datetime import timedelta
                target_date = (
                    today + timedelta(days=1)
                ).isoformat()

            else:
                target_date = date_filter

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
        date_filter = params.get("date")

        results = calendar_events

        if date_filter:
            today = datetime.now(
                ZoneInfo(TIMEZONE)
            ).date()

            if date_filter == "today":
                target_date = today.isoformat()

            elif date_filter == "tomorrow":
                from datetime import timedelta
                target_date = (
                    today + timedelta(days=1)
                ).isoformat()

            else:
                target_date = date_filter

            results = [
                event for event in calendar_events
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
        availability_request = AvailabilityRequest(
            start_time=params["start_time"],
            end_time=params["end_time"],
            timezone=params.get("timezone", TIMEZONE),
        )

        result = check_availability(
            availability_request,
            calendar_events,
        )

        return {
            "success": True,
            "action": action_type,
            "data": result.model_dump(),
        }

    # 7. Draft reply — no sending
    if action_type == "draft_reply":
        return {
            "success": False,
            "action": action_type,
            "message": (
                "Reply drafting is not connected yet. "
                "No email was sent."
            ),
        }

    # 8. No action
    return {
        "success": True,
        "action": "none",
        "data": None,
    }
