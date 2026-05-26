# KdeStojím 🗺️

Mobilní aplikace pro iOS a Android, která ukáže parcelu z **katastru nemovitostí ČR**, na které právě stojíte.

## Funkce v1

- 📍 **GPS parcela** – stiskněte tlačítko, zjistíte na které parcele stojíte
- 🔲 **Výběr u hranice** – pokud jste do 8 m od hranice, aplikace nabídne výběr
- 📋 **Základní údaje zdarma** – výměra, druh pozemku, číslo parcely, KÚ, příznak omezení
- 🔒 **Vlastník po přihlášení** – jméno a adresa vlastníka jen pro přihlášené (NIA)

## Stack

| Vrstva | Technologie |
|---|---|
| Mobilní app | Flutter 3.x, MapLibre GL |
| Backend | Node.js + TypeScript, Hono.js (Cloudflare Workers) |
| Databáze | PostgreSQL + PostGIS (Neon.tech) |
| Mapa | WMTS ČÚZK ortofoto / OpenStreetMap |

## Struktura repo

```
kdestojim/
├── app/          # Flutter mobilní aplikace
├── backend/      # Hono.js Cloudflare Worker (API)
├── db/           # SQL migrace a seed data
├── scripts/      # Import INSPIRE WFS dat
└── .github/      # CI/CD workflows
```

## Lokální vývoj

### Prerekvizity
- [Docker Desktop](https://www.docker.com/products/docker-desktop/)
- [Node.js 20+](https://nodejs.org/)
- [Flutter 3.x](https://flutter.dev/docs/get-started/install)

### Spuštění

```bash
# 1. Databáze
docker compose up -d

# 2. Backend (Worker lokálně)
cd backend
npm install
npm run dev        # http://localhost:8787

# 3. Flutter app
cd app
flutter pub get
flutter run
```

### Testovací dotaz

```bash
curl "http://localhost:8787/api/parcels/at-location?lat=50.0755&lng=14.4378&accuracy=5"
```

## Datové zdroje

- **INSPIRE WFS** – geometrie hranic parcel (měsíční import)
- **REST API KN** (api-kn.cuzk.gov.cz) – vlastník + detaily omezení (živě)
- **WMTS ČÚZK** – podkladová ortofotomapa

## GDPR & právní

- Osobní data vlastníků se **nikdy necachují** – načítají se živě na vědomý dotaz
- Vlastník se zobrazuje pouze přihlášeným uživatelům
- Logování účelu dotazů na osobní údaje

## Stav projektu

🚧 **Ve vývoji** – katastrální data ČÚZK a právní rámec k ověření před spuštěním.
