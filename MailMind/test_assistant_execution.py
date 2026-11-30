
from app.schemas.assistant import AssistantAction
from app.schemas.calendar import CalendarEvent

from app.services.assistant_execution_service import (
    execute_assistant_action,
)


# Sample processed Gmail data
emails = [
    {
        "email_id": "email_001",
        "thread_id": "thread_001",
        "sender": "professor@example.com",
        "subject": "Project submission",
        "analysis": {
            "summary": "Submit the electronics report by December 5.",
            "priority": "high",
            "needs_reply": False,
            "security_concern": False,
            "tasks": [
                {
                    "title": "Submit electronics project report",
                    "description": "Submit the project report",
                    "deadline": "2026-12-05",
                    "priority": "high",
                }
            ],
        },
    },
    {
        "email_id": "email_002",
        "thread_id": "thread_002",
        "sender": "manager@example.com",
        "subject": "Meeting invitation",
        "analysis": {
            "summary": "Project discussion meeting on December 3.",
            "priority": "high",
            "needs_reply": True,
            "security_concern": False,
            "tasks": [],
        },
    },
    {
        "email_id": "email_003",
        "thread_id": "thread_003",
        "sender": "offers@example.com",
        "subject": "Special discount",
        "analysis": {
            "summary": "Promotional email.",
            "priority": "low",
            "needs_reply": False,
            "security_concern": False,
            "tasks": [],
        },
    },
]


# Sample calendar data
calendar_events = [
    CalendarEvent(
        event_id="event_001",
        title="Project meeting",
        start_time="2026-12-03T10:00:00+05:30",
        end_time="2026-12-03T11:00:00+05:30",
    ),
]


def run_test(name, action):
    print(f"\n{'=' * 50}")
    print(name)
    print("=" * 50)

    result = execute_assistant_action(
        action=action,
        emails=emails,
        calendar_events=calendar_events,
    )

    print(result)


# TEST 1: Priority emails
run_test(
    "TEST 1: Priority emails",
    AssistantAction(
        type="search_emails",
        parameters={"filter": "priority"},
    ),
)


# TEST 2: Emails needing replies
run_test(
    "TEST 2: Emails needing replies",
    AssistantAction(
        type="search_emails",
        parameters={"filter": "needs_reply"},
    ),
)


# TEST 3: Tasks with a specific deadline
run_test(
    "TEST 3: Tasks by deadline",
    AssistantAction(
        type="list_tasks",
        parameters={"date": "2026-12-05"},
    ),
)


# TEST 4: List calendar events
run_test(
    "TEST 4: Calendar events",
    AssistantAction(
        type="list_calendar_events",
        parameters={"date": "2026-12-03"},
    ),
)


# TEST 5: Calendar availability
run_test(
    "TEST 5: Calendar availability",
    AssistantAction(
        type="check_availability",
        parameters={
            "start_time": "2026-12-03T10:30:00+05:30",
            "end_time": "2026-12-03T11:30:00+05:30",
        },
    ),
)
