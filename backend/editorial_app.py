from __future__ import annotations

import json

import pandas as pd
import streamlit as st
from pydantic import ValidationError

from curriculum_builder import CurriculumBuilder
from curriculum_repository import CurriculumRepository
from editorial.catalog import (
    area_options,
    label_for,
    load_catalog,
    module_options,
    path_options,
    subject_options,
)
from editorial.db import (
    database_counts,
    fetch_lessons,
    fetch_node,
    fetch_nodes,
    get_nodes_without_lessons,
    init_db,
    list_node_ids,
    save_lesson,
    upsert_nodes,
)
from editorial.exporters import export_flutter_json
from editorial.models import LearningNode, Lesson, model_to_dict
from editorial.ollama_client import (
    AVAILABLE_MODELS,
    DEFAULT_MODEL,
    OllamaError,
    generate_json,
)
from editorial.prompts import build_lesson_prompt, build_nodes_prompt
from editorial.validators import (
    validate_lesson_payload,
    validate_lessons_reference_nodes,
    validate_missing_prerequisites,
    validate_node_payload,
    validation_error_to_text,
)


st.set_page_config(
    page_title="Learning Backend Editoriale",
    page_icon="📚",
    layout="wide",
)


def main() -> None:
    init_db()
    st.title("Learning Backend Editoriale")
    st.caption("Tool locale per generare, validare e esportare contenuti didattici.")

    model = st.sidebar.selectbox(
        "Modello Ollama",
        AVAILABLE_MODELS,
        index=AVAILABLE_MODELS.index(DEFAULT_MODEL),
    )
    scope = render_catalog_sidebar()

    tab_nodes, tab_lessons, tab_curriculum, tab_database = st.tabs(
        ["Genera nodi", "Genera contenuto", "Curriculum Generator", "Database"]
    )

    with tab_nodes:
        render_nodes_section(model, scope)
    with tab_lessons:
        render_lessons_section(model, scope)
    with tab_curriculum:
        render_curriculum_generator_section(model)
    with tab_database:
        render_database_section()


def render_catalog_sidebar() -> dict[str, str]:
    catalog = load_catalog()
    paths = path_options(catalog)
    if not paths:
        st.sidebar.error("Catalogo non disponibile: backend/data/catalog.json")
        return {
            "path_id": "",
            "subject_id": "",
            "area_id": "",
            "module_id": "",
            "module_label": "",
        }

    st.sidebar.divider()
    st.sidebar.subheader("Catalogo")
    path_id = st.sidebar.selectbox(
        "Via",
        list(paths.keys()),
        format_func=lambda item: label_for(paths[item], item),
    )
    subjects = subject_options(catalog, path_id)
    subject_id = st.sidebar.selectbox(
        "Materia",
        list(subjects.keys()),
        format_func=lambda item: label_for(subjects[item], item),
    )
    areas = area_options(catalog, path_id, subject_id)
    area_id = st.sidebar.selectbox(
        "Area",
        list(areas.keys()),
        format_func=lambda item: label_for(areas[item], item),
    )
    modules = module_options(catalog, path_id, subject_id, area_id)
    module_id = st.sidebar.selectbox(
        "Modulo",
        list(modules.keys()),
        format_func=lambda item: label_for(modules[item], item),
    )
    module_label = label_for(modules[module_id], module_id)
    return {
        "path_id": path_id,
        "subject_id": subject_id,
        "area_id": area_id,
        "module_id": module_id,
        "module_label": module_label,
    }


def render_nodes_section(model: str, scope: dict[str, str]) -> None:
    st.header("Genera nodi")
    st.caption(
        " / ".join(
            [
                scope["path_id"],
                scope["subject_id"],
                scope["area_id"],
                scope["module_id"],
            ]
        )
    )
    with st.form("generate_nodes_form"):
        col_a, col_b, col_c, col_d = st.columns(4)
        col_a.text_input("path_id", value=scope["path_id"], disabled=True)
        col_b.text_input("subject_id", value=scope["subject_id"], disabled=True)
        col_c.text_input("area_id", value=scope["area_id"], disabled=True)
        col_d.text_input("module_id", value=scope["module_id"], disabled=True)
        topic = st.text_area("Argomento", value=scope["module_label"])
        col_d, col_e = st.columns(2)
        count = col_d.number_input("Numero nodi", min_value=1, max_value=12, value=4)
        difficulty = col_e.slider("Difficoltà preferita", 1, 5, 2)
        submitted = st.form_submit_button("Genera nodi per questo modulo")

    if not submitted:
        return

    prompt = build_nodes_prompt(
        path_id=scope["path_id"],
        subject_id=scope["subject_id"],
        area_id=scope["area_id"],
        module_id=scope["module_id"],
        topic=topic.strip(),
        count=int(count),
        difficulty=int(difficulty),
    )
    try:
        payload = generate_json(prompt, model=model)
        nodes, warnings = validate_node_payload(payload)
        existing_ids = set(list_node_ids())
        warnings.extend(validate_missing_prerequisites(nodes, existing_ids))
        saved = upsert_nodes(nodes)
    except OllamaError as exc:
        st.error(str(exc))
        return
    except ValidationError as exc:
        st.error("Validazione nodi fallita.")
        st.code(validation_error_to_text(exc))
        return

    st.success(f"Salvati {saved} nodi.")
    show_warnings(warnings)
    st.json({"nodes": [model_to_dict(node) for node in nodes]})


def render_lessons_section(model: str, scope: dict[str, str]) -> None:
    st.header("Genera contenuto")
    node_ids = list_node_ids()
    if not node_ids:
        st.info("Genera o importa almeno un nodo prima di creare una lezione.")
        return

    filtered_nodes = [
        node
        for node in fetch_nodes()
        if node.path_id == scope["path_id"]
        and node.subject_id == scope["subject_id"]
        and node.area_id == scope["area_id"]
        and node.module_id == scope["module_id"]
    ]
    options = [node.id for node in filtered_nodes] or node_ids
    selected_node_id = st.selectbox("Nodo", options)
    node = fetch_node(selected_node_id)
    if node is not None:
        st.caption(node.title)
        st.json(model_to_dict(node), expanded=False)

    if st.button("Genera lezione per nodo selezionato"):
        if node is None:
            st.error("Nodo non trovato.")
            return
        try:
            lesson = generate_lesson_for_node(node, model)
            save_lesson(lesson)
        except (OllamaError, ValidationError, ValueError) as exc:
            st.error(f"Generazione fallita per {node.id}: {exc}")
            return
        st.success(f"Lezione salvata per {node.id}.")
        st.json({"lessons": [model_to_dict(lesson)]})

    st.subheader("Genera lezioni mancanti")
    max_lessons_to_generate = st.number_input(
        "max_lessons_to_generate",
        min_value=1,
        max_value=50,
        value=5,
    )
    missing_module = get_nodes_without_lessons(**_scope_filter(scope))
    st.caption(f"Lezioni mancanti nel modulo: {len(missing_module)}")
    col_a, col_b = st.columns(2)
    if col_a.button("Genera tutte le lezioni mancanti del modulo"):
        summary = generate_missing_lessons(
            _scope_filter(scope),
            model,
            max_lessons_to_generate=int(max_lessons_to_generate),
        )
        render_generation_summary(summary)
    if col_b.button("Genera tutte le lezioni mancanti della materia"):
        summary = generate_missing_lessons(
            {
                "path_id": scope["path_id"],
                "subject_id": scope["subject_id"],
            },
            model,
            max_lessons_to_generate=int(max_lessons_to_generate),
        )
        render_generation_summary(summary)


def generate_lesson_for_node(node: LearningNode, model: str) -> Lesson:
    prompt = build_lesson_prompt(json.dumps(model_to_dict(node), ensure_ascii=False))
    payload = generate_json(prompt, model=model)
    lessons = validate_lesson_payload(payload)
    warnings = validate_lessons_reference_nodes(lessons, {node.id})
    if warnings:
        raise ValueError("; ".join(warnings))
    lesson = lessons[0]
    if lesson.node_id != node.id:
        raise ValueError(
            f"La lezione generata usa node_id {lesson.node_id}, atteso {node.id}."
        )
    return lesson


def generate_missing_lessons(
    scope: dict[str, str],
    model: str,
    max_lessons_to_generate: int = 5,
) -> dict[str, object]:
    missing_nodes = get_nodes_without_lessons(**scope)
    all_scoped_nodes = [
        node
        for node in fetch_nodes()
        if all(getattr(node, key) == value for key, value in scope.items())
    ]
    existing_count = len(all_scoped_nodes) - len(missing_nodes)
    summary: dict[str, object] = {
        "generate": 0,
        "fallite": 0,
        "già esistenti": max(0, existing_count),
        "errors": [],
    }
    for node in missing_nodes[:max_lessons_to_generate]:
        try:
            lesson = generate_lesson_for_node(node, model)
            save_lesson(lesson)
            summary["generate"] = int(summary["generate"]) + 1
        except (OllamaError, ValidationError, ValueError) as exc:
            summary["fallite"] = int(summary["fallite"]) + 1
            errors = summary["errors"]
            assert isinstance(errors, list)
            errors.append(f"{node.id}: {exc}")
    return summary


def render_generation_summary(summary: dict[str, object]) -> None:
    st.success(
        "Riepilogo: "
        f"generate={summary['generate']}, "
        f"fallite={summary['fallite']}, "
        f"già esistenti={summary['già esistenti']}"
    )
    errors = summary.get("errors", [])
    if isinstance(errors, list):
        for error in errors:
            st.error(str(error))


def _scope_filter(scope: dict[str, str]) -> dict[str, str]:
    return {
        "path_id": scope["path_id"],
        "subject_id": scope["subject_id"],
        "area_id": scope["area_id"],
        "module_id": scope["module_id"],
    }


def render_database_section() -> None:
    st.header("Database")
    counts = database_counts()
    st.write(counts)

    nodes = fetch_nodes()
    lessons = fetch_lessons()

    st.subheader("Learning nodes")
    if nodes:
        st.dataframe(pd.DataFrame([model_to_dict(node) for node in nodes]))
    else:
        st.info("Nessun nodo salvato.")

    st.subheader("Lessons")
    if lessons:
        st.dataframe(pd.DataFrame([model_to_dict(lesson) for lesson in lessons]))
    else:
        st.info("Nessuna lezione salvata.")

    if st.button("Export JSON"):
        catalog_path, nodes_path, lessons_path, warnings = export_flutter_json()
        st.success(
            "Export completato: "
            f"{catalog_path.name}, {nodes_path.name}, {lessons_path.name}"
        )
        show_warnings(warnings)


def render_curriculum_generator_section(model: str) -> None:
    st.header("Curriculum Generator")
    st.caption(
        "Genera una struttura curricolare completa via Llama/Ollama. "
        "Non crea quest e non crea lezioni."
    )
    repository = CurriculumRepository()
    with st.form("curriculum_generator_form"):
        subject = st.text_input("Materia")
        start_level = st.text_input("Livello iniziale")
        target_level = st.text_input("Livello finale")
        submitted = st.form_submit_button("Genera curriculum")

    if submitted:
        if not subject.strip() or not start_level.strip() or not target_level.strip():
            st.error("Compila materia, livello iniziale e livello finale.")
        else:
            job = repository.create_job(subject.strip(), start_level.strip(), target_level.strip())
            with st.spinner("Generazione curriculum in corso..."):
                try:
                    builder = CurriculumBuilder(repository=repository)
                    builder.client.model = model
                    bundle = builder.generate_full_curriculum(
                        subject=job.subject,
                        start_level=job.start_level,
                        target_level=job.target_level,
                        job_id=job.id,
                    )
                except Exception as exc:
                    repository.update_job(
                        job.id,
                        status="failed",
                        current_step="failed",
                        progress=0,
                        error=str(exc),
                    )
                    st.error(f"Generazione fallita: {exc}")
                else:
                    st.success(f"Curriculum salvato: {bundle.spec.id}")

    st.subheader("Curricula generati")
    curricula = repository.list_curricula()
    if not curricula:
        st.info("Nessun curriculum generato.")
        return
    st.dataframe(pd.DataFrame(curricula))

    selected_id = st.selectbox(
        "Ispeziona curriculum",
        [item["id"] for item in curricula],
    )
    bundle = repository.get_curriculum(selected_id)
    if bundle is None:
        return
    audit_score = bundle.audit.overall_score if bundle.audit else None
    st.write(
        {
            "macroaree": len(bundle.macro_areas),
            "moduli": len(bundle.modules),
            "concetti": len(bundle.concepts),
            "learning_nodes": len(bundle.learning_nodes),
            "audit_score": audit_score,
            "status": bundle.status,
        }
    )
    if bundle.audit is not None:
        st.json(bundle.audit.model_dump(mode="json"), expanded=False)
        if bundle.audit.is_acceptable and st.button("Attiva curriculum"):
            repository.activate_curriculum(bundle.spec.id)
            st.success(f"Curriculum attivo: {bundle.spec.id}")


def show_warnings(warnings: list[str]) -> None:
    for warning in warnings:
        st.warning(warning)


if __name__ == "__main__":
    main()
