
from typing import Optional, Literal
from pydantic import BaseModel, Field


class AssistantRequest(BaseModel):
    message: str = Field(
        ...,
        min_length=1,
        max_length=4000
    )

    conversation_id: Optional[str] = None

    user_id: Optional[str] = None


class AssistantAction(BaseModel):
    type: Literal[
        "list_emails",
        "search_emails",
        "summarize_emails",
        "list_tasks",
        "list_calendar_events",
        "draft_reply",
        "check_availability",
        "suggest_meeting_slots",
        "none"
    ] = "none"

    parameters: dict = Field(default_factory=dict)



class AssistantResponse(BaseModel):
    response: str

    intent: Literal[
        "general",
        "email_query",
        "task_query",
        "calendar_query",
        "email_action",
        "unknown"
    ]

    requires_data: bool = False

    action: AssistantAction = Field(
        default_factory=AssistantAction
    )

    action_result: Optional[dict] = None

    conversation_id: Optional[str] = None
