import { expect, test } from "@playwright/test";
import { API, SEL, projectCsv, setNumberField } from "./helpers";

test.describe.configure({ mode: "serial" });

test.describe("Training & hasil", () => {
  test("TC-TR.1 latih DT + RF lewat UI, hasil + distribusi kelas tampil", async ({ page }) => {
    await page.goto("/");
    await page.locator(SEL.fileInput).setInputFiles(projectCsv(200));
    await expect(page.locator(SEL.cardDataset).getByText("skema proyek · siap produksi")).toBeVisible();

    await page.locator(SEL.balanceSelect).selectOption("undersample");
    await setNumberField(page, "n_estimators", "20");
    await setNumberField(page, "folds (CV)", "2");

    const [response] = await Promise.all([
      // training nyata butuh 8-15 detik; waitForResponse mewarisi actionTimeout 20s -> beri timeout sendiri
      page.waitForResponse(
        (r) => r.url().endsWith("/api/ml/train") && r.request().method() === "POST",
        { timeout: 120_000 },
      ),
      page.locator(SEL.trainButton).click(),
    ]);
    expect(response.status()).toBe(201);
    const run = await response.json();
    expect(run.servable).toBe(true);
    expect(Object.keys(run.models).sort()).toEqual(["decision_tree", "random_forest"]);
    expect(run.split.balance_strategy).toBe("undersample");
    expect(run.split.dataset_distribution_after.Average).toBe(run.split.dataset_distribution_after.Good);

    const results = page.locator('section:has(h2:text-is("3 · Hasil Training"))');
    await expect(results).toBeVisible({ timeout: 120_000 });
    await expect(results).toContainText(`Run ${run.run_id}`);
    await expect(results.getByText("Random Forest", { exact: true }).first()).toBeVisible();
    await expect(results.getByText("Decision Tree", { exact: true }).first()).toBeVisible();
    await expect(results.locator("table").first().locator("tbody tr")).toHaveCount(3);
    await expect(results.getByRole("button", { name: /Aktifkan Random Forest/ })).toBeEnabled();
    await expect(page.locator(SEL.runsTable).getByText(run.run_id).first()).toBeVisible();
  });

  test("TC-TR.2 balance_strategy tidak valid ditolak", async ({ request }) => {
    const upload = await request.post(`${API}/ml/upload`, {
      multipart: { file: { name: "p.csv", mimeType: "text/csv", buffer: (await import("node:fs")).readFileSync(projectCsv(40)) } },
    });
    const dataset = await upload.json();
    const res = await request.post(`${API}/ml/train`, {
      data: { dataset_id: dataset.dataset_id, params: { balance_strategy: "smote", folds: 2 } },
      timeout: 120_000,
    });
    expect(res.status()).toBe(400);
    expect((await res.json()).error).toContain("balance_strategy");
  });

  test("TC-TR.3 riwayat run bisa dibuka ulang lewat tombol detail", async ({ page, request }) => {
    const runs = await (await request.get(`${API}/ml/runs?limit=1`)).json();
    expect(runs.count).toBeGreaterThan(0);
    const runId = runs.data[0].run_id;

    await page.goto("/");
    const row = page.locator(SEL.runsTable).locator("tr", { hasText: runId }).first();
    await expect(row).toBeVisible();
    await row.getByRole("button", { name: "detail" }).click();
    await expect(page.locator('section:has(h2:text-is("3 · Hasil Training"))')).toContainText(`Run ${runId}`);
  });

  test("TC-TR.4 train menolak dataset_id tak dikenal", async ({ request }) => {
    const res = await request.post(`${API}/ml/train`, {
      data: { dataset_id: "tidakada1234", params: {} },
      timeout: 120_000,
    });
    expect(res.status()).toBe(400);
    expect((await res.json()).error).toContain("tidak ditemukan");
  });

  test("TC-TR.5 promote run tak dikenal ditolak, model aktif tidak berubah", async ({ request }) => {
    const before = await (await request.get(`${API}/health`)).json();
    const res = await request.post(`${API}/ml/runs/20200101000000-abcdef/promote`, {
      data: { model_key: "random_forest" },
    });
    expect(res.status()).toBe(400);
    const after = await (await request.get(`${API}/health`)).json();
    expect(after.selected_model).toBe(before.selected_model);
  });

  test("TC-TR.6 detail run tak dikenal menjawab 404", async ({ request }) => {
    const res = await request.get(`${API}/ml/runs/20200101000000-abcdef`);
    expect(res.status()).toBe(404);
    expect((await res.json()).error).toBe("run tidak ditemukan");
  });

  test("TC-TR.7 endpoint training terbuka tanpa X-Training-Token", async ({ request }) => {
    // defect F-02: proteksi /api/ml/* hanya aktif bila TRAINING_TOKEN diisi.
    const list = await request.get(`${API}/ml/uploads`);
    test.skip(list.status() === 401, "TRAINING_TOKEN diisi; endpoint memang diproteksi");
    expect(list.status()).toBe(200);
    const upload = await request.post(`${API}/ml/upload`, {
      multipart: { file: { name: "tanpa-token.csv", mimeType: "text/csv", buffer: Buffer.from("a,b\n1,2\n") } },
    });
    expect(upload.status()).toBe(400);
    expect((await upload.json()).error).toContain("minimal 20 baris");
  });

  test("TC-TR.8 undersample pada dataset kecil: error sklearn bocor sebagai 500", async ({ request }) => {
    // defect F-05: setelah undersampling sisa baris bisa < 3*test_size, sklearn melempar
    // ValueError dan route mengembalikannya sebagai 500 "training gagal: ..." (seharusnya 400
    // dengan pesan "dataset terlalu kecil setelah balancing").
    const fs = await import("node:fs");
    const upload = await request.post(`${API}/ml/upload`, {
      multipart: { file: { name: "kecil.csv", mimeType: "text/csv", buffer: fs.readFileSync(projectCsv(80)) } },
    });
    const dataset = await upload.json();
    const res = await request.post(`${API}/ml/train`, {
      data: { dataset_id: dataset.dataset_id, params: { balance_strategy: "undersample", folds: 2, n_estimators: 20 } },
      timeout: 120_000,
    });
    expect(res.status()).toBe(500);
    expect((await res.json()).error).toContain("training gagal");
  });

  test("TC-TR.9 oversample menyeimbangkan data latih tanpa menyentuh data uji", async ({ request }) => {
    const fs = await import("node:fs");
    const upload = await request.post(`${API}/ml/upload`, {
      multipart: { file: { name: "over.csv", mimeType: "text/csv", buffer: fs.readFileSync(projectCsv(200)) } },
    });
    const dataset = await upload.json();
    const res = await request.post(`${API}/ml/train`, {
      data: { dataset_id: dataset.dataset_id, params: { balance_strategy: "oversample", folds: 2, n_estimators: 20 } },
      timeout: 120_000,
    });
    expect(res.status()).toBe(201);
    const run = await res.json();
    const after = Object.values(run.split.train_distribution_after) as number[];
    expect(new Set(after).size).toBe(1); // semua kelas sama banyak
    expect(Object.values(run.split.dataset_distribution_after)).toEqual(
      Object.values(run.split.dataset_distribution_before),
    ); // dataset utuh, hanya data latih yang di-oversample
  });
});
