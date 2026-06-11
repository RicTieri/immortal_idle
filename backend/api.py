from __future__ import annotations

from fastapi import BackgroundTasks, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from answer_checker import check_answer_with_llama
from curriculum_builder import CurriculumBuilder
from curriculum_models import CurriculumGenerateRequest
from curriculum_repository import CurriculumRepository
from editorial.ollama_client import OllamaError
from models import CheckAnswerRequest, CheckAnswerResponse


try:
    from dotenv import load_dotenv
except ModuleNotFoundError:
    load_dotenv = None

if load_dotenv is not None:
    load_dotenv()

app = FastAPI(title="Immortal Idle Learning API", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok", "service": "learning-api"}


@app.post("/api/check-answer", response_model=CheckAnswerResponse)
async def check_answer(request: CheckAnswerRequest) -> CheckAnswerResponse:
    if not request.user_answer.strip():
        raise HTTPException(status_code=400, detail="La risposta utente è vuota.")
    try:
        return check_answer_with_llama(request)
    except OllamaError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@app.post("/admin/curricula/generate")
async def generate_curriculum(
    request: CurriculumGenerateRequest,
    background_tasks: BackgroundTasks,
) -> dict[str, str]:
    repository = CurriculumRepository()
    job = repository.create_job(
        subject=request.subject,
        start_level=request.start_level,
        target_level=request.target_level,
    )
    background_tasks.add_task(_run_curriculum_generation_job, job.id)
    return {"job_id": job.id, "status": job.status}


@app.get("/admin/curricula/jobs/{job_id}")
async def get_curriculum_job(job_id: str) -> dict:
    job = CurriculumRepository().get_job(job_id)
    if job is None:
        raise HTTPException(status_code=404, detail="Job curriculum non trovato.")
    return job.model_dump(mode="json")


@app.get("/admin/curricula")
async def list_curricula() -> list[dict]:
    return CurriculumRepository().list_curricula()


@app.get("/admin/curricula/{curriculum_id}")
async def get_curriculum(curriculum_id: str) -> dict:
    bundle = CurriculumRepository().get_curriculum(curriculum_id)
    if bundle is None:
        raise HTTPException(status_code=404, detail="Curriculum non trovato.")
    return bundle.to_jsonable()


@app.post("/admin/curricula/{curriculum_id}/activate")
async def activate_curriculum(curriculum_id: str) -> dict[str, object]:
    activated = CurriculumRepository().activate_curriculum(curriculum_id)
    if not activated:
        raise HTTPException(status_code=404, detail="Curriculum non trovato.")
    return {"curriculum_id": curriculum_id, "active": True}


def _run_curriculum_generation_job(job_id: str) -> None:
    repository = CurriculumRepository()
    job = repository.get_job(job_id)
    if job is None:
        return
    try:
        CurriculumBuilder(repository=repository).generate_full_curriculum(
            subject=job.subject,
            start_level=job.start_level,
            target_level=job.target_level,
            job_id=job_id,
        )
    except Exception as exc:
        repository.update_job(
            job_id,
            status="failed",
            current_step="failed",
            progress=0,
            error=str(exc),
        )
