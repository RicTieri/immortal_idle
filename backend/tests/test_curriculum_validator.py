from __future__ import annotations

import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from curriculum_models import (
    Concept,
    CurriculumBundle,
    CurriculumLearningNode,
    CurriculumModule,
    CurriculumSpec,
    MacroArea,
)
from curriculum_validator import validate_curriculum_structure


class CurriculumValidatorTest(unittest.TestCase):
    def test_valid_curriculum(self) -> None:
        result = validate_curriculum_structure(_bundle())
        self.assertEqual(result.errors, [])

    def test_duplicate_ids(self) -> None:
        bundle = _bundle(
            nodes=[
                _node("node_a"),
                _node("node_a"),
            ]
        )
        result = validate_curriculum_structure(bundle)
        self.assertTrue(any("ID duplicato" in error for error in result.errors))

    def test_missing_macro_area(self) -> None:
        bundle = _bundle(modules=[_module("module_a", macro_area_id="missing")])
        result = validate_curriculum_structure(bundle)
        self.assertTrue(any("macroarea inesistente" in error for error in result.errors))

    def test_missing_node_module(self) -> None:
        bundle = _bundle(nodes=[_node("node_a", module_id="missing")])
        result = validate_curriculum_structure(bundle)
        self.assertTrue(any("modulo inesistente" in error for error in result.errors))

    def test_missing_prerequisite_node(self) -> None:
        bundle = _bundle(nodes=[_node("node_a", prerequisite_nodes=["missing"])])
        result = validate_curriculum_structure(bundle)
        self.assertTrue(any("prerequisite_node inesistente" in error for error in result.errors))

    def test_estimated_minutes_out_of_range(self) -> None:
        bundle = _bundle(nodes=[_node("node_a", estimated_minutes=60)])
        result = validate_curriculum_structure(bundle)
        self.assertTrue(any("estimated_minutes fuori range" in error for error in result.errors))


def _bundle(
    modules: list[CurriculumModule] | None = None,
    nodes: list[CurriculumLearningNode] | None = None,
) -> CurriculumBundle:
    spec = CurriculumSpec(
        id="curriculum_test",
        subject="Matematica",
        start_level="base",
        target_level="intermedio",
        minimum_macro_areas=1,
        minimum_modules_per_macro_area=1,
        minimum_nodes_per_module=1,
    )
    macro_areas = [
        MacroArea(
            id="macro_a",
            curriculum_id=spec.id,
            title="Macro",
            purpose="Scopo",
            order_index=0,
        )
    ]
    actual_modules = modules or [_module("module_a")]
    concepts = [
        Concept(
            id="concept_a",
            curriculum_id=spec.id,
            module_id="module_a",
            name="Concetto",
            difficulty=1,
        )
    ]
    actual_nodes = nodes or [_node("node_a")]
    return CurriculumBundle(
        spec=spec,
        macro_areas=macro_areas,
        modules=actual_modules,
        concepts=concepts,
        learning_nodes=actual_nodes,
    )


def _module(identifier: str, macro_area_id: str = "macro_a") -> CurriculumModule:
    return CurriculumModule(
        id=identifier,
        curriculum_id="curriculum_test",
        macro_area_id=macro_area_id,
        title="Modulo",
        purpose="Scopo",
        order_index=0,
        expected_node_count=1,
    )


def _node(
    identifier: str,
    module_id: str = "module_a",
    prerequisite_nodes: list[str] | None = None,
    estimated_minutes: int = 10,
) -> CurriculumLearningNode:
    return CurriculumLearningNode(
        id=identifier,
        curriculum_id="curriculum_test",
        module_id=module_id,
        title="Nodo",
        learning_objective="Capire il nodo",
        difficulty=1,
        estimated_minutes=estimated_minutes,
        prerequisite_nodes=prerequisite_nodes or [],
    )


if __name__ == "__main__":
    unittest.main()
