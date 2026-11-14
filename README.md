# Banana English App

Flutter client for Banana English.

## Architecture (MVP)

```
[เปิดแอป] → GET /api/config/keys → เก็บ groqApiKey ใน memory
     ↓
[STT Hybrid] บันทึกเสียง → Groq Whisper API ตรง
     ↓
[BE] POST /turn { transcript } → GPT → TTS → audioUrl
```

## Quick Start

**Terminal 1 — API** (ต้องมี `GROQ_API_KEY` + `OPENAI_API_KEY` ใน `.env`):
```bash
cd ../banana-english-api
source .venv/bin/activate
uvicorn app.main:app --reload --port 8000
```

**Terminal 2 — Flutter:**
```bash
flutter pub get
flutter run
```

Default API in **debug** (incl. Chrome) is **staging**
(`banana-english-api-staging.up.railway.app`). Release builds use production.

```bash
flutter run -d chrome
```

Point elsewhere when needed:
```bash
# Production
flutter run -d chrome --dart-define=API_BASE_URL=https://banana-english-api-production.up.railway.app

# Local API
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

## Run modes

| Mode | Command |
|------|---------|
| **Staging (debug default)** | `flutter run` / `flutter run -d chrome` |
| **Production** | `--dart-define=API_BASE_URL=https://banana-english-api-production.up.railway.app` or a **release** build |
| **Local API (Chrome / Android emulator)** | `--dart-define=API_BASE_URL=http://localhost:8000` (Chrome) or `http://10.0.2.2:8000` (Android emulator) |
| **Mock (offline)** | `--dart-define=USE_MOCK=true` |
| **Banana Shop (IAP)** | `--dart-define=REVENUECAT_IOS_KEY=appl_xxx --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx` — see [banana-english-api/docs/SHOP_IAP_SETUP.md](../banana-english-api/docs/SHOP_IAP_SETUP.md) |

> **iOS Simulator** always uses production when `localhost` is passed — the simulator cannot reach your Mac at `localhost:8000`.
> Staging Railway must include your Chrome origin in `CORS_ORIGINS` (e.g. `http://localhost:8080`).

## Security note

ส่ง Groq key ให้ client เหมาะแค่ **ระบบปิดเทส** — อย่าใช้ production
