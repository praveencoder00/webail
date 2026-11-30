
from app.schemas.calendar import CalendarEvent
from app.schemas.email_intelligence import EmailIntelligenceResponse

from app.services.calendar_service import (
    check_email_meeting_request,
)


# Simulated meeting email analysis
email = EmailIntelligenceResponse(
    email_id="email_002",
    thread_id="thread_email_002",
    summary="Manager requests a project discussion meeting.",
    priority="high",
    priority_reason="Meeting invitation",
    needs_reply=True,
    meeting={
        "is_meeting_request": True,
        "proposed_date": "2026-12-03",
        "proposed_time": "10:30 AM",
        "purpose": "project discussion"
    }
)


# Simulated existing calendar events
events = [
    CalendarEvent(
        event_id="event_001",
        title="Project meeting",
        start_time="2026-12-03T10:00:00+05:30",
        end_time="2026-12-03T11:00:00+05:30",
    ),
    CalendarEvent(
        event_id="event_002",
        title="Lab session",
        start_time="2026-12-03T13:00:00+05:30",
        end_time="2026-12-03T14:00:00+05:30",
    ),
]


result = check_email_meeting_request(
    email_analysis=email,
    events=events,
    duration_minutes=60
)

print("\nGMAIL → CALENDAR INTEGRATION")
print(result.model_dump_json(indent=2))
