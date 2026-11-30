
from typing import Optional, Literal
from pydantic import BaseModel, Field


class CalendarEvent(BaseModel):
    event_id: Optional[str] = None
    title: str
    description: Optional[str] = None

    start_time: str
    end_time: str

    timezone: str = "Asia/Kolkata"

    location: Optional[str] = None

    source: Literal[
        "gmail",
        "user",
        "assistant"
    ] = "assistant"


class MeetingRequest(BaseModel):
    title: str
    purpose: Optional[str] = None

    proposed_date: str
    proposed_time: str

    duration_minutes: int = Field(
        default=60,
        ge=15,
        le=480
    )

    timezone: str = "Asia/Kolkata"


class AvailabilityRequest(BaseModel):
    start_time: str
    end_time: str
    timezone: str = "Asia/Kolkata"


class TimeSlot(BaseModel):
    start_time: str
    end_time: str


class AvailabilityResponse(BaseModel):
    available: bool
    conflicts: list[CalendarEvent] = Field(default_factory=list)
    suggested_slots: list[TimeSlot] = Field(default_factory=list)
    