from dotenv import load_dotenv
from fastapi import FastAPI

from routes.ai_routes import router as ai_router


load_dotenv()

app = FastAPI(title="Dao Idle Backend", version="0.1.0")
app.include_router(ai_router)


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok", "service": "dao-idle-backend"}
