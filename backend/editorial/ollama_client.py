from __future__ import annotations

import json
import re
from typing import Any

import requests


OLLAMA_ENDPOINT = "http://localhost:11434/api/generate"
DEFAULT_MODEL = "qwen3:8b"
AVAILABLE_MODELS = ["qwen3:8b", "qwen3:14b", "llama3.1:8b"]


class OllamaError(RuntimeError):
    pass


def generate_json(
    prompt: str,
    model: str = DEFAULT_MODEL,
    endpoint: str = OLLAMA_ENDPOINT,
    timeout: int = 180,
) -> dict[str, Any]:
    payload = {
        "model": model,
        "prompt": prompt,
        "stream": False,
        "format": "json",
        "options": {
            "temperature": 0.35,
            "top_p": 0.9,
        },
    }
    try:
        response = requests.post(endpoint, json=payload, timeout=timeout)
        response.raise_for_status()
    except requests.RequestException as exc:
        raise OllamaError(f"Errore chiamando Ollama: {exc}") from exc

    try:
        raw = response.json()["response"]
    except (ValueError, KeyError) as exc:
        raise OllamaError("Risposta Ollama non valida: campo response assente.") from exc

    try:
        return json.loads(raw)
    except json.JSONDecodeError as exc:
        match = re.search(r"\{.*\}", raw, flags=re.DOTALL)
        if match is None:
            raise OllamaError(f"Ollama non ha restituito JSON valido: {exc}") from exc
        try:
            return json.loads(match.group(0))
        except json.JSONDecodeError as extracted_exc:
            raise OllamaError(
                f"Ollama non ha restituito JSON valido: {extracted_exc}"
            ) from extracted_exc
