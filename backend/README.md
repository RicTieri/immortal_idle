# Via dell'Immortale Backend

Backend locale per Via dell'Immortale.

- FastAPI serve il client Flutter per pratiche di comprensione AI-assisted.
- Streamlit fornisce un tool editoriale locale per learning nodes, lezioni,
  SQLite ed export JSON.

## Setup

```bash
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

`backend/.env` e ignorato da git. Non inserire chiavi nel client Flutter.

## Avvio

API Flutter:

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Test rapido:

```bash
curl http://localhost:8000/health
```

Risposta attesa:

```json
{"status":"ok","service":"dao-idle-backend"}
```

## Provider mock

Default sicuro:

```env
AI_PROVIDER=mock
```

Funziona senza AI esterna ed e pensato per sviluppo Flutter.

## Provider Llama/Ollama

Installa e avvia Ollama, poi configura:

```env
AI_PROVIDER=llama
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_MODEL=llama3
```

Se Ollama non risponde o produce JSON non valido, il backend usa il fallback mock.

## Provider OpenAI futuro

```env
AI_PROVIDER=openai
OPENAI_API_KEY=...
OPENAI_MODEL=gpt-4.1-mini
```

La chiave resta solo nel backend. Flutter non deve chiamare OpenAI o altri provider cloud direttamente.

## Endpoint

- `GET /health`
- `POST /ai/generate-learning-content`
- `POST /ai/check-answer`

I payload sono definiti in `backend/ai/schemas.py`.

## Tool editoriale Streamlit

Il tool editoriale usa Ollama/Qwen3, valida con Pydantic, salva in SQLite ed
esporta JSON per asset Flutter.

Avvio:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
ollama pull qwen3:8b
streamlit run editorial_app.py
```

Ollama deve rispondere su:

```text
http://localhost:11434/api/generate
```

Database:

```text
backend/data/learning_content.db
```

Export:

```text
backend/data/learning_nodes.json
backend/data/lessons.json
```

Nota per l'app Flutter: `path_id` dei learning nodes usa il catalogo editoriale
(`sapere`, `mondo`, `se`). L'app li mappa sulle Vie interne
(`knowledge`, `world`, `self`); i nodi esportati diventano le quest disponibili.

Il tool editoriale e pensato solo per uso locale, non come server pubblico.
