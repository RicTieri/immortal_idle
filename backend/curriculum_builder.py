from __future__ import annotations

import json
import uuid
from typing import Any

from pydantic import ValidationError

from curriculum_models import (
    Concept,
    CurriculumAudit,
    CurriculumBundle,
    CurriculumLearningNode,
    CurriculumModule,
    CurriculumSpec,
    MacroArea,
)
from curriculum_prompts import (
    audit_prompt,
    concept_inventory_prompt,
    learning_nodes_prompt,
    macro_areas_prompt,
    modules_prompt,
    spec_prompt,
)
from curriculum_repository import CurriculumRepository
from curriculum_validator import validate_curriculum_structure
from llama_json_client import LlamaJsonClient


class CurriculumBuilder:
    def __init__(
        self,
        client: LlamaJsonClient | None = None,
        repository: CurriculumRepository | None = None,
    ) -> None:
        self.client = client or LlamaJsonClient()
        self.repository = repository or CurriculumRepository()

    def generate_full_curriculum(
        self,
        subject: str,
        start_level: str,
        target_level: str,
        job_id: str | None = None,
    ) -> CurriculumBundle:
        self._update_job(job_id, "generating_spec", "generate_curriculum_spec", 5)
        spec = self.generate_curriculum_spec(subject, start_level, target_level)

        self._update_job(job_id, "generating_macro_areas", "generate_macro_areas", 15)
        macro_areas = self.generate_macro_areas(spec)

        modules: list[CurriculumModule] = []
        concepts: list[Concept] = []
        nodes: list[CurriculumLearningNode] = []

        self._update_job(job_id, "generating_modules", "generate_modules", 30)
        for macro_area in macro_areas:
            modules.extend(self.generate_modules(spec, macro_area))

        self._update_job(job_id, "generating_concepts", "generate_concept_inventory", 50)
        for module in modules:
            concepts.extend(self.generate_concept_inventory(spec, module))

        self._update_job(job_id, "generating_nodes", "generate_learning_nodes", 70)
        concepts_by_module = _group_by_module(concepts)
        for module in modules:
            nodes.extend(
                self.generate_learning_nodes(
                    spec,
                    module,
                    concepts_by_module.get(module.id, []),
                )
            )

        bundle = CurriculumBundle(
            spec=spec,
            macro_areas=macro_areas,
            modules=modules,
            concepts=concepts,
            learning_nodes=nodes,
            status="draft",
        )
        self._update_job(job_id, "validating", "validate_structure", 82)
        validation = self.validate_structure(bundle)
        if not validation.is_valid:
            message = "; ".join(validation.errors)
            self._update_job(job_id, "failed", "validate_structure", 82, message)
            raise ValueError(message)

        self._update_job(job_id, "auditing", "audit_curriculum", 90)
        audit = self.audit_curriculum(bundle)
        bundle = bundle.model_copy(
            update={
                "audit": audit,
                "status": "completed" if audit.is_acceptable else "needs_revision",
            }
        )
        self.save_curriculum(bundle)
        final_status = "completed" if audit.is_acceptable else "needs_revision"
        self._update_job(
            job_id,
            final_status,
            "save_curriculum",
            100,
            result_curriculum_id=spec.id,
        )
        return bundle

    def generate_curriculum_spec(
        self,
        subject: str,
        start_level: str,
        target_level: str,
    ) -> CurriculumSpec:
        payload = self.client.generate_json(
            spec_prompt(subject, start_level, target_level),
            temperature=0.2,
        )
        data = _extract(payload, "spec")
        data.setdefault("id", f"curriculum_{_slug(subject)}_{uuid.uuid4().hex[:8]}")
        data.setdefault("subject", subject)
        data.setdefault("start_level", start_level)
        data.setdefault("target_level", target_level)
        data.setdefault("language", "it")
        return CurriculumSpec.model_validate(data)

    def generate_macro_areas(self, spec: CurriculumSpec) -> list[MacroArea]:
        payload = self.client.generate_json(
            macro_areas_prompt(_dump(spec)),
            temperature=0.2,
        )
        items = _extract_list(payload, "macro_areas")
        result = []
        for index, item in enumerate(items):
            item.setdefault("curriculum_id", spec.id)
            item.setdefault("order_index", index)
            result.append(MacroArea.model_validate(item))
        return result

    def generate_modules(
        self,
        spec: CurriculumSpec,
        macro_area: MacroArea,
    ) -> list[CurriculumModule]:
        payload = self.client.generate_json(
            modules_prompt(_dump(spec), _dump(macro_area)),
            temperature=0.2,
        )
        items = _extract_list(payload, "modules")
        result = []
        for index, item in enumerate(items):
            item.setdefault("curriculum_id", spec.id)
            item.setdefault("macro_area_id", macro_area.id)
            item.setdefault("order_index", index)
            result.append(CurriculumModule.model_validate(item))
        return result

    def generate_concept_inventory(
        self,
        spec: CurriculumSpec,
        module: CurriculumModule,
    ) -> list[Concept]:
        payload = self.client.generate_json(
            concept_inventory_prompt(_dump(spec), _dump(module)),
            temperature=0.3,
        )
        items = _extract_list(payload, "concepts")
        result = []
        for item in items:
            item.setdefault("curriculum_id", spec.id)
            item.setdefault("module_id", module.id)
            result.append(Concept.model_validate(item))
        return result

    def generate_learning_nodes(
        self,
        spec: CurriculumSpec,
        module: CurriculumModule,
        concept_inventory: list[Concept],
    ) -> list[CurriculumLearningNode]:
        payload = self.client.generate_json(
            learning_nodes_prompt(_dump(spec), _dump(module), _dump_many(concept_inventory)),
            temperature=0.3,
        )
        items = _extract_list(payload, "learning_nodes")
        result = []
        for item in items:
            item.setdefault("curriculum_id", spec.id)
            item.setdefault("module_id", module.id)
            result.append(CurriculumLearningNode.model_validate(item))
        return result

    def validate_structure(self, bundle: CurriculumBundle):
        return validate_curriculum_structure(bundle)

    def audit_curriculum(self, bundle: CurriculumBundle) -> CurriculumAudit:
        payload = self.client.generate_json(
            audit_prompt(json.dumps(bundle.to_jsonable(), ensure_ascii=False)),
            temperature=0.2,
        )
        data = _extract(payload, "audit")
        data = _normalize_audit_payload(data, bundle.spec.id)
        return CurriculumAudit.model_validate(data)

    def save_curriculum(self, bundle: CurriculumBundle) -> None:
        self.repository.save_curriculum(bundle, status=bundle.status)

    def _update_job(
        self,
        job_id: str | None,
        status: str,
        current_step: str,
        progress: int,
        error: str | None = None,
        result_curriculum_id: str | None = None,
    ) -> None:
        if job_id is None:
            return
        self.repository.update_job(
            job_id,
            status=status,
            current_step=current_step,
            progress=progress,
            error=error,
            result_curriculum_id=result_curriculum_id,
        )


def generate_full_curriculum(
    subject: str,
    start_level: str,
    target_level: str,
) -> CurriculumBundle:
    return CurriculumBuilder().generate_full_curriculum(
        subject,
        start_level,
        target_level,
    )


def generate_curriculum_spec(
    subject: str,
    start_level: str,
    target_level: str,
) -> CurriculumSpec:
    return CurriculumBuilder().generate_curriculum_spec(subject, start_level, target_level)


def generate_macro_areas(spec: CurriculumSpec) -> list[MacroArea]:
    return CurriculumBuilder().generate_macro_areas(spec)


def generate_modules(
    spec: CurriculumSpec,
    macro_area: MacroArea,
) -> list[CurriculumModule]:
    return CurriculumBuilder().generate_modules(spec, macro_area)


def generate_concept_inventory(
    spec: CurriculumSpec,
    module: CurriculumModule,
) -> list[Concept]:
    return CurriculumBuilder().generate_concept_inventory(spec, module)


def generate_learning_nodes(
    spec: CurriculumSpec,
    module: CurriculumModule,
    concept_inventory: list[Concept],
) -> list[CurriculumLearningNode]:
    return CurriculumBuilder().generate_learning_nodes(spec, module, concept_inventory)


def audit_curriculum(bundle: CurriculumBundle) -> CurriculumAudit:
    return CurriculumBuilder().audit_curriculum(bundle)


def _extract(payload: dict[str, Any], key: str) -> dict[str, Any]:
    value = payload.get(key, payload)
    if not isinstance(value, dict):
        raise ValueError(f"Payload {key} non valido.")
    return value


def _extract_list(payload: dict[str, Any], key: str) -> list[dict[str, Any]]:
    value = payload.get(key, payload.get("items", []))
    if not isinstance(value, list):
        raise ValueError(f"Payload {key} non valido.")
    return [item for item in value if isinstance(item, dict)]


def _dump(model: Any) -> str:
    return json.dumps(model.model_dump(mode="json"), ensure_ascii=False)


def _dump_many(models: list[Any]) -> str:
    return json.dumps([item.model_dump(mode="json") for item in models], ensure_ascii=False)


def _group_by_module(concepts: list[Concept]) -> dict[str, list[Concept]]:
    grouped: dict[str, list[Concept]] = {}
    for concept in concepts:
        grouped.setdefault(concept.module_id, []).append(concept)
    return grouped


def _normalize_audit_payload(data: dict[str, Any], curriculum_id: str) -> dict[str, Any]:
    normalized = dict(data)
    normalized["curriculum_id"] = str(normalized.get("curriculum_id") or curriculum_id)
    if "overall_score" not in normalized:
        normalized["overall_score"] = _infer_audit_score(normalized)
    if "is_acceptable" not in normalized:
        normalized["is_acceptable"] = float(normalized["overall_score"]) >= 0.75
    normalized.setdefault("missing_areas", _as_issue_list(normalized.get("completezza")))
    normalized.setdefault("weak_modules", _as_issue_list(normalized.get("moduli_deboli")))
    normalized.setdefault("duplicate_nodes", _as_issue_list(normalized.get("duplicazioni")))
    normalized.setdefault("orphan_nodes", _as_issue_list(normalized.get("nodi_orfani")))
    normalized.setdefault("prerequisite_issues", _as_issue_list(normalized.get("prerequisiti")))
    normalized.setdefault("granularity_issues", _as_issue_list(normalized.get("granularità")))
    normalized.setdefault(
        "recommended_new_nodes",
        _as_issue_list(normalized.get("lacune")),
    )
    normalized.setdefault("final_notes", _audit_notes(normalized))
    for key in (
        "missing_areas",
        "weak_modules",
        "duplicate_nodes",
        "orphan_nodes",
        "prerequisite_issues",
        "granularity_issues",
        "recommended_new_nodes",
    ):
        normalized[key] = _as_issue_list(normalized.get(key))
    return normalized


def _infer_audit_score(data: dict[str, Any]) -> float:
    for key in ("score", "punteggio", "valutazione"):
        value = data.get(key)
        if isinstance(value, (int, float)):
            return max(0.0, min(1.0, float(value)))
    text = " ".join(str(value).lower() for value in data.values())
    if any(word in text for word in ("grave", "insufficiente", "incompleto")):
        return 0.55
    if any(word in text for word in ("buono", "adeguato", "coerente", "completo")):
        return 0.8
    return 0.65


def _as_issue_list(value: Any) -> list[str]:
    if value is None:
        return []
    if isinstance(value, list):
        return [str(item) for item in value if str(item).strip()]
    if isinstance(value, dict):
        return [
            f"{key}: {item}"
            for key, item in value.items()
            if str(item).strip()
        ]
    text = str(value).strip()
    if not text:
        return []
    if text.lower() in {"ok", "nessuno", "nessuna", "non presenti"}:
        return []
    return [text]


def _audit_notes(data: dict[str, Any]) -> str:
    parts = []
    for key, value in data.items():
        if key in {
            "curriculum_id",
            "overall_score",
            "is_acceptable",
            "missing_areas",
            "weak_modules",
            "duplicate_nodes",
            "orphan_nodes",
            "prerequisite_issues",
            "granularity_issues",
            "recommended_new_nodes",
            "final_notes",
        }:
            continue
        if isinstance(value, str) and value.strip():
            parts.append(f"{key}: {value.strip()}")
    return " | ".join(parts) or "Audit normalizzato da output AI non conforme."


def _slug(value: str) -> str:
    return value.strip().lower().replace(" ", "_").replace("/", "_")
