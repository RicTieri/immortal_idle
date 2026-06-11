from __future__ import annotations

import json
import sqlite3
from pathlib import Path
from typing import Iterable

from editorial.models import LearningNode, Lesson


BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR.parent / "data"
DB_PATH = DATA_DIR / "learning_content.db"


def get_connection(db_path: Path = DB_PATH) -> sqlite3.Connection:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    connection = sqlite3.connect(db_path)
    connection.row_factory = sqlite3.Row
    return connection


def init_db(db_path: Path = DB_PATH) -> None:
    with get_connection(db_path) as connection:
        connection.executescript(
            """
            CREATE TABLE IF NOT EXISTS learning_nodes (
                id TEXT PRIMARY KEY,
                path_id TEXT NOT NULL DEFAULT 'sapere',
                subject_id TEXT NOT NULL,
                area_id TEXT NOT NULL,
                module_id TEXT NOT NULL,
                title TEXT NOT NULL,
                short_description TEXT NOT NULL,
                learning_objective TEXT NOT NULL,
                difficulty INTEGER NOT NULL,
                estimated_minutes INTEGER NOT NULL,
                node_type TEXT NOT NULL,
                tags_json TEXT NOT NULL DEFAULT '[]',
                reward_type TEXT,
                reward_amount INTEGER,
                created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
            );

            CREATE TABLE IF NOT EXISTS node_prerequisites (
                node_id TEXT NOT NULL,
                prerequisite_id TEXT NOT NULL,
                PRIMARY KEY (node_id, prerequisite_id),
                FOREIGN KEY (node_id) REFERENCES learning_nodes(id)
                    ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS lessons (
                node_id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                intro TEXT NOT NULL,
                core_explanation TEXT NOT NULL,
                formula TEXT,
                example TEXT NOT NULL,
                summary TEXT NOT NULL,
                key_concepts_json TEXT NOT NULL DEFAULT '[]',
                reflection_question TEXT NOT NULL,
                difficulty INTEGER NOT NULL,
                estimated_minutes INTEGER NOT NULL,
                created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (node_id) REFERENCES learning_nodes(id)
                    ON DELETE CASCADE
            );
            """
        )
        _migrate_learning_nodes(connection)


def upsert_nodes(nodes: Iterable[LearningNode], db_path: Path = DB_PATH) -> int:
    init_db(db_path)
    count = 0
    with get_connection(db_path) as connection:
        for node in nodes:
            reward_type = node.reward_type or _reward_type_for_path(node.path_id)
            reward_amount = node.reward_amount or node.difficulty * 10
            connection.execute(
                """
                INSERT INTO learning_nodes (
                    id, path_id, subject_id, area_id, module_id, title,
                    short_description, learning_objective, difficulty,
                    estimated_minutes, node_type, tags_json, reward_type,
                    reward_amount, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
                ON CONFLICT(id) DO UPDATE SET
                    path_id = excluded.path_id,
                    subject_id = excluded.subject_id,
                    area_id = excluded.area_id,
                    module_id = excluded.module_id,
                    title = excluded.title,
                    short_description = excluded.short_description,
                    learning_objective = excluded.learning_objective,
                    difficulty = excluded.difficulty,
                    estimated_minutes = excluded.estimated_minutes,
                    node_type = excluded.node_type,
                    tags_json = excluded.tags_json,
                    reward_type = excluded.reward_type,
                    reward_amount = excluded.reward_amount,
                    updated_at = CURRENT_TIMESTAMP
                """,
                (
                    node.id,
                    node.path_id,
                    node.subject_id,
                    node.area_id,
                    node.module_id,
                    node.title,
                    node.short_description,
                    node.learning_objective,
                    node.difficulty,
                    node.estimated_minutes,
                    node.node_type,
                    json.dumps(node.tags, ensure_ascii=False),
                    reward_type,
                    reward_amount,
                ),
            )
            connection.execute(
                "DELETE FROM node_prerequisites WHERE node_id = ?",
                (node.id,),
            )
            connection.executemany(
                """
                INSERT OR IGNORE INTO node_prerequisites
                    (node_id, prerequisite_id)
                VALUES (?, ?)
                """,
                [(node.id, prerequisite_id) for prerequisite_id in node.prerequisites],
            )
            count += 1
    return count


def upsert_lessons(lessons: Iterable[Lesson], db_path: Path = DB_PATH) -> int:
    init_db(db_path)
    count = 0
    with get_connection(db_path) as connection:
        for lesson in lessons:
            connection.execute(
                """
                INSERT INTO lessons (
                    node_id, title, intro, core_explanation, formula,
                    example, summary, key_concepts_json, reflection_question,
                    difficulty, estimated_minutes, updated_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
                ON CONFLICT(node_id) DO UPDATE SET
                    title = excluded.title,
                    intro = excluded.intro,
                    core_explanation = excluded.core_explanation,
                    formula = excluded.formula,
                    example = excluded.example,
                    summary = excluded.summary,
                    key_concepts_json = excluded.key_concepts_json,
                    reflection_question = excluded.reflection_question,
                    difficulty = excluded.difficulty,
                    estimated_minutes = excluded.estimated_minutes,
                    updated_at = CURRENT_TIMESTAMP
                """,
                (
                    lesson.node_id,
                    lesson.title,
                    lesson.intro,
                    lesson.core_explanation,
                    lesson.formula,
                    lesson.example,
                    lesson.summary,
                    json.dumps(lesson.key_concepts, ensure_ascii=False),
                    lesson.reflection_question,
                    lesson.difficulty,
                    lesson.estimated_minutes,
                ),
            )
            count += 1
    return count


def fetch_nodes(db_path: Path = DB_PATH) -> list[LearningNode]:
    init_db(db_path)
    with get_connection(db_path) as connection:
        rows = connection.execute(
            """
            SELECT * FROM learning_nodes
            ORDER BY path_id, subject_id, area_id, module_id, difficulty, id
            """
        ).fetchall()
        prerequisites = _fetch_prerequisites(connection)
    return [
        LearningNode(
            id=row["id"],
            path_id=row["path_id"],
            subject_id=row["subject_id"],
            area_id=row["area_id"],
            module_id=row["module_id"],
            title=row["title"],
            short_description=row["short_description"],
            learning_objective=row["learning_objective"],
            difficulty=row["difficulty"],
            estimated_minutes=row["estimated_minutes"],
            node_type=row["node_type"],
            prerequisites=prerequisites.get(row["id"], []),
            tags=json.loads(row["tags_json"]),
            reward_type=row["reward_type"] or _reward_type_for_path(row["path_id"]),
            reward_amount=row["reward_amount"] or row["difficulty"] * 10,
        )
        for row in rows
    ]


def fetch_lessons(db_path: Path = DB_PATH) -> list[Lesson]:
    init_db(db_path)
    with get_connection(db_path) as connection:
        rows = connection.execute(
            "SELECT * FROM lessons ORDER BY node_id"
        ).fetchall()
    return [
        Lesson(
            node_id=row["node_id"],
            title=row["title"],
            intro=row["intro"],
            core_explanation=row["core_explanation"],
            formula=row["formula"],
            example=row["example"],
            summary=row["summary"],
            key_concepts=json.loads(row["key_concepts_json"]),
            reflection_question=row["reflection_question"],
            difficulty=row["difficulty"],
            estimated_minutes=row["estimated_minutes"],
        )
        for row in rows
    ]


def fetch_node(node_id: str, db_path: Path = DB_PATH) -> LearningNode | None:
    return next((node for node in fetch_nodes(db_path) if node.id == node_id), None)


def get_nodes_without_lessons(
    path_id: str | None = None,
    subject_id: str | None = None,
    area_id: str | None = None,
    module_id: str | None = None,
    db_path: Path = DB_PATH,
) -> list[LearningNode]:
    nodes = fetch_nodes(db_path)
    lesson_node_ids = {lesson.node_id for lesson in fetch_lessons(db_path)}
    return [
        node
        for node in nodes
        if node.id not in lesson_node_ids
        and (path_id is None or node.path_id == path_id)
        and (subject_id is None or node.subject_id == subject_id)
        and (area_id is None or node.area_id == area_id)
        and (module_id is None or node.module_id == module_id)
    ]


def save_lesson(lesson: Lesson, db_path: Path = DB_PATH) -> int:
    return upsert_lessons([lesson], db_path)


def list_node_ids(db_path: Path = DB_PATH) -> list[str]:
    return [node.id for node in fetch_nodes(db_path)]


def database_counts(db_path: Path = DB_PATH) -> dict[str, int]:
    init_db(db_path)
    with get_connection(db_path) as connection:
        return {
            "learning_nodes": connection.execute(
                "SELECT COUNT(*) FROM learning_nodes"
            ).fetchone()[0],
            "node_prerequisites": connection.execute(
                "SELECT COUNT(*) FROM node_prerequisites"
            ).fetchone()[0],
            "lessons": connection.execute("SELECT COUNT(*) FROM lessons").fetchone()[0],
        }


def _fetch_prerequisites(connection: sqlite3.Connection) -> dict[str, list[str]]:
    rows = connection.execute(
        "SELECT node_id, prerequisite_id FROM node_prerequisites ORDER BY prerequisite_id"
    ).fetchall()
    result: dict[str, list[str]] = {}
    for row in rows:
        result.setdefault(row["node_id"], []).append(row["prerequisite_id"])
    return result


def _migrate_learning_nodes(connection: sqlite3.Connection) -> None:
    columns = {
        row["name"]
        for row in connection.execute("PRAGMA table_info(learning_nodes)").fetchall()
    }
    if "path_id" not in columns:
        connection.execute(
            "ALTER TABLE learning_nodes ADD COLUMN path_id TEXT NOT NULL DEFAULT 'sapere'"
        )
    if "reward_type" not in columns:
        connection.execute("ALTER TABLE learning_nodes ADD COLUMN reward_type TEXT")
    if "reward_amount" not in columns:
        connection.execute("ALTER TABLE learning_nodes ADD COLUMN reward_amount INTEGER")
    connection.execute(
        """
        UPDATE learning_nodes
        SET reward_type = CASE path_id
            WHEN 'mondo' THEN 'shen'
            WHEN 'se' THEN 'essenza'
            ELSE 'xp'
        END
        WHERE reward_type IS NULL OR reward_type = ''
        """
    )
    connection.execute(
        """
        UPDATE learning_nodes
        SET reward_amount = difficulty * 10
        WHERE reward_amount IS NULL OR reward_amount <= 0
        """
    )


def _reward_type_for_path(path_id: str) -> str:
    return {
        "mondo": "shen",
        "world": "shen",
        "se": "essenza",
        "self": "essenza",
    }.get(path_id, "xp")
