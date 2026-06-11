from __future__ import annotations

from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator


JobStatus = Literal[
    "pending",
    "generating_spec",
    "generating_macro_areas",
    "generating_modules",
    "generating_concepts",
    "generating_nodes",
    "validating",
    "auditing",
    "completed",
    "needs_revision",
    "failed",
]


class CurriculumSpec(BaseModel):
    model_config = ConfigDict(extra="ignore")

    id: str = Field(min_length=2)
    subject: str = Field(min_length=1)
    start_level: str = Field(min_length=1)
    target_level: str = Field(min_length=1)
    language: str = "it"
    curriculum_style: str = "accademico progressivo"
    depth: str = "esteso"
    lesson_duration_minutes: int = Field(default=12, ge=5, le=30)
    minimum_macro_areas: int = Field(default=4, ge=1)
    minimum_modules_per_macro_area: int = Field(default=3, ge=1)
    minimum_nodes_per_module: int = Field(default=6, ge=1)
    goals: list[str] = Field(default_factory=list)
    completion_criteria: list[str] = Field(default_factory=list)
    validation_rules: list[str] = Field(default_factory=list)

    @field_validator("id")
    @classmethod
    def normalize_id(cls, value: str) -> str:
        return _slug(value)


class MacroArea(BaseModel):
    model_config = ConfigDict(extra="ignore")

    id: str = Field(min_length=2)
    curriculum_id: str = Field(min_length=2)
    title: str = Field(min_length=1)
    purpose: str = Field(min_length=1)
    order_index: int = Field(ge=0)
    academic_role: str = ""
    expected_depth: str = ""
    prerequisite_macro_areas: list[str] = Field(default_factory=list)

    @field_validator("id", "curriculum_id")
    @classmethod
    def normalize_identifier(cls, value: str) -> str:
        return _slug(value)


class CurriculumModule(BaseModel):
    model_config = ConfigDict(extra="ignore")

    id: str = Field(min_length=2)
    curriculum_id: str = Field(min_length=2)
    macro_area_id: str = Field(min_length=2)
    title: str = Field(min_length=1)
    purpose: str = Field(min_length=1)
    order_index: int = Field(ge=0)
    entry_requirements: list[str] = Field(default_factory=list)
    exit_competencies: list[str] = Field(default_factory=list)
    expected_node_count: int = Field(default=6, ge=1)
    difficulty_range: list[int] = Field(default_factory=lambda: [1, 3])
    academic_depth: str = ""

    @field_validator("id", "curriculum_id", "macro_area_id")
    @classmethod
    def normalize_identifier(cls, value: str) -> str:
        return _slug(value)


class Concept(BaseModel):
    model_config = ConfigDict(extra="ignore")

    id: str = Field(min_length=2)
    curriculum_id: str = Field(min_length=2)
    module_id: str = Field(min_length=2)
    name: str = Field(min_length=1)
    scope: str = ""
    importance: str = ""
    difficulty: int = Field(ge=1, le=10)
    requires: list[str] = Field(default_factory=list)
    enables: list[str] = Field(default_factory=list)
    misconceptions: list[str] = Field(default_factory=list)

    @field_validator("id", "curriculum_id", "module_id")
    @classmethod
    def normalize_identifier(cls, value: str) -> str:
        return _slug(value)


class CurriculumLearningNode(BaseModel):
    model_config = ConfigDict(extra="ignore")

    id: str = Field(min_length=2)
    curriculum_id: str = Field(min_length=2)
    module_id: str = Field(min_length=2)
    title: str = Field(min_length=1)
    learning_objective: str = Field(min_length=1)
    covered_concepts: list[str] = Field(default_factory=list)
    prerequisite_nodes: list[str] = Field(default_factory=list)
    difficulty: int = Field(ge=1, le=10)
    estimated_minutes: int = Field(ge=1, le=120)
    bloom_level: str = ""
    academic_depth: str = ""
    completion_criteria: list[str] = Field(default_factory=list)
    common_misconceptions: list[str] = Field(default_factory=list)
    suggested_question_type: str = ""
    status: str = "draft"

    @field_validator("id", "curriculum_id", "module_id")
    @classmethod
    def normalize_identifier(cls, value: str) -> str:
        return _slug(value)


class CurriculumAudit(BaseModel):
    model_config = ConfigDict(extra="ignore")

    curriculum_id: str = Field(min_length=2)
    overall_score: float = Field(ge=0, le=1)
    is_acceptable: bool
    missing_areas: list[str] = Field(default_factory=list)
    weak_modules: list[str] = Field(default_factory=list)
    duplicate_nodes: list[str] = Field(default_factory=list)
    orphan_nodes: list[str] = Field(default_factory=list)
    prerequisite_issues: list[str] = Field(default_factory=list)
    granularity_issues: list[str] = Field(default_factory=list)
    recommended_new_nodes: list[str] = Field(default_factory=list)
    final_notes: str = ""

    @field_validator("curriculum_id")
    @classmethod
    def normalize_identifier(cls, value: str) -> str:
        return _slug(value)


class CurriculumGenerationJob(BaseModel):
    model_config = ConfigDict(extra="ignore")

    id: str
    subject: str
    start_level: str
    target_level: str
    status: JobStatus = "pending"
    current_step: str = ""
    progress: int = Field(default=0, ge=0, le=100)
    error: str | None = None
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
    updated_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
    result_curriculum_id: str | None = None


class CurriculumBundle(BaseModel):
    model_config = ConfigDict(extra="ignore")

    spec: CurriculumSpec
    macro_areas: list[MacroArea]
    modules: list[CurriculumModule]
    concepts: list[Concept]
    learning_nodes: list[CurriculumLearningNode]
    audit: CurriculumAudit | None = None
    status: str = "draft"

    def to_jsonable(self) -> dict[str, Any]:
        return self.model_dump(mode="json", exclude_none=True)


class CurriculumGenerateRequest(BaseModel):
    subject: str = Field(min_length=1)
    start_level: str = Field(min_length=1)
    target_level: str = Field(min_length=1)


def _slug(value: str) -> str:
    return (
        value.strip()
        .lower()
        .replace(" ", "_")
        .replace("/", "_")
        .replace("-", "_")
    )
