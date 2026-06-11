import os

from ai.base_provider import AiProvider
from ai.llama_provider import LlamaProvider
from ai.mock_provider import MockProvider
from ai.openai_provider import OpenAiProvider


def create_provider() -> AiProvider:
    provider = os.getenv("AI_PROVIDER", "mock").strip().lower()
    if provider == "llama":
        return LlamaProvider()
    if provider == "openai":
        return OpenAiProvider()
    return MockProvider()
