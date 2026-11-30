
from fastapi import APIRouter, HTTPException
import traceback

from app.schemas.assistant import (
    AssistantRequest,
    AssistantResponse,
)

from app.services.assistant_service import (
    process_assistant_message,
)


router = APIRouter(
    prefix="/api/assistant",
    tags=["Assistant"]
)


@router.post("/chat", response_model=AssistantResponse)
async def assistant_chat(request: AssistantRequest):

    try:
        result = await process_assistant_message(request)
        return result

    except RuntimeError as error:
        print(f"Assistant error: {error}")

        raise HTTPException(
            status_code=500,
            detail="MailMind could not process your request."
        )

    except Exception as error:
    

        print("UNEXPECTED ASSISTANT ERROR:")
        traceback.print_exc()

        raise HTTPException(
        status_code=500,
        detail="An unexpected error occurred."
        )
