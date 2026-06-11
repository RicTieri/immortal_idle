import json
import os
from typing import TypeVar

import httpx
from pydantic import BaseModel, ValidationError

from ai.base_provider import AiProvider
from ai.mock_provider import MockProvider
from ai.prompts import (
    check_answer_prompt,
    learning_content_prompt,
)
from ai.schemas import (
    CheckAnswerRequest,
    CheckAnswerResponse,
    GenerateLearningContentRequest,
    LearningContent,
)


T = TypeVar("T", bound=BaseModel)


class LlamaProvider(AiProvider):
    def __init__(self) -> None:
        self.base_url = os.getenv("OLLAMA_BASE_URL", "http://localhost:11434").rstrip("/")
        self.model = os.getenv("OLLAMA_MODEL", "llama3")
        self.fallback = MockProvider()

    async def generate_learning_content(
        self, request: GenerateLearningContentRequest
    ) -> LearningContent:
        return await self._generate_or_fallback(
            learning_content_prompt(request),
            LearningContent,
            self.fallback.generate_learning_content(request),
        )

    async def check_answer(self, request: CheckAnswerRequest) -> CheckAnswerResponse:
        return await self._generate_or_fallback(
            check_answer_prompt(request),
            CheckAnswerResponse,
            self.fallback.check_answer(request),
        )

    async def _generate_or_fallback(self, prompt: str, schema: type[T], fallback):
        try:
            async with httpx.AsyncClient(timeout=20) as client:
                response = await client.post(
                    f"{self.base_url}/api/generate",
                    json={
                        "model": self.model,
                        "prompt": prompt,
                        "stream": False,
                        "format": "json",
                    },
                )
                response.raise_for_status()
                raw = response.json().get("response", "{}")
                return schema.model_validate(json.loads(raw))
        except (httpx.HTTPError, ValueError, ValidationError, KeyError):
            return await fallback
