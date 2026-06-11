from __future__ import annotations

from typing import Any

from pydantic import BaseModel, ConfigDict, Field, field_validator


class LearningNode(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: str = Field(min_length=3)
    path_id: str = Field(min_length=1)
    subject_id: str = Field(min_length=1)
    area_id: str = Field(min_length=1)
    module_id: str = Field(min_length=1)
    title: str = Field(min_length=3)
    short_description: str = Field(min_length=10)
    learning_objective: str = Field(min_length=10)
    difficulty: int = Field(ge=1, le=5)
    estimated_minutes: int = Field(ge=1, le=90)
    node_type: str = Field(min_length=1)
    prerequisites: list[str] = Field(default_factory=list)
    tags: list[str] = Field(default_factory=list)
    reward_type: str | None = None
    reward_amount: int | None = Field(default=None, ge=0)

    @field_validator(
        "id",
        "path_id",
        "subject_id",
        "area_id",
        "module_id",
        "node_type",
        "reward_type",
    )
    @classmethod
    def normalize_identifier(cls, value: str | None) -> str | None:
        if value is None:
            return None
        return value.strip()

    @field_validator("tags", "prerequisites")
    @classmethod
    def normalize_list(cls, value: list[str]) -> list[str]:
        return [item.strip() for item in value if item.strip()]


class Lesson(BaseModel):
    model_config = ConfigDict(extra="forbid")

    node_id: str = Field(min_length=3)
    title: str = Field(min_length=3)
    intro: str = Field(min_length=20)
    core_explanation: str = Field(min_length=80)
    formula: str | None = None
    example: str = Field(min_length=20)
    summary: str = Field(min_length=20)
    key_concepts: list[str] = Field(default_factory=list, min_length=1)
    reflection_question: str = Field(min_length=10)
    difficulty: int = Field(ge=1, le=5)
    estimated_minutes: int = Field(ge=1, le=90)

    @field_validator("node_id")
    @classmethod
    def normalize_node_id(cls, value: str) -> str:
        return value.strip()

    @field_validator("formula")
    @classmethod
    def blank_formula_to_none(cls, value: str | None) -> str | None:
        if value is None:
            return None
        value = value.strip()
        return value or None


class NodeBatch(BaseModel):
    model_config = ConfigDict(extra="forbid")

    nodes: list[LearningNode] = Field(min_length=1)


class LessonBatch(BaseModel):
    model_config = ConfigDict(extra="forbid")

    lessons: list[Lesson] = Field(min_length=1)


def model_to_dict(model: BaseModel) -> dict[str, Any]:
    return model.model_dump(mode="json", exclude_none=True)
