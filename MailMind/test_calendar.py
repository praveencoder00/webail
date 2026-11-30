
from app.schemas.calendar import (
    CalendarEvent,
    AvailabilityRequest,
)

from app.services.calendar_service import (
    check_availability,
    suggest_available_slots,
)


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


# Test 1: Conflicting meeting
conflict_request = AvailabilityRequest(
    start_time="2026-12-03T10:30:00+05:30",
    end_time="2026-12-03T11:30:00+05:30",
)

result = check_availability(
    conflict_request,
    events
)

print("\nTEST 1: Conflict detection")
print(result.model_dump_json(indent=2))


# Test 2: Available meeting
available_request = AvailabilityRequest(
    start_time="2026-12-03T11:00:00+05:30",
    end_time="2026-12-03T12:00:00+05:30",
)

result = check_availability(
    available_request,
    events
)

print("\nTEST 2: Available time")
print(result.model_dump_json(indent=2))


# Test 3: Suggested slots
slots = suggest_available_slots(
    date="2026-12-03",
    events=events,
    duration_minutes=60,
    max_suggestions=5,
)

print("\nTEST 3: Suggested slots")

for slot in slots:
    print(
        slot.start_time,
        "->",
        slot.end_time
    )
