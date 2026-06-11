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


class OpenAiProvider(AiProvider):
    def __init__(self) -> None:
        self.api_key = os.getenv("OPENAI_API_KEY", "")
        self.model = os.getenv("OPENAI_MODEL", "gpt-4.1-mini")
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
        if not self.api_key:
            return await fallback
        try:
            async with httpx.AsyncClient(timeout=25) as client:
                response = await client.post(
                    "https://api.openai.com/v1/responses",
                    headers={
                        "Authorization": f"Bearer {self.api_key}",
                        "Content-Type": "application/json",
                    },
                    json={
                        "model": self.model,
                        "input": prompt,
                        "text": {"format": {"type": "json_object"}},
                    },
                )
                response.raise_for_status()
                payload = response.json()
                text = payload["output"][0]["content"][0]["text"]
                return schema.model_validate(json.loads(text))
        except (httpx.HTTPError, ValueError, ValidationError, KeyError, IndexError):
            return await fallback
