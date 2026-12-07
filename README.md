# Trueqer

Trueqer is a peer-to-peer skill swap platform designed for exchanging knowledge and practical skills directly without monetary transactions.

---

## Mobile Application Download (Android)

The latest Android release APK is built automatically on every push to `main` and published under GitHub Releases:

- **Download APK (Latest Release):** [trueqer-android.apk](https://github.com/Mosquito-Soft/trueqer/releases/latest/download/trueqer-android.apk)
- **All Releases:** [GitHub Releases](https://github.com/Mosquito-Soft/trueqer/releases)

Minimum supported version: Android 10+. To install from the APK directly, enable installation from unknown sources on your device when prompted.

---

## Architecture & Monorepo Structure

Trueqer follows a strict separation of concerns and the "Dumb Client" principle: all state transitions, geospatial privacy truncation, and ACID persistence are enforced by the API Gateway.

```
trueqer/
├── mobile/                   # Flutter client application (Android / iOS)
├── functions/                # Node.js + TypeScript Express API Gateway
├── database/                 # MySQL 8.0 DDL schema and seed data
├── docs/                     # OpenAPI 3.0.3 contract and architecture docs
├── .github/workflows/        # CI/CD pipelines (GHCR backend image & Android APK)
├── Dockerfile                # Multi-stage backend image (dev & production runner)
├── docker-compose.yml        # Local development stack (MySQL + hot-reload API)
└── docker-compose.prod.yml   # Production stack (GHCR image + MySQL 8.0)
```

---

## Production Infrastructure & Endpoints

- **Production API Gateway:** `https://api.trueqer.com` (routed via Cloudflare Tunnel to the containerized API Gateway)
- **Health Check:** `GET https://api.trueqer.com/health`
- **Container Image:** `ghcr.io/mosquito-soft/trueqer-api:latest`

---

## Local Development

### Prerequisites

- Node.js 22+
- Docker & Docker Compose (for local MySQL + API Gateway)
- Flutter SDK (`>=3.44.0`) / Dart (`^3.13.5`) for mobile builds

### 1. Run Backend + MySQL Locally

```bash
docker compose up --build -d
```

The API Gateway listens on `http://127.0.0.1:5001` (or `http://10.0.2.2:5001` from the Android emulator).

### 2. Run Without Docker (API Only or OpenAPI Mock)

```bash
npm ci
npm run typecheck
npm run build
npm run validate:openapi
```

To run the Prism mock server from the OpenAPI contract:

```bash
npm run mock:api
```

### 3. Run Mobile App

```bash
cd mobile
flutter pub get
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5001
```

Release builds default to `https://api.trueqer.com`.

---

## CI/CD Pipelines

- **Backend GHCR (`.github/workflows/backend-ghcr.yml`):** On every push to `main` touching backend files, runs typecheck, TypeScript build, and OpenAPI lint, then builds and pushes `ghcr.io/mosquito-soft/trueqer-api:latest` and `sha-<commit>`.
- **Android APK Release (`.github/workflows/android-release.yml`):** On every push to `main` touching `mobile/` (or manual dispatch), runs `flutter analyze`, `flutter test`, builds `app-release.apk`, and publishes `trueqer-android.apk` to the latest GitHub Release.
- **Backend CI (`.github/workflows/backend-ci.yml`):** Validates pull requests targeting `main` or `dev`.

---

## Documentation

| Document | Description |
| :--- | :--- |
| [OpenAPI 3.0.3 Contract](./docs/api/openapi.yaml) | Authoritative API specification, payloads, and error schemas. |
| [System Architecture & Data Model](./docs/ARCHITECTURE_OVERVIEW.md) | Relational schema, Uber H3 privacy model, and swap state machine. |
| [Flutter & OpenAPI Integration Guide](./docs/FLUTTER_OPENAPI_GUIDE.md) | Client integration instructions, Prism mock usage, and endpoint flows. |
| [Git Branching & Workflow Guide](./docs/GIT_AND_MOBILE_WORKFLOW.md) | Repository branching conventions and integration checklist. |
