
from typing import Optional, Literal
from pydantic import BaseModel, Field


class EmailTask(BaseModel):
    title: str
    description: Optional[str] = None
    deadline: Optional[str] = None
    priority: Literal[
        "critical",
        "high",
        "medium",
        "low"
    ] = "medium"


class EmailMeeting(BaseModel):
    is_meeting_request: bool = False
    proposed_date: Optional[str] = None
    proposed_time: Optional[str] = None
    purpose: Optional[str] = None


class EmailIntelligenceRequest(BaseModel):
    email_id: Optional[str] = None
    thread_id: Optional[str] = None
    sender: str
    subject: str
    body: str
    received_at: Optional[str] = None


class EmailIntelligenceResponse(BaseModel):
    email_id: Optional[str] = None
    thread_id: Optional[str] = None

    summary: str

    priority: Literal[
        "critical",
        "high",
        "medium",
        "low"
    ]

    priority_reason: str
    security_concern: bool = False

    security_reason: Optional[str] = None

    needs_reply: bool
    reply_reason: Optional[str] = None

    tasks: list[EmailTask] = Field(
        default_factory=list
    )

    meeting: EmailMeeting = Field(
        default_factory=EmailMeeting
    )

    suggested_reply: Optional[str] = None
