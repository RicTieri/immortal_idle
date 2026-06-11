from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from editorial.db import DATA_DIR


CATALOG_PATH = DATA_DIR / "catalog.json"


def load_catalog(path: Path = CATALOG_PATH) -> dict[str, Any]:
    if not path.exists():
        return {"paths": {}}
    return json.loads(path.read_text(encoding="utf-8"))


def label_for(item: dict[str, Any], fallback: str) -> str:
    return str(item.get("name") or fallback)


def path_options(catalog: dict[str, Any]) -> dict[str, dict[str, Any]]:
    return catalog.get("paths", {})


def subject_options(catalog: dict[str, Any], path_id: str) -> dict[str, dict[str, Any]]:
    path = path_options(catalog).get(path_id, {})
    return path.get("subjects", {})


def area_options(
    catalog: dict[str, Any],
    path_id: str,
    subject_id: str,
) -> dict[str, dict[str, Any]]:
    subject = subject_options(catalog, path_id).get(subject_id, {})
    return subject.get("areas", {})


def module_options(
    catalog: dict[str, Any],
    path_id: str,
    subject_id: str,
    area_id: str,
) -> dict[str, dict[str, Any]]:
    area = area_options(catalog, path_id, subject_id).get(area_id, {})
    return area.get("modules", {})
