# Laporan E2E Testing — SleepWise

**Tanggal eksekusi:** 9 Desember 2026
**Commit yang diuji:** `f6cc883` (Merge PR #27 `fix-register-password`, branch default)
**Aplikasi:** SleepWise — Flask + scikit-learn + MySQL (API) dan React + Vite + Tailwind (web: ML Training & Manajemen User)
**Alat uji:** Playwright Test 1.65.2, Chromium headless 159.0.8154.6

---

## 1. Ringkasan Hasil

| Metrik | Nilai |
| --- | --- |
| Total test case | **57** |
| Lulus | **57** |
| Gagal | 0 |
| Dilewati (skip) | 0 |
| Waktu eksekusi | **1,0 menit** (61 detik; server dinyalakan otomatis) |
| Spec file | 7 |

Hasil lengkap: `e2e/run2.log`, laporan HTML interaktif: `e2e/playwright-report/index.html`
(`cd e2e && npm run test:report`).

Semua test dieksekusi terhadap aplikasi yang benar-benar berjalan: Flask di `127.0.0.1:5000`
(MySQL `sleepwise` aktif, model aktif Random Forest) dan UI Vite di `localhost:5173`. Tidak ada
mock: upload CSV, training dua model dengan balancing, penyimpanan MySQL, login/registrasi,
ban/unban/hapus akun lewat UI admin, dan pemanggilan model semuanya nyata.

---

## 2. Lingkungan Pengujian

| Komponen | Versi / Nilai |
| --- | --- |
| OS | Windows 11 (bash/MSYS) |
| Node.js / npm | 26.7.0 / 11.19.0 |
| Playwright Test | 1.65.2 (Chromium headless 159) |
| Python (venv proyek) | 3.10.6 |
| Flask / flask-cors | 3.1.3 |
| scikit-learn / pandas | 1.7.2 / 2.3.3 |
| google-auth | dipasang manual (tidak ada di venv sebelum pengujian) |
| MySQL | 8.0.30 (database `sleepwise`) |
| Dataset uji | `ml/data/raw/Sleep_health_and_lifestyle_dataset.csv` (374 baris, 13 kolom) |
| Model aktif | Random Forest (`ml/models/selected_pipeline.joblib`) |

### Persiapan khusus sebelum suite bisa jalan

1. `pip install "google-auth[requests]"` — `backend/routes/auth_routes.py` mengimpor `google.auth`;
   tanpa paket ini backend gagal start.
2. **Migrasi skema manual** (temuan F-06): database `sleepwise` yang sudah ada belum punya kolom
   `username, birth_date, gender, occupation, avatar_id, is_banned, banned_at, ban_reason`.
   `init_schema()` hanya menjalankan `CREATE TABLE IF NOT EXISTS`, jadi kolom baru tidak pernah
   ditambahkan dan `POST /api/auth/login` menjawab **500** sebelum migrasi. Migrasi yang dipakai:

   ```sql
   ALTER TABLE users
     ADD COLUMN username VARCHAR(50) NULL,
     ADD COLUMN birth_date DATE NULL,
     ADD COLUMN gender VARCHAR(20) NULL,
     ADD COLUMN occupation VARCHAR(100) NULL,
     ADD COLUMN avatar_id VARCHAR(50) NULL DEFAULT 'default-1',
     ADD COLUMN is_banned TINYINT(1) NOT NULL DEFAULT 0,
     ADD COLUMN banned_at TIMESTAMP NULL DEFAULT NULL,
     ADD COLUMN ban_reason VARCHAR(500) NULL DEFAULT NULL;
   ```
3. **Akun admin seed** untuk menguji tab Manajemen User:
   `admin-e2e@sleepwise.test` / `AdminE2e123!` (role `admin`). Dapat diganti lewat env
   `E2E_ADMIN_EMAIL` / `E2E_ADMIN_PASSWORD`.

Konfigurasi uji: `workers: 1`, `fullyParallel: false` (satu server Flask dev + MySQL lokal),
timeout 180 detik, `trace: on-first-retry`, `screenshot: only-on-failure`. Fixture user dibuat
lewat `APIRequestContext` terpisah agar sesi halaman tidak ikut login.

---

## 3. Cakupan Pengujian

| Spec | Fokus | TC |
| --- | --- | --- |
| `01-ui.spec.ts` | Shell UI, tab ML Training ↔ Manajemen User, pill health, guard, pilihan balancing, 404 JSON | 7 |
| `02-upload.spec.ts` | Upload CSV skema proyek/generik, CSV < 20 baris, file non-CSV, riwayat upload | 5 |
| `03-training.spec.ts` | Training DT+RF lewat UI, strategi balancing (undersample/oversample/invalid), riwayat run, guard endpoint `/api/ml/*` | 9 |
| `04-predictions-api.spec.ts` | Validasi payload, guardrail klinis, riwayat/detail/rekomendasi, 404/405, akses tanpa token | 10 |
| `05-auth.spec.ts` | Kebijakan kata sandi baru, registrasi/login/token, isolasi riwayat, forgot-password, halaman reset, Google login | 12 |
| `06-admin.spec.ts` | Login admin, dashboard statistik, pencarian/filter, ban/unban/hapus akun lewat UI, guard API admin | 7 |
| `07-profile-notifications.spec.ts` | Profil GET/POST + validasi, daftar notifikasi, tandai dibaca, pengaturan notifikasi | 7 |

---

## 4. Cara Menjalankan

```bash
cd C:/code/sleepwise/SleepWise/e2e
npm install
npx playwright install chromium
npm test                # backend + vite dinyalakan otomatis
npm run test:headed     # melihat browser
npm run test:ui         # mode UI Playwright
npm run test:report     # buka laporan HTML
```

Prasyarat: MySQL (laragon) hidup, `.venv` berisi dependensi backend termasuk `google-auth`,
model `ml/models/selected_pipeline.joblib` ada, dan migrasi kolom `users` sudah dijalankan.

---

## 5. Tabel Hasil Test Case

| No | ID | Skenario | Aksi | Hasil yang Diharapkan | Status | Durasi |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | TC-UI.1 | Tab ML Training | Buka `/` | Header `SleepWise · ML Training`, panel Dataset/Konfigurasi/Pengaturan, footer tampil | Lulus | 1.3s |
| 2 | TC-UI.2 | Pill status dari `/api/health` | Buka `/` sambil menangkap response health | Pill `MySQL up` & `model aktif: <model>` sama dengan JSON | Lulus | 1.6s |
| 3 | TC-UI.3 | Guard sebelum upload | Buka `/` tanpa dataset | Tombol Mulai Training disabled + teks 'Unggah dataset dulu.' | Lulus | 1.5s |
| 4 | TC-UI.4 | Pilihan sampling data latih | Buka `/`, periksa select | Tiga opsi undersample/oversample/none, default `undersample` | Lulus | 1.3s |
| 5 | TC-UI.5 | Tab Manajemen User | Klik tab 'Manajemen User' | Header berubah, form Login Admin tampil, pill model aktif hilang | Lulus | 1.3s |
| 6 | TC-UI.6 | Layout desktop | Viewport 1280x720 | `scrollWidth <= innerWidth` (tidak overflow) | Lulus | 955ms |
| 7 | TC-UI.7 | 404 JSON | GET `/api/tidak-ada` | 404 `{"error":"endpoint tidak ditemukan"}` | Lulus | 41ms |
| 8 | TC-UP.1 | Upload CSV skema proyek | Unggah 60 baris dataset SleepWise | 201, `project_schema:true`, badge 'skema proyek · siap produksi', preview 8 baris | Lulus | 1.3s |
| 9 | TC-UP.2 | Upload CSV skema generik | Unggah CSV `fitur_a,fitur_b,target` | Badge 'skema generik · tidak bisa diaktifkan', select target manual muncul | Lulus | 1.3s |
| 10 | TC-UP.3 | CSV < 20 baris | Unggah 5 baris | 400 'minimal 20 baris', alert tampil, tombol training tetap disabled | Lulus | 1.4s |
| 11 | TC-UP.4 | File non-CSV | POST `/api/ml/upload` file .txt | 400 'Hanya file .csv yang diterima' | Lulus | 25ms |
| 12 | TC-UP.5 | Riwayat upload | Upload lalu GET `/api/ml/uploads` | `dataset_id` hasil upload ada di daftar | Lulus | 1.6s |
| 13 | TC-TR.1 | Training penuh via UI | Unggah 200 baris, pilih undersample, n_estimators=40, folds=2, klik Mulai Training | 201, DT+RF, `balance_strategy=undersample`, kelas Average=Good setelah balancing, panel hasil + confusion matrix 3x3, tombol Aktifkan aktif | Lulus | 19.6s |
| 14 | TC-TR.2 | balance_strategy tak dikenal | POST train `balance_strategy=smote` | 400 menyebut `balance_strategy` | Lulus | 110ms |
| 15 | TC-TR.3 | Buka ulang run | Klik `detail` pada run terakhir di riwayat | Panel hasil memuat run_id yang sama | Lulus | 1.4s |
| 16 | TC-TR.4 | Train dataset palsu | POST train `dataset_id=tidakada1234` | 400 'Dataset tidak ditemukan' | Lulus | 19ms |
| 17 | TC-TR.5 | Promote run palsu | POST `/api/ml/runs/<palsu>/promote` | 400, `selected_model` tidak berubah | Lulus | 93ms |
| 18 | TC-TR.6 | Detail run palsu | GET `/api/ml/runs/<palsu>` | 404 'run tidak ditemukan' | Lulus | 17ms |
| 19 | TC-TR.7 | Otorisasi endpoint training | GET `/api/ml/uploads` + POST upload tanpa token | Lolos otorisasi (200/400 validasi) karena `TRAINING_TOKEN` kosong → temuan F-02 | Lulus | 102ms |
| 20 | TC-TR.8 | Undersample dataset kecil | Unggah 80 baris + undersample, folds 2 | 500 'training gagal: The test_size = 2 should be greater or equal to the number of classes = 3' → temuan F-05 | Lulus | 98ms |
| 21 | TC-TR.9 | Oversample | Unggah 200 baris + oversample | 201, `train_distribution_after` seragam, `dataset_distribution_after` = sebelum (data uji utuh) | Lulus | 1.1s |
| 22 | TC-API.1 | Prediksi input valid | POST payload sehat | 201, label Good/Average/Poor, confidence > 0, tersimpan, `blood_pressure` dipecah | Lulus | 156ms |
| 23 | TC-API.2 | Field wajib hilang | POST `{gender}` saja | 400 + `details` menyebut `systolic_bp` | Lulus | 41ms |
| 24 | TC-API.3 | Nilai di luar batas | `stress_level=99` | 400 menyebut `stress_level` | Lulus | 67ms |
| 25 | TC-API.4 | Kategori BMI asing | `bmi_category=Gemuk` | 400 menyebut `bmi_category` | Lulus | 43ms |
| 26 | TC-API.5 | Guardrail input ekstrem | tidur 4.5 jam, stres 10, HR 108, TD 162/104 | Label Poor, >=4 alasan, rekomendasi peringatan_klinis/stres/tekanan_darah/detak_jantung, `applied` = (label berubah) → F-01 | Lulus | 138ms |
| 27 | TC-API.6 | Guardrail mengubah label | Payload sehat, tidur 4.9 jam | model_prediction bukan Poor, prediction Poor, `applied=true` | Lulus | 218ms |
| 28 | TC-API.7 | Konsistensi riwayat/detail/rekomendasi | POST lalu GET riwayat, detail, recommendations | Baris riwayat cocok, detail 200, rekomendasi lengkap | Lulus | 467ms |
| 29 | TC-API.8 | Prediksi tak dikenal | GET `/api/predictions/99999999` | 404 'prediksi tidak ditemukan' | Lulus | 36ms |
| 30 | TC-API.9 | Metode salah | DELETE `/api/predictions` | 405 JSON 'method tidak diizinkan' | Lulus | 14ms |
| 31 | TC-API.10 | Riwayat tanpa token | GET `/api/predictions?limit=50` tanpa Authorization | 200 + baris milik user lain beserta email → F-03 | Lulus | 44ms |
| 32 | TC-AU.1 | Registrasi lemah | nama 2 char, email salah, sandi `rahasia` | 400 dengan 6 alasan (nama, email, panjang, huruf besar, angka, karakter khusus) | Lulus | 20ms |
| 33 | TC-AU.2 | Sandi tanpa karakter khusus | `Rahasia123` | 400 'minimal 1 karakter khusus' | Lulus | 30ms |
| 34 | TC-AU.3 | Email ganda | Register dua kali | 201 lalu 409 'email sudah terdaftar' | Lulus | 480ms |
| 35 | TC-AU.4 | Login + token | Register, login, GET `/auth/me` | Token sah, email sama, role user | Lulus | 725ms |
| 36 | TC-AU.5 | Login salah | Sandi salah & email tak terdaftar | Keduanya 401 dengan pesan identik | Lulus | 575ms |
| 37 | TC-AU.6 | Token tidak valid | `/auth/me` tanpa header & Bearer palsu | Keduanya 401 | Lulus | 27ms |
| 38 | TC-AU.7 | Endpoint lama `/api/auth/users` | GET sebagai user login | 404 (endpoint dipindah ke `/api/admin/users`) | Lulus | 314ms |
| 39 | TC-AU.8 | Isolasi riwayat antar user | User A POST prediksi, bandingkan riwayat A & B | Hanya A melihat; `user_id` dari token | Lulus | 1.1s |
| 40 | TC-AU.9 | Forgot-password email salah | POST email `bukan-email` | 400 'format email tidak valid' | Lulus | 37ms |
| 41 | TC-AU.10 | Forgot-password tanpa SMTP | POST email valid | 503 'Layanan reset kata sandi belum dikonfigurasi.' | Lulus | 15ms |
| 42 | TC-AU.11 | Halaman reset token palsu | GET `/auth/reset-password?token=palsu` | 400 HTML ramah, token tidak dipantulkan balik | Lulus | 50ms |
| 43 | TC-AU.12 | Login Google tanpa client ID | POST `/auth/google` | 503 'Google sign-in belum dikonfigurasi di backend' | Lulus | 14ms |
| 44 | TC-AD.1 | Non-admin di form admin | Login user biasa di tab Manajemen User | Alert role 'user', form tetap, `sleepwise.adminToken` tidak tersimpan | Lulus | 1.8s |
| 45 | TC-AD.2 | Login admin | Login akun admin seed | Dashboard, statistik Total/Aktif/Diblokir, tabel user, baris admin 'Dilindungi', token tersimpan | Lulus | 2.0s |
| 46 | TC-AD.3 | Cari & filter | Cari email user, cari string acak, filter Diblokir | 1 baris, empty state, semua baris berstatus Diblokir | Lulus | 2.2s |
| 47 | TC-AD.4 | Ban lewat UI | Klik Ban, isi alasan, Konfirmasi Ban | Alert sukses, status Diblokir; login user 403 dengan alasan; token lama 401 | Lulus | 3.0s |
| 48 | TC-AD.5 | Buka blokir lewat UI | Ban via API lalu klik Buka Blokir | Alert sukses, login kembali 200 | Lulus | 2.7s |
| 49 | TC-AD.6 | Hapus akun lewat UI | Klik Hapus, konfirmasi | Alert sukses, user hilang dari daftar, login 401 | Lulus | 2.1s |
| 50 | TC-AD.7 | Guard API admin | GET `/api/admin/users` tanpa token / sebagai user; ban & delete akun sendiri | 401, 403 'khusus admin', 400 'akun Anda sendiri' | Lulus | 517ms |
| 51 | TC-PR.1 | GET profil | Tanpa token lalu dengan token | 401 lalu 200 dengan email, avatar default, username kosong | Lulus | 392ms |
| 52 | TC-PR.2 | POST profil | Update nama, username, tanggal lahir, gender, pekerjaan, avatar | 200, field tersimpan dan terbaca ulang | Lulus | 463ms |
| 53 | TC-PR.3 | Validasi profil | gender 'Robot', tanggal '04-05-1999' | 400 'jenis kelamin ...' dan 400 'YYYY-MM-DD' | Lulus | 461ms |
| 54 | TC-PR.4 | Daftar notifikasi | GET `/api/notifications` | 3 notifikasi default (digital_sunset, bedtime_streak, circadian_milestone) | Lulus | 28ms |
| 55 | TC-PR.5 | Tandai dibaca | POST `/{id}/read` dan `/read-all` | 200 `success:true` | Lulus | 104ms |
| 56 | TC-PR.6 | Pengaturan notifikasi | PUT lalu GET `/api/notifications/settings` | Nilai kembali sama dengan payload | Lulus | 389ms |
| 57 | TC-PR.7 | Login ulang | Login dengan sandi hasil registrasi | 200 | Lulus | 578ms |

---

## 6. Temuan

### F-01 — `guardrail.applied=false` padahal alasan guardrail terisi (rendah)

Payload ekstrem (tidur 4.5 jam, stres 10, HR 108, TD 162/104) menghasilkan
`"prediction":"Poor", "model_prediction":"Poor", "guardrail":{"applied":false,"reasons":[...4 alasan]}`.
`clinical_guardrail()` mendefinisikan `applied = final != model_prediction`, jadi bila model sudah
memilih Poor, alasan tetap terkumpul tetapi flag tetap `false`. Klien yang memakai `applied` untuk
menonjolkan peringatan klinis akan melewatkannya.
**Saran:** rename ke `changed_label` atau tambah `guardrail.fired = reasons.length > 0`.
Diuji: `TC-API.5` (konsistensi) dan `TC-API.6` (flip Average→Poor, `applied=true`).

### F-02 — `/api/ml/*` terbuka tanpa autentikasi pada konfigurasi default (tinggi)

`TRAINING_TOKEN` kosong di `backend/.env` membuat `require_token` tidak pernah menolak:
`GET /api/ml/uploads` → 200, `POST /api/ml/upload` lolos sampai validasi isi (400, bukan 401),
sehingga `upload`, `train`, dan `promote` (mengganti model produksi) bisa dipanggil siapa pun.
**Saran:** wajibkan token saat `FLASK_DEBUG=false`, atau batasi endpoint ke loopback + rate limit.
Diuji: `TC-TR.7` (auto-skip bila token diisi).

### F-03 — `GET /api/predictions` tanpa token mengembalikan riwayat seluruh user (tinggi)

Tanpa header `Authorization`, `user_id` dianggap `NULL` sehingga query tanpa filter. Respons
memuat baris milik user lain lengkap dengan `user_id` dan `user_email`. Terbukti di run:
`curl /api/predictions?limit=3` → `user_email: user-a-...@example.com`.
**Saran:** tolak permintaan tanpa token (401) dan sediakan jalur admin terpisah.
Diuji: `TC-API.10`.

### F-04 — Notifikasi tidak pernah dibaca dari database (tinggi)

`notification_service.list_notifications()` memanggil `db.query(...)`, padahal `database/db.py`
hanya menyediakan `query_all`/`query_one`/`execute`/`execute_many`. `AttributeError` ditelan
`except Exception: pass`, sehingga endpoint **selalu** mengembalikan 3 notifikasi hardcoded
`DEFAULT_NOTIFICATIONS`. Bukti: baris `notifications` disisipkan langsung ke MySQL
(`title='UJI DB'`), `GET /api/notifications` tetap menjawab 3 judul default tanpa baris tersebut.
`mark_as_read()`/`mark_all_as_read()` juga selalu `success:true` karena `db.execute` tidak
memeriksa `rowcount`.
**Saran:** ganti `db.query` → `db.query_all`, dan kembalikan `rowcount > 0` pada operasi update.
Diuji: `TC-PR.4`, `TC-PR.5`.

### F-05 — Dataset kecil + undersample menghasilkan 500, bukan 400 (sedang)

Unggah 80 baris dengan `balance_strategy=undersample` dan `folds=2`:
`{"error":"training gagal: The test_size = 2 should be greater or equal to the number of classes = 3"}`
(HTTP 500). Setelah undersampling sisa baris terlalu sedikit untuk `train_test_split` stratify,
dan `ValueError` sklearn diteruskan apa adanya lewat `except Exception` di `training_routes.train`.
Catatan metodologi: untuk `undersample`, balancing diterapkan **sebelum** split sehingga distribusi
data uji ikut berubah — berbeda dari klaim docstring `_balance_training_data` ("data uji tetap murni"),
yang hanya benar untuk jalur `oversample`.
**Saran:** validasi `len(X) >= n_classes * (1/test_size)` setelah balancing dan kembalikan 400
dengan pesan yang bisa ditindak; pertimbangkan undersample hanya pada `X_train`.
Diuji: `TC-TR.8` (perilaku saat ini) dan `TC-TR.9` (jalur oversample benar: data uji utuh).

### F-06 — Tidak ada migrasi skema; login 500 pada database lama (tinggi)

`init_schema()` hanya `CREATE TABLE IF NOT EXISTS`. Database `sleepwise` yang sudah berisi data
tidak mendapat kolom baru (`is_banned`, `ban_reason`, `avatar_id`, dst.), sehingga
`SELECT ... is_banned FROM users` di `login()` melempar `Unknown column 'is_banned'` →
**`POST /api/auth/login` menjawab 500** dan seluruh fitur admin tidak bisa dipakai.
Di lingkungan uji ini diperbaiki dengan `ALTER TABLE users ADD COLUMN ...` manual (lihat bagian 2).
**Saran:** tambahkan langkah migrasi idempoten (cek `information_schema.COLUMNS` lalu `ALTER TABLE`)
di `init_schema()`, atau pakai Alembic.

### F-07 — Kredensial SMTP nyata tersimpan di `backend/.env.example` (tinggi, keamanan)

File yang dilacak git memuat `MAIL_PASSWORD=gmgx kdnl ezky qean` (App Password Gmail) dan
`MAIL_USERNAME=sleepw1s3@gmail.com`. Siapa pun yang punya akses repo bisa memakainya untuk
mengirim email atas nama akun tersebut.
**Saran:** segera revoke App Password tersebut di Google Account, ganti dengan placeholder kosong
di `.env.example`, dan bersihkan riwayat git bila repo publik.

### Catatan teknis (lingkungan, bukan cacat aplikasi)

- Browser Playwright harus sesuai versi paket; instalasi lama (`chromium-1254`) membuat semua test
  browser gagal "Executable doesn't exist" sampai `npx playwright install chromium`.
- `webServer.cwd` relatif (`"../backend"`) gagal di Windows (`'..' is not recognized`); konfigurasi
  memakai path absolut `path.resolve`.
- Vite hanya listen di `localhost`; `baseURL` memakai `http://localhost:5173`, health check backend
  memakai `127.0.0.1`.
- `forgot-password` mengembalikan 503 karena `MAIL_*`/`PUBLIC_BASE_URL` kosong di `.env` lokal;
  jalur sukses (kirim email) belum bisa diuji tanpa SMTP. Test otomatis skip bila status 202.

---

## 7. Rekomendasi Prioritas

1. **F-07** revoke App Password Gmail dan bersihkan `.env.example` — dampak langsung ke keamanan akun.
2. **F-03** wajibkan token pada `GET /api/predictions`; jangan kirim `user_email` ke klien.
3. **F-06** tambahkan migrasi skema otomatis, kalau tidak setiap deploy ke DB lama membuat login 500.
4. **F-02** aktifkan `TRAINING_TOKEN` (atau auth admin) untuk `upload/train/promote` di non-dev.
5. **F-04** perbaiki `db.query` → `db.query_all` agar notifikasi benar-benar dari MySQL.
6. **F-05** validasi ukuran dataset setelah balancing dan balikkan 400, plus tinjau urutan undersample.
7. **F-01** tambahkan flag `fired` pada objek `guardrail`.

---

## 8. Lampiran

| Artefak | Lokasi |
| --- | --- |
| Suite Playwright | `e2e/tests/*.spec.ts`, `e2e/playwright.config.ts` |
| Helper & fixture CSV | `e2e/tests/helpers.ts` |
| Log eksekusi | `e2e/run2.log` |
| Laporan HTML | `e2e/playwright-report/index.html` |
| Trace/screenshot kegagalan | `e2e/test-results/` (kosong pada run bersih) |
