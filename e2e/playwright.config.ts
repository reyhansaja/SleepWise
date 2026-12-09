import path from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig, devices } from "@playwright/test";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const BACKEND = path.resolve(HERE, "../backend");
const WEB = path.resolve(HERE, "../web");
const PYTHON = path.resolve(HERE, "../.venv/Scripts/python.exe");

/**
 * E2E SleepWise: React web (Vite :5173) + Flask API (:5000).
 * Jalankan `npm test`. Kedua server dinyalakan otomatis (reuse bila sudah jalan).
 * cwd wajib absolut: Playwright di Windows tidak me-resolve cwd relatif.
 */
export default defineConfig({
  testDir: "./tests",
  globalSetup: "./global-setup.ts",
  timeout: 180_000,
  expect: { timeout: 20_000 },
  fullyParallel: false,
  workers: 1,
  retries: 0,
  reporter: [["list"], ["html", { open: "never" }]],
  use: {
    baseURL: "http://localhost:5173",
    trace: "on-first-retry",
    screenshot: "only-on-failure",
    actionTimeout: 20_000,
    navigationTimeout: 30_000,
  },
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
  webServer: [
    {
      command: `"${PYTHON}" app.py`,
      cwd: BACKEND,
      url: "http://127.0.0.1:5000/api/health",
      reuseExistingServer: true,
      timeout: 120_000,
      stdout: "pipe",
      stderr: "pipe",
    },
    {
      command: "npx vite --port 5173 --strictPort",
      cwd: WEB,
      url: "http://localhost:5173",
      reuseExistingServer: true,
      timeout: 120_000,
    },
  ],
});
