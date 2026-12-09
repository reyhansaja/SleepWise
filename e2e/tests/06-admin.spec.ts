import { expect, test } from "@playwright/test";
import { ADMIN, API, SEL, registerUser, uniqueEmail } from "./helpers";

test.describe.configure({ mode: "serial" });

async function loginAdmin(page) {
  await page.goto("/");
  await page.locator(SEL.navUsers).click();
  await page.locator(SEL.adminEmail).fill(ADMIN.email);
  await page.locator(SEL.adminPassword).fill(ADMIN.password);
  await page.getByRole("button", { name: "Masuk sebagai Admin" }).click();
  await expect(page.locator('section:has(h2:text-is("Manajemen Akun Pengguna"))')).toBeVisible({ timeout: 20_000 });
}

test.describe("Manajemen user (admin)", () => {
  test("TC-AD.1 akun non-admin ditolak di form login admin", async ({ page, request }) => {
    const user = await registerUser(request, uniqueEmail("bukanadmin"));
    await page.goto("/");
    await page.locator(SEL.navUsers).click();
    await page.locator(SEL.adminEmail).fill(user.email);
    await page.locator(SEL.adminPassword).fill("Rahasia123!");
    await page.getByRole("button", { name: "Masuk sebagai Admin" }).click();

    await expect(page.locator(SEL.alert)).toContainText("role 'user'");
    await expect(page.locator(SEL.adminLoginCard)).toBeVisible();
    expect(await page.evaluate(() => localStorage.getItem("sleepwise.adminToken"))).toBeNull();
  });

  test("TC-AD.2 admin login -> dashboard, statistik, tabel user", async ({ page }) => {
    await loginAdmin(page);
    await expect(page.getByText(`Login sebagai Admin E2E (${ADMIN.email})`)).toBeVisible();
    for (const label of ["Total Akun", "Akun Aktif", "Akun Diblokir (Ban)"]) {
      await expect(page.getByText(label, { exact: true })).toBeVisible();
    }
    await expect(page.locator(SEL.adminTable).locator("tbody tr").first()).toBeVisible();
    await expect(page.locator(SEL.adminTable)).toContainText(ADMIN.email);
    await expect(page.locator(SEL.adminTable)).toContainText("Dilindungi"); // akun admin tak bisa diban
    expect(await page.evaluate(() => Boolean(localStorage.getItem("sleepwise.adminToken")))).toBe(true);
  });

  test("TC-AD.3 pencarian & filter status menyaring tabel", async ({ page, request }) => {
    const user = await registerUser(request, uniqueEmail("cariku"));
    await loginAdmin(page);

    await page.locator(SEL.adminSearch).fill(user.email);
    await expect(page.locator(SEL.adminTable).locator("tbody tr")).toHaveCount(1);
    await expect(page.locator(SEL.adminTable)).toContainText(user.email);

    await page.locator(SEL.adminSearch).fill("zzz-tidak-ada");
    await expect(page.getByText("Tidak ada data pengguna yang cocok dengan filter.")).toBeVisible();

    await page.locator(SEL.adminSearch).fill("");
    await page.getByRole("button", { name: "Diblokir", exact: true }).click();
    for (const row of await page.locator(SEL.adminTable).locator("tbody tr").all()) {
      await expect(row).toContainText("Diblokir");
    }
  });

  test("TC-AD.4 ban lewat UI -> user tidak bisa login dan alasan ditampilkan", async ({ page, request }) => {
    const user = await registerUser(request, uniqueEmail("banme"));
    await loginAdmin(page);

    const row = page.locator(SEL.adminTable).locator("tbody tr", { hasText: user.email });
    await row.getByRole("button", { name: "Ban", exact: true }).click();
    await expect(page.getByRole("heading", { name: "Blokir (Ban) Akun User" })).toBeVisible();
    await page.locator('input[placeholder*="Aktivitas spam"]').fill("Penyalahgunaan akun uji E2E");
    await page.getByRole("button", { name: "Konfirmasi Ban" }).click();

    await expect(page.locator(SEL.alert).first()).toContainText("berhasil diblokir");
    await expect(page.locator(SEL.adminTable).locator("tr", { hasText: user.email })).toContainText("Diblokir");

    const login = await request.post(`${API}/auth/login`, {
      data: { email: user.email, kata_sandi: "Rahasia123!" },
    });
    expect(login.status()).toBe(403);
    expect((await login.json()).error).toContain("Penyalahgunaan akun uji E2E");

    // token lama ikut tidak berlaku karena current_user() menolak akun ter-ban
    const me = await request.get(`${API}/auth/me`, { headers: { Authorization: `Bearer ${user.token}` } });
    expect(me.status()).toBe(401);
  });

  test("TC-AD.5 buka blokir lewat UI memulihkan akses login", async ({ page, request }) => {
    const user = await registerUser(request, uniqueEmail("unbanme"));
    const admin = await (await request.post(`${API}/auth/login`, { data: { email: ADMIN.email, kata_sandi: ADMIN.password } })).json();
    await request.patch(`${API}/admin/users/${user.id}/ban`, {
      data: { is_banned: true, ban_reason: "Uji unban" },
      headers: { Authorization: `Bearer ${admin.data.token}` },
    });

    await loginAdmin(page);
    await page.locator(SEL.adminSearch).fill(user.email);
    const row = page.locator(SEL.adminTable).locator("tbody tr", { hasText: user.email });
    await row.getByRole("button", { name: "Buka Blokir" }).click();
    await expect(page.locator(SEL.alert).first()).toContainText("berhasil dibuka");

    const login = await request.post(`${API}/auth/login`, {
      data: { email: user.email, kata_sandi: "Rahasia123!" },
    });
    expect(login.status()).toBe(200);
  });

  test("TC-AD.6 hapus akun lewat UI menghilangkan user dari daftar", async ({ page, request }) => {
    const user = await registerUser(request, uniqueEmail("deleteme"));
    await loginAdmin(page);

    await page.locator(SEL.adminSearch).fill(user.email);
    const row = page.locator(SEL.adminTable).locator("tbody tr", { hasText: user.email });
    await row.getByRole("button", { name: "Hapus" }).click();
    await expect(page.getByRole("heading", { name: "Hapus Akun Permanen?" })).toBeVisible();
    await page.getByRole("button", { name: "Ya, Hapus Permanen" }).click();

    await expect(page.locator(SEL.alert).first()).toContainText("berhasil dihapus");
    await page.locator(SEL.adminSearch).fill(user.email);
    await expect(page.getByText("Tidak ada data pengguna yang cocok dengan filter.")).toBeVisible();

    const login = await request.post(`${API}/auth/login`, {
      data: { email: user.email, kata_sandi: "Rahasia123!" },
    });
    expect(login.status()).toBe(401);
  });

  test("TC-AD.7 guard API admin: 401 tanpa token, 403 untuk user, admin dilindungi", async ({ request }) => {
    expect((await request.get(`${API}/admin/users`)).status()).toBe(401);

    const user = await registerUser(request, uniqueEmail("guard"));
    const asUser = await request.get(`${API}/admin/users`, { headers: { Authorization: `Bearer ${user.token}` } });
    expect(asUser.status()).toBe(403);
    expect((await asUser.json()).error).toContain("khusus admin");

    const admin = await (await request.post(`${API}/auth/login`, { data: { email: ADMIN.email, kata_sandi: ADMIN.password } })).json();
    const token = admin.data.token;
    const selfBan = await request.patch(`${API}/admin/users/${admin.data.id}/ban`, {
      data: { is_banned: true },
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(selfBan.status()).toBe(400);
    expect((await selfBan.json()).error).toContain("akun Anda sendiri");

    const selfDelete = await request.delete(`${API}/admin/users/${admin.data.id}`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(selfDelete.status()).toBe(400);
  });
});
