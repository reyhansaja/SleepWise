import { expect, test } from "@playwright/test";
import { API, SEL, genericCsv, projectCsv, tinyCsv } from "./helpers";

test.describe("Upload dataset", () => {
  test("TC-UP.1 CSV skema proyek: ringkasan + preview 8 baris", async ({ page }) => {
    await page.goto("/");
    const [response] = await Promise.all([
      page.waitForResponse((r) => r.url().endsWith("/api/ml/upload") && r.request().method() === "POST"),
      page.locator(SEL.fileInput).setInputFiles(projectCsv(60)),
    ]);
    expect(response.status()).toBe(201);
    const body = await response.json();
    expect(body.project_schema).toBe(true);
    expect(body.rows).toBeGreaterThanOrEqual(20);

    const card = page.locator(SEL.cardDataset);
    await expect(card.getByText(`${body.rows} baris · ${body.columns.length} kolom`)).toBeVisible();
    await expect(card.getByText("skema proyek · siap produksi")).toBeVisible();
    await expect(card.getByText(`id: ${body.dataset_id}`)).toBeVisible();
    await expect(card.locator("tbody tr")).toHaveCount(8);
  });

  test("TC-UP.2 CSV tanpa skema proyek: target manual, tidak bisa diaktifkan", async ({ page }) => {
    await page.goto("/");
    await page.locator(SEL.fileInput).setInputFiles(genericCsv(40));
    await expect(page.locator(SEL.cardDataset).getByText("skema generik · tidak bisa diaktifkan")).toBeVisible();
    await expect(page.locator(SEL.targetSelect).first()).toBeVisible();
    await expect(page.locator(SEL.cardTrain).getByText("target manual")).toBeVisible();
  });

  test("TC-UP.3 CSV < 20 baris ditolak dengan pesan jelas", async ({ page }) => {
    await page.goto("/");
    const [response] = await Promise.all([
      page.waitForResponse((r) => r.url().endsWith("/api/ml/upload") && r.request().method() === "POST"),
      page.locator(SEL.fileInput).setInputFiles(tinyCsv(5)),
    ]);
    expect(response.status()).toBe(400);
    expect((await response.json()).error).toContain("minimal 20 baris");
    await expect(page.locator(SEL.alert)).toContainText("minimal 20 baris");
    await expect(page.locator(SEL.trainButton)).toBeDisabled();
  });

  test("TC-UP.4 file non-CSV ditolak", async ({ request }) => {
    const res = await request.post(`${API}/ml/upload`, {
      multipart: { file: { name: "catatan.txt", mimeType: "text/plain", buffer: Buffer.from("a,b\n1,2\n") } },
    });
    expect(res.status()).toBe(400);
    expect((await res.json()).error).toContain("Hanya file .csv");
  });

  test("TC-UP.5 endpoint /api/ml/uploads mencatat unggahan terakhir", async ({ page, request }) => {
    await page.goto("/");
    const [response] = await Promise.all([
      page.waitForResponse((r) => r.url().endsWith("/api/ml/upload") && r.request().method() === "POST"),
      page.locator(SEL.fileInput).setInputFiles(projectCsv(40)),
    ]);
    const uploaded = await response.json();
    const list = await (await request.get(`${API}/ml/uploads`)).json();
    const ids = list.data.map((item: { dataset_id: string }) => item.dataset_id);
    expect(ids).toContain(uploaded.dataset_id);
  });
});
