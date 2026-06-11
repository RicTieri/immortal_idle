from __future__ import annotations

from pydantic import BaseModel, Field


class CheckAnswerRequest(BaseModel):
    node_id: str
    lesson_title: str
    learning_objective: str
    lesson_summary: str
    key_concepts: list[str] = Field(default_factory=list)
    reflection_question: str
    user_answer: str


class CheckAnswerResponse(BaseModel):
    passed: bool
    score: float = Field(ge=0, le=1)
    feedback: str
    missing_concepts: list[str] = Field(default_factory=list)
    misconceptions: list[str] = Field(default_factory=list)
    suggested_revision: str
