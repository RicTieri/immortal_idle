from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from curriculum_builder import CurriculumBuilder
from curriculum_repository import CurriculumRepository


class _MockClient:
    def __init__(self) -> None:
        self.responses = [
            {
                "spec": {
                    "id": "curriculum_mock",
                    "subject": "Matematica",
                    "start_level": "base",
                    "target_level": "intermedio",
                    "language": "it",
                    "curriculum_style": "accademico",
                    "depth": "esteso",
                    "lesson_duration_minutes": 10,
                    "minimum_macro_areas": 1,
                    "minimum_modules_per_macro_area": 1,
                    "minimum_nodes_per_module": 1,
                    "goals": ["Capire"],
                    "completion_criteria": ["Completare i nodi"],
                    "validation_rules": ["Nodi atomici"],
                }
            },
            {
                "macro_areas": [
                    {
                        "id": "macro_a",
                        "curriculum_id": "curriculum_mock",
                        "title": "Fondamenti",
                        "purpose": "Costruire basi",
                        "order_index": 0,
                        "academic_role": "base",
                        "expected_depth": "intro",
                        "prerequisite_macro_areas": [],
                    }
                ]
            },
            {
                "modules": [
                    {
                        "id": "module_a",
                        "curriculum_id": "curriculum_mock",
                        "macro_area_id": "macro_a",
                        "title": "Modulo",
                        "purpose": "Scopo",
                        "order_index": 0,
                        "entry_requirements": [],
                        "exit_competencies": ["Competenza"],
                        "expected_node_count": 1,
                        "difficulty_range": [1, 2],
                        "academic_depth": "base",
                    }
                ]
            },
            {
                "concepts": [
                    {
                        "id": "concept_a",
                        "curriculum_id": "curriculum_mock",
                        "module_id": "module_a",
                        "name": "Concetto",
                        "scope": "core",
                        "importance": "core",
                        "difficulty": 1,
                        "requires": [],
                        "enables": [],
                        "misconceptions": [],
                    }
                ]
            },
            {
                "learning_nodes": [
                    {
                        "id": "node_a",
                        "curriculum_id": "curriculum_mock",
                        "module_id": "module_a",
                        "title": "Nodo",
                        "learning_objective": "Capire il concetto",
                        "covered_concepts": ["concept_a"],
                        "prerequisite_nodes": [],
                        "difficulty": 1,
                        "estimated_minutes": 10,
                        "bloom_level": "understand",
                        "academic_depth": "base",
                        "completion_criteria": ["Rispondere"],
                        "common_misconceptions": [],
                        "suggested_question_type": "reflection",
                        "status": "draft",
                    }
                ]
            },
            {
                "audit": {
                    "curriculum_id": "curriculum_mock",
                    "overall_score": 0.9,
                    "is_acceptable": True,
                    "missing_areas": [],
                    "weak_modules": [],
                    "duplicate_nodes": [],
                    "orphan_nodes": [],
                    "prerequisite_issues": [],
                    "granularity_issues": [],
                    "recommended_new_nodes": [],
                    "final_notes": "OK",
                }
            },
        ]

    def generate_json(self, prompt: str, temperature: float = 0.2, attempts: int = 3):
        return self.responses.pop(0)


class CurriculumBuilderTest(unittest.TestCase):
    def test_generate_full_curriculum_with_mock_llama(self) -> None:
        with tempfile.TemporaryDirectory() as tmpdir:
            repository = CurriculumRepository(Path(tmpdir) / "curriculum.db")
            builder = CurriculumBuilder(client=_MockClient(), repository=repository)
            bundle = builder.generate_full_curriculum(
                "Matematica",
                "base",
                "intermedio",
            )

            self.assertEqual(bundle.spec.id, "curriculum_mock")
            self.assertEqual(len(bundle.macro_areas), 1)
            self.assertEqual(len(bundle.modules), 1)
            self.assertEqual(len(bundle.concepts), 1)
            self.assertEqual(len(bundle.learning_nodes), 1)
            self.assertIsNotNone(bundle.audit)
            self.assertEqual(
                repository.get_curriculum("curriculum_mock").spec.id,
                "curriculum_mock",
            )

    def test_audit_accepts_descriptive_llama_payload(self) -> None:
        class AuditClient:
            def generate_json(
                self,
                prompt: str,
                temperature: float = 0.2,
                attempts: int = 3,
            ):
                return {
                    "audit": {
                        "completezza": "incompleta in alcuni passaggi",
                        "progressione": "coerente",
                        "curriculum_id": "curriculum_mock",
                    }
                }

        with tempfile.TemporaryDirectory() as tmpdir:
            repository = CurriculumRepository(Path(tmpdir) / "curriculum.db")
            builder = CurriculumBuilder(client=AuditClient(), repository=repository)
            bundle = _minimal_bundle()
            audit = builder.audit_curriculum(bundle)

            self.assertEqual(audit.curriculum_id, "curriculum_mock")
            self.assertGreaterEqual(audit.overall_score, 0)
            self.assertLessEqual(audit.overall_score, 1)
            self.assertIsInstance(audit.is_acceptable, bool)
            self.assertTrue(audit.missing_areas)


if __name__ == "__main__":
    unittest.main()


def _minimal_bundle():
    from curriculum_models import (
        Concept,
        CurriculumBundle,
        CurriculumLearningNode,
        CurriculumModule,
        CurriculumSpec,
        MacroArea,
    )

    spec = CurriculumSpec(
        id="curriculum_mock",
        subject="Matematica",
        start_level="base",
        target_level="intermedio",
        minimum_macro_areas=1,
        minimum_modules_per_macro_area=1,
        minimum_nodes_per_module=1,
    )
    return CurriculumBundle(
        spec=spec,
        macro_areas=[
            MacroArea(
                id="macro_a",
                curriculum_id=spec.id,
                title="Fondamenti",
                purpose="Scopo",
                order_index=0,
            )
        ],
        modules=[
            CurriculumModule(
                id="module_a",
                curriculum_id=spec.id,
                macro_area_id="macro_a",
                title="Modulo",
                purpose="Scopo",
                order_index=0,
                expected_node_count=1,
            )
        ],
        concepts=[
            Concept(
                id="concept_a",
                curriculum_id=spec.id,
                module_id="module_a",
                name="Concetto",
                difficulty=1,
            )
        ],
        learning_nodes=[
            CurriculumLearningNode(
                id="node_a",
                curriculum_id=spec.id,
                module_id="module_a",
                title="Nodo",
                learning_objective="Capire il concetto",
                difficulty=1,
                estimated_minutes=10,
            )
        ],
    )
