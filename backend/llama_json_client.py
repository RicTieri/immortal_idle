from __future__ import annotations

import json
import re
from typing import Any, Callable

import requests


class LlamaJsonError(RuntimeError):
    pass


PostFunction = Callable[..., Any]


class LlamaJsonClient:
    def __init__(
        self,
        endpoint: str = "http://localhost:11434/api/generate",
        model: str = "qwen3:8b",
        timeout: int = 180,
        post_func: PostFunction | None = None,
    ) -> None:
        self.endpoint = endpoint
        self.model = model
        self.timeout = timeout
        self._post = post_func or requests.post

    def generate_json(
        self,
        prompt: str,
        temperature: float = 0.2,
        attempts: int = 3,
    ) -> dict[str, Any]:
        last_error: Exception | None = None
        current_prompt = prompt
        for attempt in range(1, attempts + 1):
            try:
                raw = self._request(current_prompt, temperature)
                return parse_json_payload(raw)
            except (requests.RequestException, KeyError, ValueError, TypeError) as exc:
                last_error = exc
                current_prompt = (
                    f"{prompt}\n\nIl tentativo precedente non ha restituito JSON "
                    "valido. Restituisci SOLO JSON valido, senza markdown e senza "
                    "testo extra."
                )
        raise LlamaJsonError(f"JSON Llama non valido dopo {attempts} tentativi: {last_error}")

    def _request(self, prompt: str, temperature: float) -> str:
        payload = {
            "model": self.model,
            "prompt": prompt,
            "stream": False,
            "format": "json",
            "options": {"temperature": temperature, "top_p": 0.9},
        }
        response = self._post(self.endpoint, json=payload, timeout=self.timeout)
        response.raise_for_status()
        body = response.json()
        raw = body["response"]
        if not isinstance(raw, str):
            raise ValueError("Campo response non testuale.")
        return raw


def parse_json_payload(raw: str) -> dict[str, Any]:
    try:
        decoded = json.loads(raw)
    except json.JSONDecodeError:
        match = re.search(r"\{.*\}", raw, flags=re.DOTALL)
        if match is None:
            raise ValueError("Nessun oggetto JSON trovato.")
        decoded = json.loads(match.group(0))
    if not isinstance(decoded, dict):
        raise ValueError("Il JSON root deve essere un oggetto.")
    return decoded
