# Poznámky pro vývojáře

## Prerekvizity

| Nástroj | Instalace |
|---|---|
| Node.js 20+ | https://nodejs.org |
| Flutter 3.24+ | `winget install Google.Flutter` |
| Docker Desktop | https://www.docker.com/products/docker-desktop/ |
| gh CLI | `winget install GitHub.cli` |
| wrangler | `npm install -g wrangler` (nebo lokálně v backend/) |

## První spuštění

### 1. Klonovat repo
```bash
git clone https://github.com/DOBJAN/kdestojim.git
cd kdestojim
```

### 2. Backend – lokální databáze

```bash
# Spustit PostgreSQL + PostGIS v Dockeru
docker compose up -d

# Ověřit že databáze běží
docker compose ps
docker compose exec db psql -U kdestojim -c "SELECT PostGIS_Version();"
```

Seed data (testovací parcely Praha) jsou nahrána automaticky při prvním startu
z `db/migrations/001_init.sql` + `db/seed/001_test_parcely.sql`.

> **Pozor:** Docker Compose spouští pouze soubory z `docker-entrypoint-initdb.d`.
> Seed data musíte nahrát ručně:
> ```bash
> docker compose exec -T db psql -U kdestojim -d kdestojim < db/seed/001_test_parcely.sql
> ```

### 3. Backend – Hono Worker

```bash
cd backend
npm install

# Zkopírovat env proměnné
copy .dev.vars.example .dev.vars
# (upravit DATABASE_URL pokud potřeba)

# Spustit lokální Worker
npm run dev
# → http://localhost:8787
```

**Test:**
```bash
curl "http://localhost:8787/health"
curl "http://localhost:8787/api/parcels/at-location?lat=50.0755&lng=14.4418&accuracy=5"
```

### 4. Flutter app

```bash
cd app
flutter pub get

# Generovat kód (freezed, riverpod, json)
dart run build_runner build --delete-conflicting-outputs

# Spustit na emulátoru / zařízení
flutter run
```

> **Emulator a localhost:** Android emulator používá `10.0.2.2` pro localhost.
> iOS simulator používá `127.0.0.1`. Viz `app/lib/core/api/parcels_api.dart`.

## Struktura kódu

### Backend (`backend/src/`)

```
index.ts              – Hono app, middleware, routes
routes/
  parcels.ts          – GET /api/parcels/at-location, GET /api/parcels/:id
  health.ts           – GET /health
db/
  client.ts           – Neon SQL klient + PostGIS query helpers
```

### Flutter app (`app/lib/`)

```
main.dart             – ProviderScope, MaterialApp.router
core/
  router.dart         – go_router konfigurace
  theme.dart          – MaterialTheme + LandTypeColors
  api/parcels_api.dart – Dio HTTP klient → backend
  models/parcela.dart  – Freezed datové třídy
features/
  map/
    map_screen.dart       – Hlavní obrazovka s MapLibre mapou
    map_controller.dart   – Riverpod state: GPS → API → zobrazení
  parcel/
    parcel_card.dart      – Bottom sheet: detail parcely
    parcel_select_sheet.dart – Bottom sheet: výběr u hranice
```

## Generování kódu (Dart)

Po každé změně v `*.dart` souborech s anotacemi (`@freezed`, `@riverpod`, `@JsonSerializable`):

```bash
cd app
dart run build_runner build --delete-conflicting-outputs
```

Generované soubory (`*.g.dart`, `*.freezed.dart`) jsou v `.gitignore`.

## Produkční deploy

### Backend (Cloudflare Workers)

```bash
# Nastavit DATABASE_URL secret (Neon.tech connection string)
cd backend
npx wrangler secret put DATABASE_URL

# Deploy
npm run deploy
```

### Databáze (Neon.tech)

1. Vytvořit projekt na https://neon.tech
2. Spustit migrace: zkopírovat obsah `db/migrations/001_init.sql` do SQL editoru
3. Connection string nastavit jako Workers secret

## Pravidla (GDPR / API KN)

- ❌ Osobní data vlastníků se **nikdy** neukládají do DB ani cache
- ❌ REST API KN se **nevolá** při posunu mapy – pouze na vědomý dotaz
- ❌ API klíče **nesmí** být v kódu – pouze v `.dev.vars` (lokálně) nebo Workers secrets
- ✅ Audit log každého dotazu na vlastníka (tabulka `audit_log`)
