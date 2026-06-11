from ai.schemas import (
    CheckAnswerRequest,
    GenerateLearningContentRequest,
)


STYLE_RULES = """
Regole:
- Crea solo pratiche di lettura e comprensione.
- Niente quiz, esercizi matematici complessi, attivita fisiche o task lunghi.
- Durata tra 5 e 12 minuti.
- Stile chiaro, calmo, colto e accessibile.
- Reward per Via: knowledge usa solo shen, world usa solo xp, self usa solo jing.
- Rispondi sempre e solo con JSON valido.
"""


PATH_GUIDE = """
Vie:
- knowledge / Via del Sapere: matematica, fisica, chimica, biologia, filosofia, informatica, lingue, medicina teorica.
- world / Via del Mondo: storia, letteratura, arte, geografia, civilta, mitologia, religioni, scienze umane.
- self / Via del Se: attenzione, disciplina, journaling, abitudini, meditazione, gestione del tempo, emozioni, focus.
"""

def learning_content_prompt(request: GenerateLearningContentRequest) -> str:
    return f"""
Crea un breve contenuto di lettura per questa pratica.
Quest: {request.title}
Via: {request.pathId}
Tema: {request.topic}
Descrizione: {request.description}
Durata: {request.estimatedMinutes} minuti

{STYLE_RULES}

Schema JSON:
{{
  "id": "string",
  "questId": "{request.questId}",
  "title": "string",
  "introduction": "string",
  "sections": [{{"heading": "string", "body": "string"}}],
  "keyIdeas": ["string"],
  "comprehensionQuestion": "string",
  "expectedConcepts": ["string"],
  "shortSummary": "string"
}}
"""


def check_answer_prompt(request: CheckAnswerRequest) -> str:
    return f"""
Valuta se la risposta dell'utente mostra comprensione dei concetti attesi.
Domanda: {request.question}
Concetti attesi: {request.expectedConcepts}
Risposta utente: {request.userAnswer}

Regole:
- Non premiare risposte vuote o evasive.
- understood: comprende la maggior parte dei concetti.
- partially_understood: comprende alcuni concetti ma manca chiarezza.
- review_needed: risposta insufficiente o fuori tema.
- Rispondi sempre e solo con JSON valido.

Schema JSON:
{{
  "score": 0,
  "result": "understood|partially_understood|review_needed",
  "feedback": "string",
  "matchedConcepts": ["string"],
  "missingConcepts": ["string"],
  "majorErrors": ["string"],
  "rewardMultiplier": 0.0
}}
"""
