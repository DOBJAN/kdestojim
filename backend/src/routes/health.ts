import { Hono } from "hono";
import { createDbClient } from "../db/client";
import type { Env } from "../index";

export const healthRouter = new Hono<{ Bindings: Env }>();

healthRouter.get("/", async (c) => {
  const sql = createDbClient(c.env.DATABASE_URL);

  let dbStatus = "unknown";
  try {
    await sql`SELECT 1`;
    dbStatus = "ok";
  } catch {
    dbStatus = "error";
  }

  const status = dbStatus === "ok" ? 200 : 503;

  return c.json(
    {
      status: dbStatus === "ok" ? "ok" : "degraded",
      version: "0.1.0",
      environment: c.env.ENVIRONMENT,
      db: dbStatus,
      timestamp: new Date().toISOString(),
    },
    status
  );
});
