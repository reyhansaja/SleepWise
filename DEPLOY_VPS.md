# Deploy SleepWise ke VPS dengan Docker & Cloudflare Tunnel

Setup ini menjalankan **4 container** dalam satu jaringan Docker:
1. `mysql` (MySQL 8 dengan volume persisten `mysql_data`)
2. `backend` (Flask + Gunicorn + ML pipeline di port internal `5000`)
3. `web` (Nginx untuk Web Training React + reverse proxy `/api/` ke `backend:5000`)
4. `cloudflared` (Cloudflare Tunnel untuk port forwarding aman tanpa perlu membuka port publik di firewall VPS)

---

## 1. Buat Cloudflare Tunnel
1. Masuk ke **Cloudflare Zero Trust Dashboard** → **Networks** → **Tunnels** → **Create a tunnel**.
2. Pilih tipe **Cloudflared**, beri nama (mis. `sleepwise-vps`), lalu salin **Tunnel Token**.
3. Pada tab **Public Hostname**, tambahkan route:
   - **Subdomain / Domain**: `sleepwise.domainanda.com`
   - **Service Type**: `HTTP`
   - **URL**: `web:80` *(nama service Docker `web`)*
4. Simpan.

> Karena Nginx di container `web` sudah mem-proxy `/api/*` ke `backend:5000`, satu domain `https://sleepwise.domainanda.com` otomatis melayani **Web UI** (`/`) dan **Backend API** (`/api/*`) sekaligus dengan HTTPS dari Cloudflare.

---

## 2. Siapkan Environment di VPS
```bash
cp .env.docker.example .env.docker
nano .env.docker
```
Pastikan minimal mengisi:
- `CLOUDFLARE_TUNNEL_TOKEN`
- `PUBLIC_BASE_URL` (mis. `https://sleepwise.domainanda.com`)
- `MYSQL_PASSWORD`
- `SECRET_KEY`
- `TRAINING_TOKEN` (disarankan diisi agar halaman/API training terlindungi)

---

## 3. Build & Jalankan
```bash
docker compose --env-file .env.docker up -d --build
```

Cek status container & log:
```bash
docker compose ps
docker compose logs -f cloudflared backend
```

Uji endpoint kesehatan dari VPS:
```bash
curl http://127.0.0.1:8080/api/health
```
Lalu buka `https://sleepwise.domainanda.com` dari browser.

---

## 4. Arahkan Aplikasi Flutter ke VPS
Saat build/run Flutter, arahkan `API_BASE` ke domain Cloudflare Anda:
```bash
flutter build apk --release --dart-define=API_BASE=https://sleepwise.domainanda.com/api
```
