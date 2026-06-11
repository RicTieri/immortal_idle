from __future__ import annotations

import json
import sqlite3
import uuid
from datetime import datetime
from pathlib import Path
from typing import Any

from editorial.db import DB_PATH, get_connection

from curriculum_models import (
    Concept,
    CurriculumAudit,
    CurriculumBundle,
    CurriculumGenerationJob,
    CurriculumLearningNode,
    CurriculumModule,
    CurriculumSpec,
    MacroArea,
)


class CurriculumRepository:
    def __init__(self, db_path: Path = DB_PATH) -> None:
        self.db_path = db_path
        init_curriculum_db(db_path)

    def create_job(
        self,
        subject: str,
        start_level: str,
        target_level: str,
    ) -> CurriculumGenerationJob:
        job = CurriculumGenerationJob(
            id=f"job_{uuid.uuid4().hex[:12]}",
            subject=subject,
            start_level=start_level,
            target_level=target_level,
        )
        self.upsert_job(job)
        return job

    def upsert_job(self, job: CurriculumGenerationJob) -> None:
        with get_connection(self.db_path) as connection:
            connection.execute(
                """
                INSERT INTO curriculum_generation_jobs (
                    id, subject, start_level, target_level, status, current_step,
                    progress, error, created_at, updated_at, result_curriculum_id
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(id) DO UPDATE SET
                    status = excluded.status,
                    current_step = excluded.current_step,
                    progress = excluded.progress,
                    error = excluded.error,
                    updated_at = excluded.updated_at,
                    result_curriculum_id = excluded.result_curriculum_id
                """,
                (
                    job.id,
                    job.subject,
                    job.start_level,
                    job.target_level,
                    job.status,
                    job.current_step,
                    job.progress,
                    job.error,
                    job.created_at,
                    job.updated_at,
                    job.result_curriculum_id,
                ),
            )

    def update_job(
        self,
        job_id: str,
        status: str,
        current_step: str,
        progress: int,
        error: str | None = None,
        result_curriculum_id: str | None = None,
    ) -> CurriculumGenerationJob | None:
        job = self.get_job(job_id)
        if job is None:
            return None
        updated = job.model_copy(
            update={
                "status": status,
                "current_step": current_step,
                "progress": progress,
                "error": error,
                "updated_at": datetime.utcnow().isoformat(),
                "result_curriculum_id": result_curriculum_id
                if result_curriculum_id is not None
                else job.result_curriculum_id,
            }
        )
        self.upsert_job(updated)
        return updated

    def get_job(self, job_id: str) -> CurriculumGenerationJob | None:
        with get_connection(self.db_path) as connection:
            row = connection.execute(
                "SELECT * FROM curriculum_generation_jobs WHERE id = ?",
                (job_id,),
            ).fetchone()
        return CurriculumGenerationJob(**dict(row)) if row else None

    def list_jobs(self, limit: int = 50) -> list[CurriculumGenerationJob]:
        with get_connection(self.db_path) as connection:
            rows = connection.execute(
                """
                SELECT * FROM curriculum_generation_jobs
                ORDER BY created_at DESC
                LIMIT ?
                """,
                (limit,),
            ).fetchall()
        return [CurriculumGenerationJob(**dict(row)) for row in rows]

    def save_curriculum(self, bundle: CurriculumBundle, status: str = "draft") -> None:
        with get_connection(self.db_path) as connection:
            _save_curriculum(connection, bundle, status)

    def get_curriculum(self, curriculum_id: str) -> CurriculumBundle | None:
        with get_connection(self.db_path) as connection:
            row = connection.execute(
                "SELECT * FROM curriculum_specs WHERE id = ?",
                (curriculum_id,),
            ).fetchone()
            if row is None:
                return None
            macro_rows = connection.execute(
                "SELECT * FROM curriculum_macro_areas WHERE curriculum_id = ? ORDER BY order_index",
                (curriculum_id,),
            ).fetchall()
            module_rows = connection.execute(
                "SELECT * FROM curriculum_modules WHERE curriculum_id = ? ORDER BY macro_area_id, order_index",
                (curriculum_id,),
            ).fetchall()
            concept_rows = connection.execute(
                "SELECT * FROM curriculum_concepts WHERE curriculum_id = ? ORDER BY module_id, difficulty, id",
                (curriculum_id,),
            ).fetchall()
            node_rows = connection.execute(
                "SELECT * FROM curriculum_learning_nodes WHERE curriculum_id = ? ORDER BY module_id, difficulty, id",
                (curriculum_id,),
            ).fetchall()
            audit_row = connection.execute(
                "SELECT * FROM curriculum_audits WHERE curriculum_id = ?",
                (curriculum_id,),
            ).fetchone()
        return CurriculumBundle(
            spec=CurriculumSpec(**_row_to_spec(row)),
            macro_areas=[MacroArea(**_row_to_macro_area(item)) for item in macro_rows],
            modules=[CurriculumModule(**_row_to_module(item)) for item in module_rows],
            concepts=[Concept(**_row_to_concept(item)) for item in concept_rows],
            learning_nodes=[
                CurriculumLearningNode(**_row_to_node(item)) for item in node_rows
            ],
            audit=CurriculumAudit(**_row_to_audit(audit_row)) if audit_row else None,
            status=row["status"],
        )

    def list_curricula(self) -> list[dict[str, Any]]:
        with get_connection(self.db_path) as connection:
            rows = connection.execute(
                """
                SELECT s.id, s.subject, s.start_level, s.target_level, s.status,
                       s.created_at, s.updated_at,
                       (SELECT COUNT(*) FROM curriculum_macro_areas m WHERE m.curriculum_id = s.id) AS macro_areas,
                       (SELECT COUNT(*) FROM curriculum_modules m WHERE m.curriculum_id = s.id) AS modules,
                       (SELECT COUNT(*) FROM curriculum_learning_nodes n WHERE n.curriculum_id = s.id) AS learning_nodes,
                       a.overall_score AS audit_score,
                       a.is_acceptable AS is_acceptable
                FROM curriculum_specs s
                LEFT JOIN curriculum_audits a ON a.curriculum_id = s.id
                ORDER BY s.created_at DESC
                """
            ).fetchall()
        return [dict(row) for row in rows]

    def activate_curriculum(self, curriculum_id: str) -> bool:
        with get_connection(self.db_path) as connection:
            row = connection.execute(
                "SELECT id FROM curriculum_specs WHERE id = ?",
                (curriculum_id,),
            ).fetchone()
            if row is None:
                return False
            connection.execute("UPDATE curriculum_specs SET status = 'stored'")
            connection.execute(
                "UPDATE curriculum_specs SET status = 'active', updated_at = CURRENT_TIMESTAMP WHERE id = ?",
                (curriculum_id,),
            )
            connection.execute(
                """
                INSERT INTO active_curriculum (id, curriculum_id, updated_at)
                VALUES ('default', ?, CURRENT_TIMESTAMP)
                ON CONFLICT(id) DO UPDATE SET
                    curriculum_id = excluded.curriculum_id,
                    updated_at = CURRENT_TIMESTAMP
                """,
                (curriculum_id,),
            )
        return True

    def get_next_available_nodes(
        self,
        curriculum_id: str,
        completed_node_ids: set[str] | None = None,
        limit: int = 10,
    ) -> list[CurriculumLearningNode]:
        completed = completed_node_ids or set()
        bundle = self.get_curriculum(curriculum_id)
        if bundle is None:
            return []
        return [
            node
            for node in bundle.learning_nodes
            if node.id not in completed
            and all(prerequisite in completed for prerequisite in node.prerequisite_nodes)
        ][:limit]


def init_curriculum_db(db_path: Path = DB_PATH) -> None:
    with get_connection(db_path) as connection:
        connection.executescript(
            """
            CREATE TABLE IF NOT EXISTS curriculum_specs (
                id TEXT PRIMARY KEY,
                subject TEXT NOT NULL,
                start_level TEXT NOT NULL,
                target_level TEXT NOT NULL,
                language TEXT NOT NULL,
                curriculum_style TEXT NOT NULL,
                depth TEXT NOT NULL,
                lesson_duration_minutes INTEGER NOT NULL,
                minimum_macro_areas INTEGER NOT NULL,
                minimum_modules_per_macro_area INTEGER NOT NULL,
                minimum_nodes_per_module INTEGER NOT NULL,
                goals_json TEXT NOT NULL,
                completion_criteria_json TEXT NOT NULL,
                validation_rules_json TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'draft',
                created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
            );

            CREATE TABLE IF NOT EXISTS curriculum_macro_areas (
                id TEXT PRIMARY KEY,
                curriculum_id TEXT NOT NULL,
                title TEXT NOT NULL,
                purpose TEXT NOT NULL,
                order_index INTEGER NOT NULL,
                academic_role TEXT NOT NULL,
                expected_depth TEXT NOT NULL,
                prerequisite_macro_areas_json TEXT NOT NULL,
                FOREIGN KEY (curriculum_id) REFERENCES curriculum_specs(id)
                    ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS curriculum_modules (
                id TEXT PRIMARY KEY,
                curriculum_id TEXT NOT NULL,
                macro_area_id TEXT NOT NULL,
                title TEXT NOT NULL,
                purpose TEXT NOT NULL,
                order_index INTEGER NOT NULL,
                entry_requirements_json TEXT NOT NULL,
                exit_competencies_json TEXT NOT NULL,
                expected_node_count INTEGER NOT NULL,
                difficulty_range_json TEXT NOT NULL,
                academic_depth TEXT NOT NULL,
                FOREIGN KEY (curriculum_id) REFERENCES curriculum_specs(id)
                    ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS curriculum_concepts (
                id TEXT PRIMARY KEY,
                curriculum_id TEXT NOT NULL,
                module_id TEXT NOT NULL,
                name TEXT NOT NULL,
                scope TEXT NOT NULL,
                importance TEXT NOT NULL,
                difficulty INTEGER NOT NULL,
                requires_json TEXT NOT NULL,
                enables_json TEXT NOT NULL,
                misconceptions_json TEXT NOT NULL,
                FOREIGN KEY (curriculum_id) REFERENCES curriculum_specs(id)
                    ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS curriculum_learning_nodes (
                id TEXT PRIMARY KEY,
                curriculum_id TEXT NOT NULL,
                module_id TEXT NOT NULL,
                title TEXT NOT NULL,
                learning_objective TEXT NOT NULL,
                covered_concepts_json TEXT NOT NULL,
                prerequisite_nodes_json TEXT NOT NULL,
                difficulty INTEGER NOT NULL,
                estimated_minutes INTEGER NOT NULL,
                bloom_level TEXT NOT NULL,
                academic_depth TEXT NOT NULL,
                completion_criteria_json TEXT NOT NULL,
                common_misconceptions_json TEXT NOT NULL,
                suggested_question_type TEXT NOT NULL,
                status TEXT NOT NULL,
                FOREIGN KEY (curriculum_id) REFERENCES curriculum_specs(id)
                    ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS curriculum_audits (
                curriculum_id TEXT PRIMARY KEY,
                overall_score REAL NOT NULL,
                is_acceptable INTEGER NOT NULL,
                missing_areas_json TEXT NOT NULL,
                weak_modules_json TEXT NOT NULL,
                duplicate_nodes_json TEXT NOT NULL,
                orphan_nodes_json TEXT NOT NULL,
                prerequisite_issues_json TEXT NOT NULL,
                granularity_issues_json TEXT NOT NULL,
                recommended_new_nodes_json TEXT NOT NULL,
                final_notes TEXT NOT NULL,
                FOREIGN KEY (curriculum_id) REFERENCES curriculum_specs(id)
                    ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS curriculum_generation_jobs (
                id TEXT PRIMARY KEY,
                subject TEXT NOT NULL,
                start_level TEXT NOT NULL,
                target_level TEXT NOT NULL,
                status TEXT NOT NULL,
                current_step TEXT NOT NULL,
                progress INTEGER NOT NULL,
                error TEXT,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                result_curriculum_id TEXT
            );

            CREATE TABLE IF NOT EXISTS active_curriculum (
                id TEXT PRIMARY KEY,
                curriculum_id TEXT NOT NULL,
                updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
            );
            """
        )


def _save_curriculum(
    connection: sqlite3.Connection,
    bundle: CurriculumBundle,
    status: str,
) -> None:
    spec = bundle.spec
    connection.execute(
        """
        INSERT INTO curriculum_specs (
            id, subject, start_level, target_level, language, curriculum_style,
            depth, lesson_duration_minutes, minimum_macro_areas,
            minimum_modules_per_macro_area, minimum_nodes_per_module, goals_json,
            completion_criteria_json, validation_rules_json, status, updated_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
        ON CONFLICT(id) DO UPDATE SET
            subject = excluded.subject,
            start_level = excluded.start_level,
            target_level = excluded.target_level,
            language = excluded.language,
            curriculum_style = excluded.curriculum_style,
            depth = excluded.depth,
            lesson_duration_minutes = excluded.lesson_duration_minutes,
            minimum_macro_areas = excluded.minimum_macro_areas,
            minimum_modules_per_macro_area = excluded.minimum_modules_per_macro_area,
            minimum_nodes_per_module = excluded.minimum_nodes_per_module,
            goals_json = excluded.goals_json,
            completion_criteria_json = excluded.completion_criteria_json,
            validation_rules_json = excluded.validation_rules_json,
            status = excluded.status,
            updated_at = CURRENT_TIMESTAMP
        """,
        (
            spec.id,
            spec.subject,
            spec.start_level,
            spec.target_level,
            spec.language,
            spec.curriculum_style,
            spec.depth,
            spec.lesson_duration_minutes,
            spec.minimum_macro_areas,
            spec.minimum_modules_per_macro_area,
            spec.minimum_nodes_per_module,
            _json(spec.goals),
            _json(spec.completion_criteria),
            _json(spec.validation_rules),
            status,
        ),
    )
    for table in (
        "curriculum_macro_areas",
        "curriculum_modules",
        "curriculum_concepts",
        "curriculum_learning_nodes",
        "curriculum_audits",
    ):
        connection.execute(f"DELETE FROM {table} WHERE curriculum_id = ?", (spec.id,))
    connection.executemany(
        """
        INSERT INTO curriculum_macro_areas (
            id, curriculum_id, title, purpose, order_index, academic_role,
            expected_depth, prerequisite_macro_areas_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """,
        [
            (
                item.id,
                item.curriculum_id,
                item.title,
                item.purpose,
                item.order_index,
                item.academic_role,
                item.expected_depth,
                _json(item.prerequisite_macro_areas),
            )
            for item in bundle.macro_areas
        ],
    )
    connection.executemany(
        """
        INSERT INTO curriculum_modules (
            id, curriculum_id, macro_area_id, title, purpose, order_index,
            entry_requirements_json, exit_competencies_json, expected_node_count,
            difficulty_range_json, academic_depth
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        [
            (
                item.id,
                item.curriculum_id,
                item.macro_area_id,
                item.title,
                item.purpose,
                item.order_index,
                _json(item.entry_requirements),
                _json(item.exit_competencies),
                item.expected_node_count,
                _json(item.difficulty_range),
                item.academic_depth,
            )
            for item in bundle.modules
        ],
    )
    connection.executemany(
        """
        INSERT INTO curriculum_concepts (
            id, curriculum_id, module_id, name, scope, importance, difficulty,
            requires_json, enables_json, misconceptions_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        [
            (
                item.id,
                item.curriculum_id,
                item.module_id,
                item.name,
                item.scope,
                item.importance,
                item.difficulty,
                _json(item.requires),
                _json(item.enables),
                _json(item.misconceptions),
            )
            for item in bundle.concepts
        ],
    )
    connection.executemany(
        """
        INSERT INTO curriculum_learning_nodes (
            id, curriculum_id, module_id, title, learning_objective,
            covered_concepts_json, prerequisite_nodes_json, difficulty,
            estimated_minutes, bloom_level, academic_depth,
            completion_criteria_json, common_misconceptions_json,
            suggested_question_type, status
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        [
            (
                item.id,
                item.curriculum_id,
                item.module_id,
                item.title,
                item.learning_objective,
                _json(item.covered_concepts),
                _json(item.prerequisite_nodes),
                item.difficulty,
                item.estimated_minutes,
                item.bloom_level,
                item.academic_depth,
                _json(item.completion_criteria),
                _json(item.common_misconceptions),
                item.suggested_question_type,
                item.status,
            )
            for item in bundle.learning_nodes
        ],
    )
    if bundle.audit is not None:
        audit = bundle.audit
        connection.execute(
            """
            INSERT INTO curriculum_audits (
                curriculum_id, overall_score, is_acceptable, missing_areas_json,
                weak_modules_json, duplicate_nodes_json, orphan_nodes_json,
                prerequisite_issues_json, granularity_issues_json,
                recommended_new_nodes_json, final_notes
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                audit.curriculum_id,
                audit.overall_score,
                int(audit.is_acceptable),
                _json(audit.missing_areas),
                _json(audit.weak_modules),
                _json(audit.duplicate_nodes),
                _json(audit.orphan_nodes),
                _json(audit.prerequisite_issues),
                _json(audit.granularity_issues),
                _json(audit.recommended_new_nodes),
                audit.final_notes,
            ),
        )


def _row_to_spec(row: sqlite3.Row) -> dict[str, Any]:
    data = dict(row)
    data["goals"] = json.loads(data.pop("goals_json"))
    data["completion_criteria"] = json.loads(data.pop("completion_criteria_json"))
    data["validation_rules"] = json.loads(data.pop("validation_rules_json"))
    data.pop("created_at", None)
    data.pop("updated_at", None)
    data.pop("status", None)
    return data


def _row_to_macro_area(row: sqlite3.Row) -> dict[str, Any]:
    data = dict(row)
    data["prerequisite_macro_areas"] = json.loads(
        data.pop("prerequisite_macro_areas_json")
    )
    return data


def _row_to_module(row: sqlite3.Row) -> dict[str, Any]:
    data = dict(row)
    data["entry_requirements"] = json.loads(data.pop("entry_requirements_json"))
    data["exit_competencies"] = json.loads(data.pop("exit_competencies_json"))
    data["difficulty_range"] = json.loads(data.pop("difficulty_range_json"))
    return data


def _row_to_concept(row: sqlite3.Row) -> dict[str, Any]:
    data = dict(row)
    data["requires"] = json.loads(data.pop("requires_json"))
    data["enables"] = json.loads(data.pop("enables_json"))
    data["misconceptions"] = json.loads(data.pop("misconceptions_json"))
    return data


def _row_to_node(row: sqlite3.Row) -> dict[str, Any]:
    data = dict(row)
    data["covered_concepts"] = json.loads(data.pop("covered_concepts_json"))
    data["prerequisite_nodes"] = json.loads(data.pop("prerequisite_nodes_json"))
    data["completion_criteria"] = json.loads(data.pop("completion_criteria_json"))
    data["common_misconceptions"] = json.loads(
        data.pop("common_misconceptions_json")
    )
    return data


def _row_to_audit(row: sqlite3.Row) -> dict[str, Any]:
    data = dict(row)
    data["is_acceptable"] = bool(data["is_acceptable"])
    for key in (
        "missing_areas",
        "weak_modules",
        "duplicate_nodes",
        "orphan_nodes",
        "prerequisite_issues",
        "granularity_issues",
        "recommended_new_nodes",
    ):
        data[key] = json.loads(data.pop(f"{key}_json"))
    return data


def _json(value: Any) -> str:
    return json.dumps(value, ensure_ascii=False)
