from __future__ import annotations


JSON_RULES = """
Rispondi solo con JSON valido.
Non usare markdown.
Non includere testo prima o dopo il JSON.
Non usare commenti.
Scrivi contenuti in italiano.
Produci micro-lezioni teoriche, concise e chiare.
Evita esercizi numerici lunghi.
""".strip()


def build_nodes_prompt(
    path_id: str,
    subject_id: str,
    area_id: str,
    module_id: str,
    topic: str,
    count: int,
    difficulty: int,
) -> str:
    reward_type = _reward_type_for_path(path_id)
    reward_amount = difficulty * 10
    return f"""
{JSON_RULES}

Genera {count} learning nodes per un'app idle/self-learning.
Contesto:
- path_id: {path_id}
- subject_id: {subject_id}
- area_id: {area_id}
- module_id: {module_id}
- reward_type: {reward_type}
- reward_amount default: difficulty * 10
- argomento: {topic}
- difficolta preferita: {difficulty}

Schema obbligatorio:
{{
  "nodes": [
    {{
      "id": "stringa_snake_case_univoca",
      "path_id": "{path_id}",
      "subject_id": "{subject_id}",
      "area_id": "{area_id}",
      "module_id": "{module_id}",
      "title": "titolo breve",
      "short_description": "descrizione breve",
      "learning_objective": "obiettivo verificabile",
      "difficulty": intero da 1 a 5,
      "estimated_minutes": intero,
      "node_type": "concept|principle|method|reflection",
      "prerequisites": ["id_prerequisito"],
      "tags": ["tag"],
      "reward_type": "{reward_type}",
      "reward_amount": {reward_amount}
    }}
  ]
}}

Regole:
- Gli id devono essere stabili, leggibili e in snake_case.
- path_id, subject_id, area_id e module_id devono restare esattamente quelli
  indicati nel contesto.
- reward_type deve restare esattamente "{reward_type}".
- reward_amount deve essere difficulty * 10.
- Usa prerequisites solo se necessari e solo fra nodi dello stesso batch.
- estimated_minutes deve stare fra 5 e 30.
""".strip()


def build_lesson_prompt(node_json: str) -> str:
    return f"""
{JSON_RULES}

Genera una lezione teorica associata a questo learning node:
{node_json}

Schema obbligatorio:
{{
  "lessons": [
    {{
      "node_id": "id del nodo",
      "title": "titolo lezione",
      "intro": "introduzione breve",
      "core_explanation": "spiegazione centrale chiara",
      "formula": "formula opzionale oppure null",
      "example": "esempio concettuale breve",
      "summary": "sintesi finale",
      "key_concepts": ["concetto"],
      "reflection_question": "domanda riflessiva",
      "difficulty": intero da 1 a 5,
      "estimated_minutes": intero
    }}
  ]
}}

Regole:
- Crea una sola lezione.
- La lezione deve essere autonoma e compatta.
- Non creare quiz.
- Non creare esercizi numerici lunghi.
- Usa formula solo se davvero utile.
""".strip()


def _reward_type_for_path(path_id: str) -> str:
    return {
        "mondo": "shen",
        "world": "shen",
        "se": "essenza",
        "self": "essenza",
    }.get(path_id, "xp")
