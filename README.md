# Via dell'Immortale

Via dell'Immortale e una app Flutter idle/progressiva per trasformare lo studio
in un percorso di coltivazione. Il giocatore completa quest di apprendimento,
legge contenuti brevi, risponde a controlli di comprensione e avanza lungo tre
Vie tematiche.

## Dati del progetto

- Nome package Flutter: `immortal_idle`
- Nome app: `Via dell'Immortale`
- Versione app: `1.0.0+1`
- SDK Dart: `^3.12.0`
- Frontend: Flutter Material 3
- Salvataggio locale: `shared_preferences`
- Backend locale: FastAPI
- Tool editoriale locale: Streamlit + SQLite
- Provider AI supportati: `mock`, `llama` tramite Ollama, `openai`

## Vie di coltivazione

L'app organizza i contenuti in tre percorsi:

- `knowledge`: Via del Sapere, per studio strutturato e apprendimento teorico.
- `world`: Via del Mondo, per cultura generale, storia, arte e civilta.
- `self`: Via del Se, per crescita interiore, disciplina e riflessione.

I contenuti visibili dall'app sono caricati dagli asset JSON in:

```text
assets/data/catalog.json
assets/data/learning_nodes.json
assets/data/lessons.json
```

Il backend editoriale mantiene una copia di lavoro in:

```text
backend/data/catalog.json
backend/data/learning_nodes.json
backend/data/lessons.json
```

## Come funziona

Il client Flutter mostra la progressione idle, le tecniche, le quest e l'albero
di apprendimento. Quando serve generare o correggere contenuto AI-assisted,
chiama il backend locale sugli endpoint:

```text
GET  /health
POST /ai/generate-learning-content
POST /ai/check-answer
```

Se il backend non risponde, il client usa fallback mock locali per mantenere
l'esperienza utilizzabile durante lo sviluppo.

## Avvio app Flutter

Installa le dipendenze:

```bash
flutter pub get
```

Avvia l'app:

```bash
flutter run
```

Per puntare a un backend diverso da quello di default:

```bash
flutter run --dart-define=AI_BACKEND_BASE_URL=http://localhost:8000
```

Nota Android: il client usa un indirizzo LAN fisso per device fisico Android
quando `AI_BACKEND_BASE_URL` non e impostato. Per emulatori o reti diverse,
usa sempre il `--dart-define`.

## Avvio backend

```bash
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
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

## Configurazione AI

Il file `backend/.env.example` contiene i valori di esempio:

```env
AI_PROVIDER=mock
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_MODEL=llama3
OPENAI_API_KEY=
OPENAI_MODEL=gpt-4.1-mini
```

Per sviluppo sicuro, il default e `AI_PROVIDER=mock`.

Per Ollama:

```env
AI_PROVIDER=llama
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_MODEL=llama3
```

Per OpenAI, inserire la chiave solo in `backend/.env`:

```env
AI_PROVIDER=openai
OPENAI_API_KEY=...
OPENAI_MODEL=gpt-4.1-mini
```

Il client Flutter non deve contenere chiavi API o segreti.

## Tool editoriale

Il tool editoriale Streamlit genera, valida e salva contenuti didattici. Usa il
database SQLite locale:

```text
backend/data/learning_content.db
```

Avvio:

```bash
cd backend
source .venv/bin/activate
streamlit run editorial_app.py
```

Da li si esportano i JSON poi usati dall'app Flutter.

## Dati e commit

File da tenere versionati:

- codice Flutter, backend e test;
- asset app in `assets/`;
- JSON di contenuto quando rappresentano dati pubblicabili dell'app;
- `.env.example`, per documentare la configurazione senza segreti.

File da non committare:

- `backend/.env` e qualsiasi file con chiavi API;
- virtualenv, build output, cache, log e file IDE locali;
- database SQLite locali se contengono stato di lavoro, job, audit o dati non
  destinati alla distribuzione.

Nota attuale: `backend/data/learning_content.db` e presente nello storico Git.
Non contiene chiavi API rilevate, ma include stato editoriale locale
(`curriculum_generation_jobs` e `curriculum_audits`). Se il database resta uno
strumento di lavoro locale, conviene rimuoverlo dal tracking e ignorare
`backend/data/*.db`, mantenendo nei commit solo gli export JSON.

## Test

Test Flutter:

```bash
flutter test
```

Analisi statica:

```bash
flutter analyze
```

Test backend:

```bash
cd backend
pytest
```
