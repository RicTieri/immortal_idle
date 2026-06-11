from fastapi import APIRouter

from ai.provider_factory import create_provider
from ai.schemas import (
    CheckAnswerRequest,
    CheckAnswerResponse,
    GenerateLearningContentRequest,
    LearningContent,
)


router = APIRouter(prefix="/ai", tags=["ai"])


@router.post("/generate-learning-content", response_model=LearningContent)
async def generate_learning_content(
    request: GenerateLearningContentRequest,
) -> LearningContent:
    return await create_provider().generate_learning_content(request)


@router.post("/check-answer", response_model=CheckAnswerResponse)
async def check_answer(request: CheckAnswerRequest) -> CheckAnswerResponse:
    return await create_provider().check_answer(request)
