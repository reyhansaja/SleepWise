import { execFileSync } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));

/**
 * Sebelum test pertama: pastikan kolom profil `users` dan akun admin seed ada.
 * Suite tidak boleh bergantung pada migrasi/seed manual — DB lokal sering dibuat
 * ulang dari schema.sql lama (lihat temuan F-06).
 */
export default function globalSetup() {
  const python = path.resolve(HERE, "../.venv/Scripts/python.exe");
  const script = path.resolve(HERE, "scripts/ensure_db.py");
  execFileSync(python, [script], { stdio: "inherit" });
}
