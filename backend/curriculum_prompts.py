from __future__ import annotations


def spec_prompt(subject: str, start_level: str, target_level: str) -> str:
    return f"""
Agisci come curriculum architect.

Devi creare la specifica tecnica per generare un programma di studio esteso e completo.

Input:
- materia: {subject}
- livello iniziale: {start_level}
- livello finale: {target_level}
- lingua: it

Il curriculum deve essere:
- progressivo
- esteso
- accademico
- adatto a microlezioni
- convertibile in learning tree
- usabile in una app gamificata
- adatto alla generazione successiva di quest di comprensione

Non generare macroaree.
Non generare moduli.
Non generare lezioni.
Non generare quest.
Genera solo la specifica tecnica.
Restituisci solo JSON valido con chiave root "spec".
""".strip()


def macro_areas_prompt(spec_json: str) -> str:
    return f"""
Agisci come progettista didattico accademico.

Usa questa CurriculumSpec:
{spec_json}

Genera la mappa di alto livello della materia.

Regole:
- genera solo macroaree
- non generare moduli
- non generare nodi
- non generare lezioni
- le macroaree devono essere ordinate
- le macroaree non devono sovrapporsi
- la copertura deve essere ampia e completa
- restituisci solo JSON valido con chiave root "macro_areas"
""".strip()


def modules_prompt(spec_json: str, macro_area_json: str) -> str:
    return f"""
Agisci come curriculum designer.

CurriculumSpec:
{spec_json}

Macroarea da espandere:
{macro_area_json}

Genera i moduli progressivi di questa macroarea.

Regole:
- genera solo moduli
- non generare nodi
- non generare lezioni
- i moduli devono essere ordinati
- i moduli devono coprire l'intera macroarea
- evita sovrapposizioni
- evita titoli vaghi
- restituisci solo JSON valido con chiave root "modules"
""".strip()


def concept_inventory_prompt(spec_json: str, module_json: str) -> str:
    return f"""
Agisci come esperto disciplinare.

CurriculumSpec:
{spec_json}

Modulo:
{module_json}

Genera un inventario concettuale completo per questo modulo.

Regole:
- genera concetti, non lezioni
- ogni concetto deve essere distinguibile
- includi concetti core, support ed enrichment
- indica prerequisiti concettuali
- indica errori comuni
- evita duplicati
- restituisci solo JSON valido con chiave root "concepts"
""".strip()


def learning_nodes_prompt(
    spec_json: str,
    module_json: str,
    concept_inventory_json: str,
) -> str:
    return f"""
Agisci come instructional designer.

CurriculumSpec:
{spec_json}

Modulo:
{module_json}

Inventario concettuale:
{concept_inventory_json}

Genera learning nodes atomici.

Regole:
- ogni nodo deve essere studiabile in una microlezione
- ogni nodo deve avere un obiettivo verificabile
- ogni nodo deve coprire uno o pochi concetti collegati
- non generare lezioni
- non generare quest
- non generare spiegazioni lunghe
- non creare nodi troppo grandi
- mantieni ordine progressivo
- restituisci solo JSON valido con chiave root "learning_nodes"
""".strip()


def audit_prompt(curriculum_json: str) -> str:
    return f"""
Agisci come revisore accademico e quality assurance didattico.

Analizza questo curriculum:
{curriculum_json}

Valuta:
- completezza
- progressione
- prerequisiti
- granularità
- duplicazioni
- lacune
- moduli deboli
- nodi orfani
- salti di difficoltà

Non riscrivere il curriculum.
Fai solo audit.
Restituisci solo JSON valido con chiave root "audit".
Lo schema obbligatorio è:
{{
  "audit": {{
    "curriculum_id": "",
    "overall_score": 0.0,
    "is_acceptable": false,
    "missing_areas": [],
    "weak_modules": [],
    "duplicate_nodes": [],
    "orphan_nodes": [],
    "prerequisite_issues": [],
    "granularity_issues": [],
    "recommended_new_nodes": [],
    "final_notes": ""
  }}
}}
overall_score deve essere un numero tra 0 e 1.
is_acceptable deve essere true solo se overall_score >= 0.75 e non ci sono problemi gravi.
Non usare chiavi alternative come completezza, progressione o prerequisiti.
""".strip()
