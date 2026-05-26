#!/usr/bin/env tsx
/**
 * Import parcel z INSPIRE WFS ČÚZK do PostGIS databáze.
 *
 * Spuštění:
 *   cd scripts && npm install && npx tsx inspire-import.ts [--katastr 727482]
 *
 * Zdroj dat:
 *   https://services.cuzk.cz/wfs/inspire-cp-wfs.asp
 *   OGC WFS 2.0, FeatureType: CP:CadastralParcel
 *
 * GDPR: Importují se POUZE neosobní data (geometrie, číslo, druh, výměra).
 *       Osobní data vlastníků se NIKDY neimportují.
 */

import { neon } from "@neondatabase/serverless";

const DATABASE_URL = process.env["DATABASE_URL"];
if (!DATABASE_URL) {
  console.error("Chyba: nastavte DATABASE_URL env proměnnou");
  process.exit(1);
}

const sql = neon(DATABASE_URL);

// Argument --katastr pro import konkrétního KÚ
const katastrArg = process.argv.indexOf("--katastr");
const katastrKod = katastrArg !== -1 ? process.argv[katastrArg + 1] : null;

const WFS_BASE_URL =
  "https://services.cuzk.cz/wfs/inspire-cp-wfs.asp";

async function fetchParcely(katastrKod: string | null, startIndex = 0): Promise<unknown[]> {
  const params = new URLSearchParams({
    SERVICE: "WFS",
    VERSION: "2.0.0",
    REQUEST: "GetFeature",
    TYPENAMES: "CP:CadastralParcel",
    OUTPUTFORMAT: "application/json",
    COUNT: "500",
    STARTINDEX: String(startIndex),
  });

  if (katastrKod) {
    params.set(
      "CQL_FILTER",
      `administrativeUnit='${katastrKod}'`
    );
  }

  const url = `${WFS_BASE_URL}?${params}`;
  console.log(`Fetching: ${url}`);

  const res = await fetch(url);
  if (!res.ok) {
    throw new Error(`WFS error: ${res.status} ${res.statusText}`);
  }

  const geojson = (await res.json()) as { features?: unknown[] };
  return geojson.features ?? [];
}

interface WfsFeature {
  id: string;
  properties: {
    label?: string;          // číslo parcely
    administrativeUnit?: string; // kód KÚ
    areaValue?: number;      // výměra m²
    // ČÚZK specific
    druhPozemkuKod?: number;
    druhPozemkuNazev?: string;
    omezeniVlastnPrava?: boolean;
  };
  geometry: unknown;
}

async function upsertParcela(feature: WfsFeature): Promise<void> {
  const props = feature.properties;
  const parcelaId = feature.id;
  const cisloParcely = props.label ?? parcelaId.split(".").pop() ?? parcelaId;
  const katastrKod = props.administrativeUnit
    ? parseInt(props.administrativeUnit, 10)
    : null;

  await sql`
    INSERT INTO parcely (
      parcela_id, cislo_parcely, katastr_kod,
      druh_pozemku, druh_kod, vymera_m2, ma_omezeni,
      geom, aktualizovano, zdroj
    )
    VALUES (
      ${parcelaId},
      ${cisloParcely},
      ${katastrKod},
      ${props.druhPozemkuNazev ?? null},
      ${props.druhPozemkuKod ?? null},
      ${props.areaValue ?? null},
      ${props.omezeniVlastnPrava ?? false},
      ST_Multi(ST_SetSRID(ST_GeomFromGeoJSON(${JSON.stringify(feature.geometry)}), 4326)),
      NOW(),
      'inspire_wfs'
    )
    ON CONFLICT (parcela_id) DO UPDATE SET
      cislo_parcely  = EXCLUDED.cislo_parcely,
      katastr_kod    = EXCLUDED.katastr_kod,
      druh_pozemku   = EXCLUDED.druh_pozemku,
      druh_kod       = EXCLUDED.druh_kod,
      vymera_m2      = EXCLUDED.vymera_m2,
      ma_omezeni     = EXCLUDED.ma_omezeni,
      geom           = EXCLUDED.geom,
      aktualizovano  = NOW(),
      zdroj          = 'inspire_wfs'
  `;
}

async function main() {
  console.log("=== KdeStojím – INSPIRE WFS import ===");
  if (katastrKod) {
    console.log(`KÚ: ${katastrKod}`);
  } else {
    console.log("Import celé ČR (může trvat hodiny!)");
  }

  let total = 0;
  let startIndex = 0;
  let hasMore = true;

  while (hasMore) {
    const features = await fetchParcely(katastrKod, startIndex) as WfsFeature[];

    if (features.length === 0) {
      hasMore = false;
      break;
    }

    console.log(`Zpracovávám ${features.length} parcel (od indexu ${startIndex})…`);

    for (const feature of features) {
      try {
        await upsertParcela(feature);
        total++;
      } catch (err) {
        console.warn(`Chyba při importu ${feature.id}:`, err);
      }
    }

    startIndex += features.length;
    hasMore = features.length === 500;
  }

  console.log(`✅ Hotovo! Importováno/aktualizováno ${total} parcel.`);
}

main().catch((err) => {
  console.error("Import selhal:", err);
  process.exit(1);
});
