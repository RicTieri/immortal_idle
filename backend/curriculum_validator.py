from __future__ import annotations

from collections import Counter
from dataclasses import dataclass, field

from curriculum_models import CurriculumBundle


@dataclass
class CurriculumValidationResult:
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)

    @property
    def is_valid(self) -> bool:
        return not self.errors


def validate_curriculum_structure(
    curriculum: CurriculumBundle,
) -> CurriculumValidationResult:
    result = CurriculumValidationResult()
    macro_ids = [item.id for item in curriculum.macro_areas]
    module_ids = [item.id for item in curriculum.modules]
    concept_ids = [item.id for item in curriculum.concepts]
    node_ids = [item.id for item in curriculum.learning_nodes]

    _add_duplicate_errors(result, "macro_area.id", macro_ids)
    _add_duplicate_errors(result, "module.id", module_ids)
    _add_duplicate_errors(result, "concept.id", concept_ids)
    _add_duplicate_errors(result, "learning_node.id", node_ids)

    macro_id_set = set(macro_ids)
    module_id_set = set(module_ids)
    node_id_set = set(node_ids)

    for module in curriculum.modules:
        if module.macro_area_id not in macro_id_set:
            result.errors.append(
                f"Modulo {module.id} riferisce macroarea inesistente {module.macro_area_id}."
            )

    for concept in curriculum.concepts:
        if concept.module_id not in module_id_set:
            result.errors.append(
                f"Concetto {concept.id} riferisce modulo inesistente {concept.module_id}."
            )

    for node in curriculum.learning_nodes:
        if node.module_id not in module_id_set:
            result.errors.append(
                f"Nodo {node.id} riferisce modulo inesistente {node.module_id}."
            )
        if not node.learning_objective.strip():
            result.errors.append(f"Nodo {node.id} senza learning_objective.")
        if node.estimated_minutes < 5 or node.estimated_minutes > 30:
            result.errors.append(
                f"Nodo {node.id} estimated_minutes fuori range: {node.estimated_minutes}."
            )
        if node.difficulty < 1 or node.difficulty > 10:
            result.errors.append(
                f"Nodo {node.id} difficulty fuori range: {node.difficulty}."
            )
        for prerequisite_id in node.prerequisite_nodes:
            if prerequisite_id not in node_id_set:
                result.errors.append(
                    f"Nodo {node.id} prerequisite_node inesistente: {prerequisite_id}."
                )

    for module_id in module_id_set:
        if not any(node.module_id == module_id for node in curriculum.learning_nodes):
            result.errors.append(f"Modulo {module_id} completamente vuoto.")

    for macro_id in macro_id_set:
        if not any(module.macro_area_id == macro_id for module in curriculum.modules):
            result.errors.append(f"Macroarea {macro_id} completamente vuota.")

    minimum_modules = curriculum.spec.minimum_modules_per_macro_area
    for macro_id in macro_id_set:
        count = sum(1 for module in curriculum.modules if module.macro_area_id == macro_id)
        if count < minimum_modules:
            result.warnings.append(
                f"Macroarea {macro_id} ha {count} moduli, minimo richiesto {minimum_modules}."
            )

    minimum_nodes = curriculum.spec.minimum_nodes_per_module
    for module_id in module_id_set:
        count = sum(1 for node in curriculum.learning_nodes if node.module_id == module_id)
        if count < minimum_nodes:
            result.warnings.append(
                f"Modulo {module_id} ha {count} nodi, minimo richiesto {minimum_nodes}."
            )

    return result


def _add_duplicate_errors(
    result: CurriculumValidationResult,
    label: str,
    values: list[str],
) -> None:
    for value, count in Counter(values).items():
        if count > 1:
            result.errors.append(f"ID duplicato per {label}: {value}.")
