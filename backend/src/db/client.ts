import { neon, type NeonQueryFunction } from "@neondatabase/serverless";

/**
 * Vytvoří Neon SQL klienta.
 * Funguje jak v Cloudflare Workers (serverless), tak lokálně (Docker PostgreSQL).
 */
export function createDbClient(databaseUrl: string): NeonQueryFunction<false, false> {
  return neon(databaseUrl);
}

// ============================================================
// Typy odpovídající tabulce `parcely`
// ============================================================

export interface ParcelaRow {
  id: number;
  parcela_id: string;
  cislo_parcely: string;
  katastr_kod: number | null;
  katastr_nazev: string | null;
  druh_pozemku: string | null;
  druh_kod: number | null;
  vymera_m2: number | null;
  ma_omezeni: boolean;
  aktualizovano: string;
}

export interface ParcelaWithDistance extends ParcelaRow {
  distance_m: number; // vzdálenost středu parcely od GPS bodu v metrech
}

// ============================================================
// PostGIS query helpers
// ============================================================

/**
 * Najde parcely, které se překrývají s bufferem okolo GPS bodu.
 * Buffer = max(8 m, GPS accuracy).
 *
 * GDPR: Nevrací žádné osobní údaje vlastníků.
 */
export async function findParcelsAtLocation(
  sql: NeonQueryFunction<false, false>,
  lat: number,
  lng: number,
  accuracyM: number
): Promise<ParcelaWithDistance[]> {
  const bufferM = Math.max(8, accuracyM);

  const rows = await sql`
    SELECT
      p.id,
      p.parcela_id,
      p.cislo_parcely,
      p.katastr_kod,
      p.katastr_nazev,
      p.druh_pozemku,
      p.druh_kod,
      p.vymera_m2,
      p.ma_omezeni,
      p.aktualizovano::text,
      ROUND(
        ST_Distance(
          p.geom::geography,
          ST_SetSRID(ST_MakePoint(${lng}, ${lat}), 4326)::geography
        )::numeric,
        1
      )::float AS distance_m
    FROM parcely p
    WHERE ST_Intersects(
      p.geom,
      ST_Buffer(
        ST_SetSRID(ST_MakePoint(${lng}, ${lat}), 4326)::geography,
        ${bufferM}
      )::geometry
    )
    ORDER BY distance_m ASC
    LIMIT 10
  `;

  return rows as ParcelaWithDistance[];
}

/**
 * Najde parcelu podle parcela_id.
 * Nevrací osobní údaje vlastníků.
 */
export async function findParcelaById(
  sql: NeonQueryFunction<false, false>,
  parcelaId: string
): Promise<ParcelaRow | null> {
  const rows = await sql`
    SELECT
      id, parcela_id, cislo_parcely, katastr_kod, katastr_nazev,
      druh_pozemku, druh_kod, vymera_m2, ma_omezeni, aktualizovano::text
    FROM parcely
    WHERE parcela_id = ${parcelaId}
    LIMIT 1
  `;

  return (rows[0] as ParcelaRow | undefined) ?? null;
}
