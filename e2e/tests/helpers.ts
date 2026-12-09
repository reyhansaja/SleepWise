import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const REPO = path.resolve(HERE, "../..");
export const API = "http://127.0.0.1:5000/api";
export const RAW_CSV = path.join(REPO, "ml/data/raw/Sleep_health_and_lifestyle_dataset.csv");
export const TMP = path.join(HERE, ".tmp");

/** Akun admin hasil seed DB (lihat docs/e2e-testing-report.md bagian lingkungan). */
export const ADMIN = {
  email: process.env.E2E_ADMIN_EMAIL ?? "admin-e2e@sleepwise.test",
  password: process.env.E2E_ADMIN_PASSWORD ?? "AdminE2e123!",
};

/** Kata sandi yang lolos kebijakan backend: >=8, huruf besar, angka, karakter khusus. */
export const PASSWORD = "Rahasia123!";

export const SEL = {
  header: "h1",
  navMl: 'nav button:has-text("ML Training")',
  navUsers: 'nav button:has-text("Manajemen User")',
  cardDataset: 'section:has(h2:text-is("1 · Dataset"))',
  cardTrain: 'section:has(h2:text-is("2 · Konfigurasi Training"))',
  fileInput: 'input[type="file"]',
  trainButton: 'button[type="submit"]',
  targetSelect: 'select',
  balanceSelect: 'select:has(option[value="undersample"])',
  runsTable: 'section:has(h2:text-is("Riwayat Training")) table',
  alert: '[role="alert"]',
  adminLoginCard: 'section:has(h2:text-is("Login Admin SleepWise"))',
  adminEmail: 'input[type="email"]',
  adminPassword: 'input[type="password"]',
  adminTable: 'section:has(h2:text-is("Manajemen Akun Pengguna")) table',
  adminSearch: 'input[placeholder*="Cari nama"]',
};

export function ensureTmp(): string {
  fs.mkdirSync(TMP, { recursive: true });
  return TMP;
}

/** CSV skema proyek (kolom mentah SleepWise) — sampel tiap N baris agar training cepat. */
export function projectCsv(rows = 60): string {
  const [header, ...body] = fs.readFileSync(RAW_CSV, "utf8").split(/\r?\n/).filter(Boolean);
  const step = Math.max(1, Math.floor(body.length / rows));
  const picked = body.filter((_, i) => i % step === 0).slice(0, rows);
  const file = path.join(ensureTmp(), "project-sample.csv");
  fs.writeFileSync(file, [header, ...picked].join("\n"));
  return file;
}

/** CSV skema generik (tanpa kolom proyek) — hanya untuk cek badge upload. */
export function genericCsv(rows = 40): string {
  const lines = ["fitur_a,fitur_b,target"];
  for (let i = 0; i < rows; i += 1) lines.push(`${i},${(i * 7) % 13},${i % 2 ? "ya" : "tidak"}`);
  const file = path.join(ensureTmp(), "generic.csv");
  fs.writeFileSync(file, lines.join("\n"));
  return file;
}

/** CSV terlalu kecil (<20 baris) untuk jalur error upload. */
export function tinyCsv(rows = 5): string {
  const lines = ["Gender,Age,Quality of Sleep,BMI Category,Sleep Disorder"];
  for (let i = 0; i < rows; i += 1) lines.push("Male,30,7,Normal,None");
  const file = path.join(ensureTmp(), "tiny.csv");
  fs.writeFileSync(file, lines.join("\n"));
  return file;
}

export const VALID_INPUT = {
  gender: "Female",
  age: 29,
  occupation: "Nurse",
  sleep_duration: 8.0,
  physical_activity_level: 70,
  stress_level: 3,
  bmi_category: "Normal",
  blood_pressure: "118/76",
  heart_rate: 62,
  daily_steps: 9000,
  sleep_disorder: "None",
};

export const SEVERE_INPUT = {
  ...VALID_INPUT,
  gender: "Male",
  sleep_duration: 4.5,
  stress_level: 10,
  heart_rate: 108,
  blood_pressure: "162/104",
};

/** Set nilai input number milik TrainPanel berdasarkan label teksnya. */
export async function setNumberField(page, label: string, value: string) {
  const field = page.locator("label", { hasText: label }).locator('input[type="number"]');
  await field.fill(value);
  await field.blur();
}

let counter = 0;
/** Email unik per run agar register tidak bentrok dengan data lama di MySQL. */
export function uniqueEmail(prefix = "e2e"): string {
  counter += 1;
  return `${prefix}-${Date.now()}-${counter}@example.com`;
}

/** Register user biasa lewat API, kembalikan data { id, email, token }. */
export async function registerUser(request, email = uniqueEmail()) {
  const res = await request.post(`${API}/auth/register`, {
    data: { nama_lengkap: "Pengguna E2E", email, kata_sandi: PASSWORD },
  });
  if (res.status() !== 201) {
    throw new Error(`register gagal: ${res.status()} ${await res.text()}`);
  }
  return (await res.json()).data;
}

/** Login admin lewat API (dipakai untuk fixture & verifikasi). */
export async function adminToken(request): Promise<string | null> {
  const res = await request.post(`${API}/auth/login`, {
    data: { email: ADMIN.email, kata_sandi: ADMIN.password },
  });
  if (res.status() !== 200) return null;
  const body = await res.json();
  return body.data?.role === "admin" ? body.data.token : null;
}
