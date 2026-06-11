from abc import ABC, abstractmethod

from ai.schemas import (
    CheckAnswerRequest,
    CheckAnswerResponse,
    GenerateLearningContentRequest,
    LearningContent,
)


class AiProvider(ABC):
    @abstractmethod
    async def generate_learning_content(
        self, request: GenerateLearningContentRequest
    ) -> LearningContent:
        raise NotImplementedError

    @abstractmethod
    async def check_answer(self, request: CheckAnswerRequest) -> CheckAnswerResponse:
        raise NotImplementedError
