from typing import Literal

from pydantic import BaseModel, Field


CheckResult = Literal["understood", "partially_understood", "review_needed"]
PathId = Literal["knowledge", "world", "self"]


class GenerateLearningContentRequest(BaseModel):
    questId: str
    pathId: PathId
    title: str
    topic: str
    description: str
    estimatedMinutes: int = Field(default=8, ge=5, le=12)


class LearningSection(BaseModel):
    heading: str
    body: str


class LearningContent(BaseModel):
    id: str
    questId: str
    title: str
    introduction: str
    sections: list[LearningSection]
    keyIdeas: list[str]
    comprehensionQuestion: str
    expectedConcepts: list[str]
    shortSummary: str


class CheckAnswerRequest(BaseModel):
    questId: str
    question: str
    expectedConcepts: list[str]
    userAnswer: str


class CheckAnswerResponse(BaseModel):
    score: int = Field(ge=0, le=100)
    result: CheckResult
    feedback: str
    matchedConcepts: list[str]
    missingConcepts: list[str]
    majorErrors: list[str]
    rewardMultiplier: float = Field(ge=0, le=1)
