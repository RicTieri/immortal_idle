from ai.base_provider import AiProvider
from ai.schemas import (
    CheckAnswerRequest,
    CheckAnswerResponse,
    GenerateLearningContentRequest,
    LearningContent,
    LearningSection,
)


class MockProvider(AiProvider):
    async def generate_learning_content(
        self, request: GenerateLearningContentRequest
    ) -> LearningContent:
        key_ideas = [
            f"{request.topic} puo essere compreso osservando cause e contesto.",
            "La comprensione cresce quando si distingue il dettaglio dall'idea centrale.",
            "Ripetere con parole proprie rivela cio che e stato davvero assimilato.",
        ]
        return LearningContent(
            id=f"content-{request.questId}",
            questId=request.questId,
            title=request.title,
            introduction=(
                "Questa pratica propone una lettura breve. Leggi con calma, "
                "cercando il nucleo dell'idea piu che la memorizzazione."
            ),
            sections=[
                LearningSection(
                    heading=request.topic,
                    body=(
                        f"{request.description} Il punto non e accumulare nozioni, "
                        "ma riconoscere quali relazioni danno senso al tema."
                    ),
                ),
                LearningSection(
                    heading="Comprensione",
                    body=(
                        "Dopo la lettura, prova a spiegare l'argomento come se "
                        "lo stessi offrendo a una persona curiosa ma inesperta."
                    ),
                ),
            ],
            keyIdeas=key_ideas,
            comprehensionQuestion=(
                "Che cosa hai compreso e quali relazioni tra idee ti sembrano essenziali?"
            ),
            expectedConcepts=["idea centrale", "contesto", "relazioni"],
            shortSummary=(
                "Una buona comprensione collega il tema, il contesto e le relazioni principali."
            ),
        )

    async def check_answer(self, request: CheckAnswerRequest) -> CheckAnswerResponse:
        answer = request.userAnswer.lower().strip()
        matched = [
            concept
            for concept in request.expectedConcepts
            if concept.lower() in answer
        ]
        if len(answer) < 40:
            result = "review_needed"
            score = 25
            multiplier = 0.0
        elif len(matched) >= max(1, len(request.expectedConcepts) - 1):
            result = "understood"
            score = 88
            multiplier = 1.0
        else:
            result = "partially_understood"
            score = 62
            multiplier = 0.5
        missing = [
            concept
            for concept in request.expectedConcepts
            if concept not in matched
        ]
        return CheckAnswerResponse(
            score=score,
            result=result,
            feedback=self._feedback_for(result),
            matchedConcepts=matched,
            missingConcepts=missing,
            majorErrors=[] if result != "review_needed" else ["Risposta troppo breve o generica."],
            rewardMultiplier=multiplier,
        )

    def _feedback_for(self, result: str) -> str:
        if result == "understood":
            return "Comprensione solida: hai colto il nucleo della pratica."
        if result == "partially_understood":
            return "Buona direzione: aggiungi qualche collegamento tra le idee principali."
        return "Rileggi il testo e prova a spiegare con piu concretezza cosa hai compreso."
