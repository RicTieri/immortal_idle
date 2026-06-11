from __future__ import annotations

import json
from pathlib import Path

from editorial.catalog import CATALOG_PATH, load_catalog
from editorial.db import DATA_DIR, fetch_lessons, fetch_nodes
from editorial.models import model_to_dict
from editorial.validators import (
    validate_lessons_reference_nodes,
    validate_missing_prerequisites,
)


EXPORT_DIR = DATA_DIR
FLUTTER_ASSET_DIR = DATA_DIR.parent.parent / "assets" / "data"
NODES_EXPORT_PATH = EXPORT_DIR / "learning_nodes.json"
LESSONS_EXPORT_PATH = EXPORT_DIR / "lessons.json"
CATALOG_EXPORT_PATH = EXPORT_DIR / "catalog.json"


def export_flutter_json() -> tuple[Path, Path, Path, list[str]]:
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    FLUTTER_ASSET_DIR.mkdir(parents=True, exist_ok=True)
    nodes = fetch_nodes()
    lessons = fetch_lessons()
    node_ids = {node.id for node in nodes}
    warnings = validate_missing_prerequisites(nodes)
    warnings.extend(validate_lessons_reference_nodes(lessons, node_ids))

    catalog = load_catalog(CATALOG_PATH)
    node_payload = [model_to_dict(node) for node in nodes]
    lesson_payload = [model_to_dict(lesson) for lesson in lessons]

    _write_json(CATALOG_EXPORT_PATH, catalog)
    _write_json(NODES_EXPORT_PATH, node_payload)
    _write_json(LESSONS_EXPORT_PATH, lesson_payload)
    _write_json(FLUTTER_ASSET_DIR / "catalog.json", catalog)
    _write_json(FLUTTER_ASSET_DIR / "learning_nodes.json", node_payload)
    _write_json(FLUTTER_ASSET_DIR / "lessons.json", lesson_payload)
    return CATALOG_EXPORT_PATH, NODES_EXPORT_PATH, LESSONS_EXPORT_PATH, warnings


def _write_json(path: Path, data: object) -> None:
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
