import { Hono } from "hono";
import { cors } from "hono/cors";
import { logger } from "hono/logger";
import { parcelsRouter } from "./routes/parcels";
import { healthRouter } from "./routes/health";

export type Env = {
  DATABASE_URL: string;
  ENVIRONMENT: string;
};

const app = new Hono<{ Bindings: Env }>();

// Middleware
app.use("*", logger());
app.use(
  "/api/*",
  cors({
    origin: ["http://localhost:3000", "https://kdestojim.pages.dev"],
    allowMethods: ["GET", "OPTIONS"],
  })
);

// Routes
app.route("/api/parcels", parcelsRouter);
app.route("/health", healthRouter);

// 404
app.notFound((c) => {
  return c.json({ error: "Not found" }, 404);
});

// Error handler
app.onError((err, c) => {
  console.error("Unhandled error:", err);
  return c.json({ error: "Internal server error" }, 500);
});

export default app;
