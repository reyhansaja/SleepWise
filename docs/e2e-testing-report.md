# Laporan E2E Testing — SleepWise

**Tanggal eksekusi:** 9 Desember 2026, 15:26 WIB (SEAST)
**Commit yang diuji:** `592ab62` (`e2e`, di atas `f6cc883` — Merge PR #27 `fix-register-password`)
**Aplikasi:** SleepWise — Flask + scikit-learn + MySQL (API) dan React + Vite + Tailwind (web: ML Training & Manajemen User)
**Alat uji:** Playwright Test 1.65.2, Chromium headless 159.0.8154.6

---

## 1. Ringkasan Hasil

| Metrik | Nilai |
| --- | --- |
| Total test case | **58** |
| Lulus | **58** |
| Gagal | 0 |
| Dilewati (skip) | 0 |
| Flaky | 0 |
| Waktu eksekusi | **55,9 detik** (server dinyalakan otomatis dari kondisi mati) |
| Spec file | 7 |

Hasil lengkap: `e2e/run-final.log`, laporan HTML interaktif: `e2e/playwright-report/index.html`
(`cd e2e && npm run test:report`).

Run dimulai dari kondisi **tidak ada server** (port 5000 dan 5173 kosong) dan **database
`sleepwise` yang baru dibuat ulang dari `schema.sql` lama** — kolom profil `users` dan akun admin
seed tidak ada. Playwright menyalakan backend + Vite dan menyiapkan database lewat `globalSetup`,
jadi hasil ini membuktikan `npm test` jalan satu perintah dari kondisi bersih. Tidak ada mock:
upload CSV, training dua model dengan balancing, penyimpanan MySQL, registrasi/login,
ban/unban/hapus akun lewat UI admin, dan inferensi model semuanya nyata.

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
| google-auth | dipasang manual (`pip install "google-auth[requests]"`) |
| MySQL | 8.0.30 (database `sleepwise`, 16 user saat run dimulai) |
| Dataset uji | `ml/data/raw/Sleep_health_and_lifestyle_dataset.csv` (374 baris, 13 kolom) |
| Model aktif | dibaca dinamis dari `/api/health` |
| `GOOGLE_CLIENT_ID` | **terisi** di `backend/.env` |
| `MAIL_HOST` / `MAIL_USERNAME` / `PUBLIC_BASE_URL` | **terisi** di `backend/.env` |
| `TRAINING_TOKEN` | kosong |

### Penyiapan otomatis (`globalSetup`)

Suite tidak lagi bergantung pada langkah manual. Sebelum test pertama,
`e2e/global-setup.ts` menjalankan `e2e/scripts/ensure_db.py` yang:

1. menambahkan kolom `users` yang belum ada (`username`, `birth_date`, `gender`, `occupation`,
   `avatar_id`, `is_banned`, `banned_at`, `ban_reason`) — idempoten, aman diulang;
2. membuat/menyegarkan akun admin seed `admin-e2e@sleepwise.test` / `AdminE2e123!` (role `admin`,
   tidak ter-ban). Bisa diganti lewat `E2E_ADMIN_EMAIL` / `E2E_ADMIN_PASSWORD`.

Log run ini membuktikan mekanismenya bekerja pada DB yang baru di-reset:

```text
[e2e] kolom users.username ditambahkan
[e2e] kolom users.birth_date ditambahkan
[e2e] kolom users.gender ditambahkan
[e2e] kolom users.occupation ditambahkan
[e2e] kolom users.avatar_id ditambahkan
[e2e] akun admin admin-e2e@sleepwise.test disiapkan ulang (id 21)
```

Satu prasyarat yang tetap manual: `pip install "google-auth[requests]"` — `backend/routes/auth_routes.py`
mengimpor `google.auth`, tanpa paket ini backend gagal start.

Konfigurasi uji: `workers: 1`, `fullyParallel: false` (satu server Flask dev + MySQL lokal),
timeout test 180 detik, `actionTimeout` 20 detik, `trace: on-first-retry`,
`screenshot: only-on-failure`. Fixture user dibuat lewat `APIRequestContext` terpisah agar sesi
halaman tidak ikut login.

---

## 3. Cakupan Pengujian

| Spec | Fokus | TC |
| --- | --- | --- |
| `01-ui.spec.ts` | Shell UI, tab ML Training ↔ Manajemen User, pill health, guard, pilihan balancing, 404 JSON | 7 |
| `02-upload.spec.ts` | Upload CSV skema proyek/generik, CSV < 20 baris, file non-CSV, riwayat upload | 5 |
| `03-training.spec.ts` | Training DT+RF lewat UI, strategi balancing (undersample/oversample/invalid), riwayat run, guard endpoint `/api/ml/*` | 9 |
| `04-predictions-api.spec.ts` | Validasi payload, guardrail klinis, riwayat/detail/rekomendasi, 404/405, akses tanpa token | 10 |
| `05-auth.spec.ts` | Kebijakan kata sandi, registrasi/login/token, isolasi riwayat, forgot-password, halaman reset, Google login | 12 |
| `06-admin.spec.ts` | Login admin, dashboard statistik, pencarian/filter, ban/unban/hapus akun lewat UI, guard API admin | 7 |
| `07-profile-notifications.spec.ts` | Profil GET/POST + validasi, keunikan username, daftar notifikasi, tandai dibaca, pengaturan notifikasi | 8 |

---

## 4. Cara Menjalankan

```bash
cd C:/code/sleepwise/SleepWise/e2e
npm install
npx playwright install chromium
npm test                # globalSetup + backend + vite otomatis
npm run test:headed     # melihat browser
npm run test:ui         # mode UI Playwright
npm run test:report     # buka laporan HTML
```

Prasyarat: MySQL (laragon) hidup, `.venv` berisi dependensi backend termasuk `google-auth`, dan
`ml/models/selected_pipeline.joblib` ada. Kolom `users` serta akun admin **tidak** perlu disiapkan
manual — `globalSetup` menanganinya. Di cmd.exe pakai backslash (`.venv\Scripts\python.exe`),
di bash/MSYS pakai slash.

---

## 5. Tabel Hasil Test Case

| No | ID | Skenario | Aksi | Hasil yang Diharapkan | Status | Durasi |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | TC-UI.1 | Tab ML Training | Buka `/` | Header `SleepWise · ML Training`, panel Dataset/Konfigurasi/Pengaturan, footer tampil | Lulus | 799ms |
| 2 | TC-UI.2 | Pill status dari `/api/health` | Buka `/` sambil menangkap response health | Pill `MySQL up` & `model aktif: <model>` sama dengan JSON | Lulus | 646ms |
| 3 | TC-UI.3 | Guard sebelum upload | Buka `/` tanpa dataset | Tombol Mulai Training disabled + teks 'Unggah dataset dulu.' | Lulus | 579ms |
| 4 | TC-UI.4 | Pilihan sampling data latih | Buka `/`, periksa select | Tiga opsi undersample/oversample/none, default `undersample` | Lulus | 540ms |
| 5 | TC-UI.5 | Tab Manajemen User | Klik tab 'Manajemen User' | Header berubah, form Login Admin tampil, pill model aktif hilang | Lulus | 675ms |
| 6 | TC-UI.6 | Layout desktop | Viewport 1280x720 | `scrollWidth <= innerWidth` (tidak overflow) | Lulus | 642ms |
| 7 | TC-UI.7 | 404 JSON | GET `/api/tidak-ada` | 404 `{"error":"endpoint tidak ditemukan"}` | Lulus | 28ms |
| 8 | TC-UP.1 | Upload CSV skema proyek | Unggah 60 baris dataset SleepWise | 201, `project_schema:true`, badge 'skema proyek · siap produksi', preview 8 baris | Lulus | 755ms |
| 9 | TC-UP.2 | Upload CSV skema generik | Unggah CSV `fitur_a,fitur_b,target` | Badge 'skema generik · tidak bisa diaktifkan', select target manual muncul | Lulus | 897ms |
| 10 | TC-UP.3 | CSV < 20 baris | Unggah 5 baris | 400 'minimal 20 baris', alert tampil, tombol training tetap disabled | Lulus | 794ms |
| 11 | TC-UP.4 | File non-CSV | POST `/api/ml/upload` file .txt | 400 'Hanya file .csv yang diterima' | Lulus | 18ms |
| 12 | TC-UP.5 | Riwayat upload | Upload lalu GET `/api/ml/uploads` | `dataset_id` hasil upload ada di daftar | Lulus | 888ms |
| 13 | TC-TR.1 | Training penuh via UI | Unggah 200 baris, pilih undersample, n_estimators=20, folds=2, klik Mulai Training | 201, DT+RF, `balance_strategy=undersample`, kelas Average=Good setelah balancing, panel hasil + confusion matrix 3x3, tombol Aktifkan aktif | Lulus | 13.1s |
| 14 | TC-TR.2 | balance_strategy tak dikenal | POST train `balance_strategy=smote` | 400 menyebut `balance_strategy` | Lulus | 87ms |
| 15 | TC-TR.3 | Buka ulang run | Klik `detail` pada run terakhir di riwayat | Panel hasil memuat run_id yang sama | Lulus | 1.0s |
| 16 | TC-TR.4 | Train dataset palsu | POST train `dataset_id=tidakada1234` | 400 'Dataset tidak ditemukan' | Lulus | 16ms |
| 17 | TC-TR.5 | Promote run palsu | POST `/api/ml/runs/<palsu>/promote` | 400, `selected_model` tidak berubah | Lulus | 50ms |
| 18 | TC-TR.6 | Detail run palsu | GET `/api/ml/runs/<palsu>` | 404 'run tidak ditemukan' | Lulus | 10ms |
| 19 | TC-TR.7 | Otorisasi endpoint training | GET `/api/ml/uploads` + POST upload tanpa token | Lolos otorisasi (200/400 validasi) karena `TRAINING_TOKEN` kosong → temuan F-02 | Lulus | 67ms |
| 20 | TC-TR.8 | Undersample dataset kecil | Unggah 80 baris + undersample, folds 2 | 500 'training gagal: The test_size = 2 should be greater or equal to the number of classes = 3' → temuan F-05 | Lulus | 50ms |
| 21 | TC-TR.9 | Oversample | Unggah 200 baris + oversample | 201, `train_distribution_after` seragam, `dataset_distribution_after` = sebelum (data uji utuh) | Lulus | 6.3s |
| 22 | TC-API.1 | Prediksi input valid | POST payload sehat | 201, label Good/Average/Poor, confidence > 0, tersimpan, `blood_pressure` dipecah | Lulus | 114ms |
| 23 | TC-API.2 | Field wajib hilang | POST `{gender}` saja | 400 + `details` menyebut `systolic_bp` | Lulus | 35ms |
| 24 | TC-API.3 | Nilai di luar batas | `stress_level=99` | 400 menyebut `stress_level` | Lulus | 37ms |
| 25 | TC-API.4 | Kategori BMI asing | `bmi_category=Gemuk` | 400 menyebut `bmi_category` | Lulus | 37ms |
| 26 | TC-API.5 | Guardrail input ekstrem | tidur 4.5 jam, stres 10, HR 108, TD 162/104 | Label Poor, >=4 alasan, rekomendasi peringatan_klinis/stres/tekanan_darah/detak_jantung, `applied` = (label berubah) → F-01 | Lulus | 118ms |
| 27 | TC-API.6 | Guardrail mengubah label | Payload sehat, tidur 4.9 jam | model_prediction bukan Poor, prediction Poor, `applied=true` | Lulus | 116ms |
| 28 | TC-API.7 | Konsistensi riwayat/detail/rekomendasi | POST lalu GET riwayat, detail, recommendations | Baris riwayat cocok, detail 200, rekomendasi lengkap | Lulus | 240ms |
| 29 | TC-API.8 | Prediksi tak dikenal | GET `/api/predictions/99999999` | 404 'prediksi tidak ditemukan' | Lulus | 45ms |
| 30 | TC-API.9 | Metode salah | DELETE `/api/predictions` | 405 JSON 'method tidak diizinkan' | Lulus | 8ms |
| 31 | TC-API.10 | Riwayat tanpa token | User terdaftar POST prediksi, lalu GET `/api/predictions?limit=50` tanpa Authorization | 200 dan baris tersebut terkirim lengkap dengan `user_email` milik user → F-03 | Lulus | 233ms |
| 32 | TC-AU.1 | Registrasi lemah | nama 2 char, email salah, sandi `rahasia` | 400 dengan 6 alasan (nama, email, panjang, huruf besar, angka, karakter khusus) | Lulus | 10ms |
| 33 | TC-AU.2 | Sandi tanpa karakter khusus | `Rahasia123` | 400 'minimal 1 karakter khusus' | Lulus | 7ms |
| 34 | TC-AU.3 | Email ganda | Register dua kali | 201 lalu 409 'email sudah terdaftar' | Lulus | 176ms |
| 35 | TC-AU.4 | Login + token | Register, login, GET `/auth/me` | Token sah, email sama, role user | Lulus | 290ms |
| 36 | TC-AU.5 | Login salah | Sandi salah & email tak terdaftar | Keduanya 401 dengan pesan identik | Lulus | 291ms |
| 37 | TC-AU.6 | Token tidak valid | `/auth/me` tanpa header & Bearer palsu | Keduanya 401 | Lulus | 15ms |
| 38 | TC-AU.7 | Endpoint lama `/api/auth/users` | GET sebagai user login | 404 (endpoint dipindah ke `/api/admin/users`) | Lulus | 165ms |
| 39 | TC-AU.8 | Isolasi riwayat antar user | User A POST prediksi, bandingkan riwayat A & B | Hanya A melihat; `user_id` dari token | Lulus | 462ms |
| 40 | TC-AU.9 | Forgot-password email salah | POST email `bukan-email` | 400 'format email tidak valid' | Lulus | 16ms |
| 41 | TC-AU.10 | Forgot-password email tak terdaftar | POST email unik yang belum pernah didaftarkan | 202 dengan pesan generik (SMTP aktif) atau 503 bila SMTP kosong; tidak ada disclosure akun, tidak mengirim surel | Lulus | 44ms |
| 42 | TC-AU.11 | Halaman reset token palsu | GET `/auth/reset-password?token=palsu` | 400 HTML ramah, token tidak dipantulkan balik | Lulus | 45ms |
| 43 | TC-AU.12 | Login Google token palsu | POST `/auth/google` `id_token=abc` | Tidak pernah 200: 401 'token Google tidak valid' (client ID terisi) atau 503 'belum dikonfigurasi' | Lulus | 212ms |
| 44 | TC-AD.1 | Non-admin di form admin | Login user biasa di tab Manajemen User | Alert role 'user', form tetap, `sleepwise.adminToken` tidak tersimpan | Lulus | 1.1s |
| 45 | TC-AD.2 | Login admin | Login akun admin seed | Dashboard, statistik Total/Aktif/Diblokir, tabel user, baris admin 'Dilindungi', token tersimpan | Lulus | 1.1s |
| 46 | TC-AD.3 | Cari & filter | Cari email user, cari string acak, filter Diblokir | 1 baris, empty state, semua baris berstatus Diblokir | Lulus | 1.6s |
| 47 | TC-AD.4 | Ban lewat UI | Klik Ban, isi alasan, Konfirmasi Ban | Alert sukses, status Diblokir; login user 403 dengan alasan; token lama 401 | Lulus | 2.0s |
| 48 | TC-AD.5 | Buka blokir lewat UI | Ban via API lalu klik Buka Blokir | Alert sukses, login kembali 200 | Lulus | 1.5s |
| 49 | TC-AD.6 | Hapus akun lewat UI | Klik Hapus, konfirmasi | Alert sukses, user hilang dari daftar, login 401 | Lulus | 1.4s |
| 50 | TC-AD.7 | Guard API admin | GET `/api/admin/users` tanpa token / sebagai user; ban & delete akun sendiri | 401, 403 'khusus admin', 400 'akun Anda sendiri' | Lulus | 344ms |
| 51 | TC-PR.1 | GET profil | Tanpa token lalu dengan token | 401 lalu 200 dengan email, avatar default, username kosong | Lulus | 182ms |
| 52 | TC-PR.2 | POST profil | Update nama, username, tanggal lahir, gender, pekerjaan, avatar | 200, field tersimpan dan terbaca ulang | Lulus | 279ms |
| 53 | TC-PR.3 | Validasi profil | gender 'Robot', tanggal '04-05-1999' | 400 'jenis kelamin ...' dan 400 'YYYY-MM-DD' | Lulus | 255ms |
| 54 | TC-PR.4 | Daftar notifikasi | GET `/api/notifications` | 3 notifikasi default (digital_sunset, bedtime_streak, circadian_milestone) | Lulus | 11ms |
| 55 | TC-PR.5 | Tandai dibaca | POST `/{id}/read` dan `/read-all` | 200 `success:true` | Lulus | 93ms |
| 56 | TC-PR.6 | Pengaturan notifikasi | PUT lalu GET `/api/notifications/settings` | Nilai kembali sama dengan payload | Lulus | 213ms |
| 57 | TC-PR.7 | Login ulang | Login dengan sandi hasil registrasi | 200 | Lulus | 275ms |
| 58 | TC-PR.8 | Username tidak unik | Dua akun berbeda set `username` yang sama lewat `POST /api/auth/profile` | Keduanya 200 dan username identik tersimpan → temuan F-08 (tidak ada UNIQUE KEY) | Lulus | 488ms |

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
memuat baris milik user lain lengkap dengan `user_id` dan `user_email`. Dibuktikan deterministik
pada run ini: user baru mendaftar, menyimpan satu prediksi, lalu permintaan **anonim** memuat baris
itu beserta emailnya.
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

### F-06 — Tidak ada migrasi skema; login 500 pada database lama (tinggi) — terbukti dua kali

`init_schema()` hanya `CREATE TABLE IF NOT EXISTS`. Database `sleepwise` yang sudah berisi data
tidak mendapat kolom baru (`is_banned`, `ban_reason`, `avatar_id`, `username`, dst.), sehingga
`SELECT ... is_banned FROM users` di `login()` melempar `Unknown column 'is_banned'` →
**`POST /api/auth/login` menjawab 500** dan seluruh fitur admin tidak bisa dipakai.

Dua kejadian nyata di lingkungan uji:
1. DB lama (sebelum PR #27) → login 500 sampai `ALTER TABLE` dijalankan manual.
2. DB dibuat ulang dari `schema.sql` versi lama saat sesi ini → kolom `username`, `birth_date`,
   `gender`, `occupation`, `avatar_id` hilang, akun admin seed hilang, dan **5 test langsung
   gagal** (`TC-API.10`, `TC-AD.2`, `TC-PR.1`, `TC-PR.2`, `TC-PR.8`) sebelum suite menyiapkan DB
   sendiri.

Pola ini persis yang akan terjadi saat deploy ke server dengan data lama.
**Saran:** tambahkan migrasi idempoten di `init_schema()` (cek `information_schema.COLUMNS` lalu
`ALTER TABLE`), atau pakai Alembic. Perbaikan sementara sudah diterapkan di sisi test
(`e2e/scripts/ensure_db.py`) — itu menutupi gejala, bukan menyembuhkan aplikasinya.

### F-07 — Kredensial SMTP nyata tersimpan di `backend/.env.example` (tinggi, keamanan)

File yang dilacak git memuat `MAIL_PASSWORD=gmgx kdnl ezky qean` (App Password Gmail) dan
`MAIL_USERNAME=sleepw1s3@gmail.com`. Siapa pun yang punya akses repo bisa memakainya untuk
mengirim email atas nama akun tersebut. `.env` lokal memakai kredensial yang sama, sehingga
`forgot-password` benar-benar mengirim surel bila emailnya terdaftar.
**Saran:** segera revoke App Password tersebut di Google Account, ganti dengan placeholder kosong
di `.env.example`, dan bersihkan riwayat git bila repo publik.

### F-08 — `users.username` tanpa constraint UNIQUE (sedang)

`SHOW INDEX FROM users` tidak memuat index pada kolom `username`. Terbukti lewat API: dua akun
berbeda masing-masing `POST /api/auth/profile` dengan `username` yang sama → keduanya `200` dan
nilai identik tersimpan. Username tidak bisa dipakai sebagai identitas unik (mention, URL profil,
pencarian).
**Saran:** tambahkan `UNIQUE KEY uq_users_username (username)` dan tangani duplikat sebagai 409,
atau hentikan pemakaian username sebagai identitas.
Diuji: `TC-PR.8`.

### Catatan teknis (lingkungan, bukan cacat aplikasi)

- **`page.waitForResponse` mewarisi `actionTimeout` (20 s)**, bukan `timeout` test. `TC-TR.1` pada
  run-run sebelumnya butuh 13–29 detik (cold start sklearn), sehingga test gagal timeout dengan
  default. Perbaikan: `waitForResponse(..., { timeout: 120_000 })` dan `n_estimators=20`.
- Browser Playwright harus sesuai versi paket; instalasi lama (`chromium-1254`) membuat semua test
  browser gagal "Executable doesn't exist" sampai `npx playwright install chromium`.
- `webServer.cwd` relatif (`"../backend"`) gagal di Windows (`'..' is not recognized`); konfigurasi
  memakai path absolut `path.resolve`.
- Vite hanya listen di `localhost`; `baseURL` memakai `http://localhost:5173`, health check backend
  memakai `127.0.0.1`.
- Test yang bergantung konfigurasi (`TC-AU.10` forgot-password, `TC-AU.12` Google login) menegosiasi
  dua cabang sah (SMTP/Client ID terisi vs kosong) alih-alih di-skip, supaya suite tetap hijau di
  mesin mana pun tanpa menyembunyikan perilaku.
- `TC-AU.10` memakai email yang belum pernah didaftarkan: backend keluar lebih awal sebelum mengirim
  surel, jadi test tidak mengirim email sungguhan.

---

## 7. Rekomendasi Prioritas

1. **F-07** revoke App Password Gmail dan bersihkan `.env.example` — dampak langsung ke keamanan akun.
2. **F-06** tambahkan migrasi skema otomatis — sudah dua kali menyebabkan login 500 / test gagal.
3. **F-03** wajibkan token pada `GET /api/predictions`; jangan kirim `user_email` ke klien.
4. **F-02** aktifkan `TRAINING_TOKEN` (atau auth admin) untuk `upload/train/promote` di non-dev.
5. **F-04** perbaiki `db.query` → `db.query_all` agar notifikasi benar-benar dari MySQL.
6. **F-05** validasi ukuran dataset setelah balancing dan balikkan 400, plus tinjau urutan undersample.
7. **F-08** tambahkan `UNIQUE KEY` pada `users.username` (atau hentikan pemakaiannya sebagai identitas).
8. **F-01** tambahkan flag `fired` pada objek `guardrail`.

---

## 8. Lampiran

| Artefak | Lokasi |
| --- | --- |
| Suite Playwright | `e2e/tests/*.spec.ts`, `e2e/playwright.config.ts` |
| Penyiapan DB otomatis | `e2e/global-setup.ts`, `e2e/scripts/ensure_db.py` |
| Helper & fixture CSV | `e2e/tests/helpers.ts` |
| Log eksekusi | `e2e/run-final.log` |
| Laporan HTML | `e2e/playwright-report/index.html` |
| Trace/screenshot kegagalan | `e2e/test-results/` (kosong pada run bersih) |
