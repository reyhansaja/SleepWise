import { expect, test } from "@playwright/test";
import { API, PASSWORD, VALID_INPUT, registerUser, uniqueEmail } from "./helpers";

test.describe("Autentikasi, kebijakan kata sandi & reset", () => {
  test("TC-AU.1 registrasi lemah -> 400 dengan semua alasan kebijakan", async ({ request }) => {
    const res = await request.post(`${API}/auth/register`, {
      data: { nama_lengkap: "Al", email: "bukan-email", kata_sandi: "rahasia" },
    });
    expect(res.status()).toBe(400);
    const details = (await res.json()).details.join(" | ");
    expect(details).toContain("nama lengkap minimal 3 karakter");
    expect(details).toContain("format email tidak valid");
    expect(details).toContain("kata sandi minimal 8 karakter");
    expect(details).toContain("minimal 1 huruf besar");
    expect(details).toContain("minimal 1 angka");
    expect(details).toContain("minimal 1 karakter khusus");
  });

  test("TC-AU.2 kata sandi tanpa karakter khusus ditolak", async ({ request }) => {
    const res = await request.post(`${API}/auth/register`, {
      data: { nama_lengkap: "Budi Uji", email: uniqueEmail("nospecial"), kata_sandi: "Rahasia123" },
    });
    expect(res.status()).toBe(400);
    expect((await res.json()).details.join(" ")).toContain("minimal 1 karakter khusus");
  });

  test("TC-AU.3 email ganda -> 409", async ({ request }) => {
    const user = await registerUser(request, uniqueEmail("dup"));
    const res = await request.post(`${API}/auth/register`, {
      data: { nama_lengkap: "Pengguna E2E", email: user.email, kata_sandi: PASSWORD },
    });
    expect(res.status()).toBe(409);
    expect((await res.json()).error).toBe("email sudah terdaftar");
  });

  test("TC-AU.4 login benar mengembalikan token sah untuk /me", async ({ request }) => {
    const user = await registerUser(request, uniqueEmail("login"));
    const login = await request.post(`${API}/auth/login`, {
      data: { email: user.email, kata_sandi: PASSWORD },
    });
    expect(login.status()).toBe(200);
    const data = (await login.json()).data;
    expect(data.email).toBe(user.email);
    expect(data.role).toBe("user");

    const me = await request.get(`${API}/auth/me`, { headers: { Authorization: `Bearer ${data.token}` } });
    expect(me.status()).toBe(200);
    expect((await me.json()).data.email).toBe(user.email);
  });

  test("TC-AU.5 kata sandi salah -> 401 tanpa membocorkan akun", async ({ request }) => {
    const user = await registerUser(request, uniqueEmail("wrong"));
    const wrong = await request.post(`${API}/auth/login`, { data: { email: user.email, kata_sandi: "Salah123!" } });
    expect(wrong.status()).toBe(401);
    expect((await wrong.json()).error).toBe("email atau kata sandi salah");

    const ghost = await request.post(`${API}/auth/login`, {
      data: { email: "tidak-ada@example.com", kata_sandi: PASSWORD },
    });
    expect(ghost.status()).toBe(401);
    expect((await ghost.json()).error).toBe("email atau kata sandi salah");
  });

  test("TC-AU.6 token tidak valid / tanpa token -> 401", async ({ request }) => {
    expect((await request.get(`${API}/auth/me`)).status()).toBe(401);
    const bad = await request.get(`${API}/auth/me`, { headers: { Authorization: "Bearer palsu.token.xxx" } });
    expect(bad.status()).toBe(401);
    expect((await bad.json()).error).toContain("token tidak valid");
  });

  test("TC-AU.7 endpoint lama /api/auth/users sudah dihapus (pindah ke /api/admin/users)", async ({ request }) => {
    const user = await registerUser(request, uniqueEmail("rbac"));
    const res = await request.get(`${API}/auth/users`, { headers: { Authorization: `Bearer ${user.token}` } });
    expect(res.status()).toBe(404);
    // guard admin sebenarnya diuji di TC-AD.7 (/api/admin/users -> 403 untuk role user)
  });

  test("TC-AU.8 riwayat prediksi terisolasi antar user", async ({ request }) => {
    const a = await registerUser(request, uniqueEmail("user-a"));
    const b = await registerUser(request, uniqueEmail("user-b"));
    const created = await (
      await request.post(`${API}/predictions`, {
        data: VALID_INPUT,
        headers: { Authorization: `Bearer ${a.token}` },
      })
    ).json();
    expect(created.stored).toBe(true);

    const historyA = await (await request.get(`${API}/predictions?limit=100`, { headers: { Authorization: `Bearer ${a.token}` } })).json();
    const historyB = await (await request.get(`${API}/predictions?limit=100`, { headers: { Authorization: `Bearer ${b.token}` } })).json();
    expect(historyA.data.map((r: { id: number }) => r.id)).toContain(created.id);
    expect(historyB.data.map((r: { id: number }) => r.id)).not.toContain(created.id);
    expect(created.input.user_id).toBe(a.id);
  });

  test("TC-AU.9 forgot-password: format email salah -> 400", async ({ request }) => {
    const res = await request.post(`${API}/auth/forgot-password`, { data: { email: "bukan-email" } });
    expect(res.status()).toBe(400);
    expect((await res.json()).error).toBe("format email tidak valid");
  });

  test("TC-AU.10 forgot-password untuk email tak terdaftar tidak membocorkan akun", async ({ request }) => {
    // Email unik yang tidak pernah didaftarkan: backend keluar lebih awal sebelum mengirim
    // email, jadi jalur ini aman dipanggil tanpa mengirim surel sungguhan.
    const res = await request.post(`${API}/auth/forgot-password`, { data: { email: uniqueEmail("forgot") } });
    const body = await res.json();
    // SMTP belum dikonfigurasi -> 503; sudah dikonfigurasi -> 202 dengan pesan generik.
    expect([202, 503]).toContain(res.status());
    if (res.status() === 503) {
      expect(body.error).toContain("belum dikonfigurasi");
    } else {
      expect(body.message).toBe("Jika email terdaftar, tautan reset akan dikirim.");
      expect(body).not.toHaveProperty("data");
    }
  });

  test("TC-AU.11 halaman reset dengan token palsu -> 400 HTML yang ramah", async ({ request }) => {
    const res = await request.get(`${API}/auth/reset-password?token=palsu`);
    expect(res.status()).toBe(400);
    expect(res.headers()["content-type"]).toContain("text/html");
    const html = await res.text();
    expect(html).toContain("Tautan tidak valid atau sudah kedaluwarsa");
    expect(html).not.toContain("palsu"); // token tidak dipantulkan balik
  });

  test("TC-AU.12 login Google dengan token palsu tidak pernah diterima", async ({ request }) => {
    const res = await request.post(`${API}/auth/google`, { data: { id_token: "abc" } });
    const body = await res.json();
    // Dua konfigurasi sah: GOOGLE_CLIENT_ID kosong -> 503; terisi -> verifikasi Google -> 401.
    expect([401, 503]).toContain(res.status());
    if (res.status() === 503) {
      expect(body.error).toContain("belum dikonfigurasi");
    } else {
      expect(body.error).toContain("token Google tidak valid");
    }
  });
});
