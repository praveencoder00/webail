
from fastapi import APIRouter, HTTPException

from app.schemas.email_intelligence import (
    EmailIntelligenceRequest,
    EmailIntelligenceResponse,
)

from app.services.email_intelligence_service import analyze_email


router = APIRouter(
    prefix="/api/email-intelligence",
    tags=["Email Intelligence"]
)


@router.post(
    "/analyze",
    response_model=EmailIntelligenceResponse
)
async def analyze_email_endpoint(
    request: EmailIntelligenceRequest
):
    try:
        result = await analyze_email(request)
        return result

    except RuntimeError as error:
        print(f"Email Intelligence error: {error}")

        raise HTTPException(
            status_code=500,
            detail="Email analysis failed. Check backend logs."
        )

    except Exception as error:
        print(f"Unexpected email analysis error: {error}")

        raise HTTPException(
            status_code=500,
            detail="An unexpected error occurred."
        )
