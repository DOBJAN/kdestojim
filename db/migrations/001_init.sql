-- KdeStojím – inicializace databáze
-- Spouštěno automaticky při prvním startu Docker kontejneru

-- PostGIS extension
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;

-- ============================================================
-- Tabulka parcel (neosobní data z INSPIRE WFS + VFK/REST API KN)
-- Osobní data vlastníků se NIKDY neukládají.
-- ============================================================
CREATE TABLE IF NOT EXISTS parcely (
  id              SERIAL PRIMARY KEY,
  parcela_id      TEXT UNIQUE NOT NULL,     -- interní ID (katastr_kod:cislo_parcely)
  cislo_parcely   TEXT NOT NULL,            -- např. "1234/5"
  katastr_kod     INTEGER,                  -- číselný kód KÚ
  katastr_nazev   TEXT,                     -- název KÚ, např. "Vinohrady"
  druh_pozemku    TEXT,                     -- "orná půda", "lesní pozemek", ...
  druh_kod        INTEGER,                  -- číselný kód druhu (ČÚZK číselník)
  vymera_m2       INTEGER,                  -- výměra v m²
  ma_omezeni      BOOLEAN DEFAULT FALSE,    -- příznak: má parcela břemeno/zástavní právo?
  -- Geometrie parcel v souřadnicovém systému WGS-84 (EPSG:4326)
  geom            GEOMETRY(MULTIPOLYGON, 4326),
  -- Metadata importu
  aktualizovano   TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  zdroj           TEXT DEFAULT 'inspire_wfs'
);

-- Prostorový index (klíčový pro výkon GPS dotazů)
CREATE INDEX IF NOT EXISTS parcely_geom_idx ON parcely USING GIST (geom);

-- Index pro rychlé vyhledání podle parcela_id
CREATE INDEX IF NOT EXISTS parcely_parcela_id_idx ON parcely (parcela_id);

-- Index pro filtrování podle katastru
CREATE INDEX IF NOT EXISTS parcely_katastr_kod_idx ON parcely (katastr_kod);

-- ============================================================
-- Tabulka katastrálních území (číselník)
-- ============================================================
CREATE TABLE IF NOT EXISTS katastralni_uzemi (
  kod     INTEGER PRIMARY KEY,
  nazev   TEXT NOT NULL,
  geom    GEOMETRY(MULTIPOLYGON, 4326)
);

CREATE INDEX IF NOT EXISTS ku_geom_idx ON katastralni_uzemi USING GIST (geom);

-- ============================================================
-- Tabulka uložených parcel (pro přihlášené uživatele)
-- Neobsahuje žádná osobní data vlastníků.
-- ============================================================
CREATE TABLE IF NOT EXISTS ulozene_parcely (
  id          SERIAL PRIMARY KEY,
  user_id     TEXT NOT NULL,            -- ID uživatele z NIA (pseudonymizované)
  parcela_id  TEXT NOT NULL REFERENCES parcely(parcela_id) ON DELETE CASCADE,
  ulozeno_at  TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE (user_id, parcela_id)
);

CREATE INDEX IF NOT EXISTS ulozene_user_idx ON ulozene_parcely (user_id);

-- ============================================================
-- Audit log dotazů na osobní údaje (GDPR)
-- ============================================================
CREATE TABLE IF NOT EXISTS audit_log (
  id          SERIAL PRIMARY KEY,
  user_id     TEXT NOT NULL,
  parcela_id  TEXT NOT NULL,
  ucel        TEXT NOT NULL DEFAULT 'zobrazení vlastníka',
  ip_hash     TEXT,                     -- hashovaná IP (ne plaintext)
  created_at  TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Log se maže po 2 letech (GDPR retention)
CREATE INDEX IF NOT EXISTS audit_created_idx ON audit_log (created_at);
