from __future__ import annotations

import json
import re
from typing import Any

from editorial.ollama_client import DEFAULT_MODEL, OllamaError, generate_json
from models import CheckAnswerRequest, CheckAnswerResponse


PASSING_SCORE = 0.7


def check_answer_with_llama(
    request: CheckAnswerRequest,
    model: str = DEFAULT_MODEL,
) -> CheckAnswerResponse:
    payload = generate_json(_build_prompt(request), model=model)
    parsed = _response_from_payload(payload)
    return parsed


def _build_prompt(request: CheckAnswerRequest) -> str:
    key_concepts = ", ".join(request.key_concepts) or "nessun concetto esplicito"
    return f"""
Sei un tutor didattico per un'app di self-learning.

Valuta la risposta dell'utente.

Criteri:
- valuta comprensione del concetto, non memoria letterale
- accetta spiegazioni personali se coerenti
- non essere troppo severo sulla forma
- segnala concetti mancanti
- segnala eventuali idee sbagliate
- assegna score da 0.0 a 1.0
- passed è true solo se score >= {PASSING_SCORE}

Contesto:
Titolo lezione: {request.lesson_title}
Obiettivo didattico: {request.learning_objective}
Sintesi lezione: {request.lesson_summary}
Concetti chiave: {key_concepts}
Domanda: {request.reflection_question}

Risposta utente:
{request.user_answer}

Restituisci SOLO JSON valido:
{{
  "passed": true,
  "score": 0.0,
  "feedback": "",
  "missing_concepts": [],
  "misconceptions": [],
  "suggested_revision": ""
}}
""".strip()


def _response_from_payload(payload: dict[str, Any]) -> CheckAnswerResponse:
    try:
        score = float(payload.get("score", 0))
    except (TypeError, ValueError):
        score = 0
    score = max(0.0, min(1.0, score))
    normalized = {
        "passed": score >= PASSING_SCORE,
        "score": score,
        "feedback": str(payload.get("feedback") or ""),
        "missing_concepts": _string_list(payload.get("missing_concepts")),
        "misconceptions": _string_list(payload.get("misconceptions")),
        "suggested_revision": str(payload.get("suggested_revision") or ""),
    }
    if not normalized["feedback"]:
        normalized["feedback"] = "Valutazione completata."
    if not normalized["suggested_revision"] and not normalized["passed"]:
        normalized["suggested_revision"] = (
            "Rileggi la lezione e prova a collegare meglio i concetti chiave."
        )
    return CheckAnswerResponse.model_validate(normalized)


def _string_list(value: object) -> list[str]:
    if not isinstance(value, list):
        return []
    return [str(item) for item in value if str(item).strip()]


def extract_json_object(raw: str) -> dict[str, Any]:
    try:
        return json.loads(raw)
    except json.JSONDecodeError:
        pass
    match = re.search(r"\{.*\}", raw, flags=re.DOTALL)
    if match is None:
        raise OllamaError("Ollama non ha restituito un oggetto JSON.")
    try:
        return json.loads(match.group(0))
    except json.JSONDecodeError as exc:
        raise OllamaError(f"JSON estratto non valido: {exc}") from exc
