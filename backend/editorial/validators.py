from __future__ import annotations

from typing import Any

from pydantic import ValidationError

from editorial.models import LearningNode, Lesson, LessonBatch, NodeBatch


def validate_node_payload(payload: dict[str, Any]) -> tuple[list[LearningNode], list[str]]:
    batch = NodeBatch.model_validate(payload)
    warnings = validate_duplicate_node_ids(batch.nodes)
    warnings.extend(validate_missing_prerequisites(batch.nodes))
    return batch.nodes, warnings


def validate_lesson_payload(payload: dict[str, Any]) -> list[Lesson]:
    return LessonBatch.model_validate(payload).lessons


def validate_duplicate_node_ids(nodes: list[LearningNode]) -> list[str]:
    seen: set[str] = set()
    duplicates: set[str] = set()
    for node in nodes:
        if node.id in seen:
            duplicates.add(node.id)
        seen.add(node.id)
    return [f"ID duplicato nel batch: {node_id}" for node_id in sorted(duplicates)]


def validate_missing_prerequisites(
    nodes: list[LearningNode],
    existing_node_ids: set[str] | None = None,
) -> list[str]:
    available = set(existing_node_ids or set()) | {node.id for node in nodes}
    warnings: list[str] = []
    for node in nodes:
        missing = [item for item in node.prerequisites if item not in available]
        if missing:
            warnings.append(
                f"Prerequisiti mancanti per {node.id}: {', '.join(missing)}"
            )
    return warnings


def validate_lessons_reference_nodes(
    lessons: list[Lesson],
    existing_node_ids: set[str],
) -> list[str]:
    warnings: list[str] = []
    for lesson in lessons:
        if lesson.node_id not in existing_node_ids:
            warnings.append(f"Lezione senza nodo esistente: {lesson.node_id}")
    return warnings


def validation_error_to_text(error: ValidationError) -> str:
    parts = []
    for item in error.errors():
        location = ".".join(str(part) for part in item["loc"])
        parts.append(f"{location}: {item['msg']}")
    return "\n".join(parts)
