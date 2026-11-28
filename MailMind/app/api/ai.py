
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from app.services.groq_service import generate_response

router = APIRouter(prefix="/api/ai", tags=["AI"])


class AIRequest(BaseModel):
    prompt: str


class AIResponse(BaseModel):
    response: str


@router.post("/chat", response_model=AIResponse)
async def chat_with_ai(request: AIRequest):

    try:
        result = await generate_response(request.prompt)

        return AIResponse(response=result)

    except Exception:
        raise HTTPException(
            status_code=500,
            detail="AI request failed. Check backend logs."
        )
