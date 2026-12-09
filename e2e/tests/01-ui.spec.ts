import { expect, test } from "@playwright/test";
import { API, SEL } from "./helpers";

test.describe("UI shell & navigasi", () => {
  test("TC-UI.1 tab ML Training menampilkan panel training", async ({ page }) => {
    await page.goto("/");
    await expect(page.locator(SEL.header)).toHaveText("SleepWise · ML Training");
    await expect(page.locator(SEL.cardDataset)).toBeVisible();
    await expect(page.locator(SEL.cardTrain)).toBeVisible();
    await expect(page.locator('section:has(h2:text-is("Pengaturan"))')).toBeVisible();
    await expect(page.locator("footer")).toContainText("Flask + scikit-learn + MySQL");
  });

  test("TC-UI.2 pill status mengikuti kontrak /api/health", async ({ page }) => {
    const [response] = await Promise.all([
      page.waitForResponse((r) => r.url().endsWith("/api/health")),
      page.goto("/"),
    ]);
    expect(response.status()).toBe(200);
    const health = await response.json();
    expect(health.service).toBe("SleepWise Backend");
    expect(health.status).toBe("ok");
    expect(health.models.length).toBeGreaterThan(0);

    await expect(page.getByText(health.database === "up" ? "MySQL up" : "MySQL down", { exact: true })).toBeVisible();
    await expect(page.getByText(`model aktif: ${health.selected_model}`, { exact: true })).toBeVisible();
  });

  test("TC-UI.3 training terkunci sebelum ada dataset", async ({ page }) => {
    await page.goto("/");
    await expect(page.locator(SEL.trainButton)).toBeDisabled();
    await expect(page.locator(SEL.cardTrain)).toContainText("Unggah dataset dulu.");
  });

  test("TC-UI.4 pilihan sampling data latih tersedia lengkap", async ({ page }) => {
    await page.goto("/");
    const select = page.locator(SEL.balanceSelect);
    await expect(select).toBeVisible();
    await expect(select.locator("option")).toHaveText([
      "Undersampling (ikuti kelas terkecil)",
      "Oversampling (seimbang)",
      "Tanpa balancing",
    ]);
    await expect(select).toHaveValue("undersample");
  });

  test("TC-UI.5 tab Manajemen User menampilkan form login admin", async ({ page }) => {
    await page.goto("/");
    await page.locator(SEL.navUsers).click();
    await expect(page.locator(SEL.header)).toHaveText("SleepWise · Manajemen User");
    await expect(page.locator(SEL.adminLoginCard)).toBeVisible();
    await expect(page.getByRole("button", { name: "Masuk sebagai Admin" })).toBeVisible();
    // pill model hanya relevan di tab ML
    await expect(page.getByText(/model aktif:/)).toHaveCount(0);
  });

  test("TC-UI.6 halaman tidak overflow horizontal di desktop", async ({ page }) => {
    await page.goto("/");
    const overflow = await page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth);
    expect(overflow).toBe(false);
  });

  test("TC-UI.7 endpoint tidak dikenal menjawab JSON 404", async ({ request }) => {
    const res = await request.get(`${API}/tidak-ada`);
    expect(res.status()).toBe(404);
    expect((await res.json()).error).toBe("endpoint tidak ditemukan");
  });
});
