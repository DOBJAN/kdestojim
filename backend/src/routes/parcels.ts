import { Hono } from "hono";
import { z } from "zod";
import { zValidator } from "@hono/zod-validator";
import { createDbClient, findParcelsAtLocation, findParcelaById } from "../db/client";
import type { Env } from "../index";

export const parcelsRouter = new Hono<{ Bindings: Env }>();

// ============================================================
// Validační schémata (Zod)
// ============================================================

const atLocationSchema = z.object({
  lat: z
    .string()
    .transform(Number)
    .refine((v) => v >= 48.5 && v <= 51.1, "Zeměpisná šířka mimo ČR"),
  lng: z
    .string()
    .transform(Number)
    .refine((v) => v >= 12.0 && v <= 18.9, "Zeměpisná délka mimo ČR"),
  accuracy: z
    .string()
    .optional()
    .transform((v) => (v ? Number(v) : 10))
    .refine((v) => v >= 0 && v <= 500, "Přesnost GPS mimo rozsah"),
});

// ============================================================
// GET /api/parcels/at-location?lat=X&lng=Y&accuracy=Z
//
// Hlavní endpoint – GPS souřadnice → parcela(y)
//
// Logika:
//   buffer = max(8 m, accuracy)
//   Pokud vrátí 1 parcelu → jednoznačný výsledek
//   Pokud vrátí >1 parcelu → uživatel je u hranice, vybírá
// ============================================================

parcelsRouter.get(
  "/at-location",
  zValidator("query", atLocationSchema),
  async (c) => {
    const { lat, lng, accuracy } = c.req.valid("query");

    const sql = createDbClient(c.env.DATABASE_URL);

    try {
      const parcely = await findParcelsAtLocation(sql, lat, lng, accuracy);

      if (parcely.length === 0) {
        return c.json(
          {
            status: "not_found",
            message: "Na zadané poloze nebyla nalezena žádná parcela.",
            lat,
            lng,
          },
          404
        );
      }

      if (parcely.length === 1) {
        return c.json({
          status: "found",
          parcela: formatParcela(parcely[0]!),
        });
      }

      // Více parcel – uživatel je u hranice
      return c.json({
        status: "boundary",
        message: "Jste u hranice parcel. Vyberte parcelu.",
        parcely: parcely.map(formatParcela),
      });
    } catch (err) {
      console.error("DB error in /at-location:", err);
      return c.json({ error: "Chyba při dotazu na databázi." }, 500);
    }
  }
);

// ============================================================
// GET /api/parcels/:parcelaId
//
// Detail parcely podle interního ID (bez osobních dat vlastníka)
// Vlastník se načítá přes zvláštní endpoint (vyžaduje auth).
// ============================================================

parcelsRouter.get("/:parcelaId{[\\w:/]+}", async (c) => {
  const parcelaId = c.req.param("parcelaId");

  const sql = createDbClient(c.env.DATABASE_URL);

  try {
    const parcela = await findParcelaById(sql, parcelaId);

    if (!parcela) {
      return c.json({ error: "Parcela nenalezena." }, 404);
    }

    return c.json({ parcela: formatParcela(parcela) });
  } catch (err) {
    console.error("DB error in /:parcelaId:", err);
    return c.json({ error: "Chyba při dotazu na databázi." }, 500);
  }
});

// ============================================================
// Helpers
// ============================================================

function formatParcela(row: ReturnType<typeof Object.assign>) {
  return {
    parcelaId: row.parcela_id as string,
    cisloParcely: row.cislo_parcely as string,
    katastralniUzemi: {
      kod: row.katastr_kod as number | null,
      nazev: row.katastr_nazev as string | null,
    },
    druhPozemku: row.druh_pozemku as string | null,
    druhKod: row.druh_kod as number | null,
    vymeraM2: row.vymera_m2 as number | null,
    maOmezeni: row.ma_omezeni as boolean,
    aktualizovano: row.aktualizovano as string,
    // GPS dotaz vrací vzdálenost – detail endpoint ne
    ...(typeof row.distance_m === "number" && { distanceM: row.distance_m }),
  };
}
