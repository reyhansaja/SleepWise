import { expect, test } from "@playwright/test";
import { API, SEVERE_INPUT, VALID_INPUT, registerUser, uniqueEmail } from "./helpers";

test.describe("API prediksi kualitas tidur", () => {
  test("TC-API.1 input valid menghasilkan prediksi + rekomendasi tersimpan", async ({ request }) => {
    const res = await request.post(`${API}/predictions`, { data: VALID_INPUT });
    expect(res.status()).toBe(201);
    const body = await res.json();
    expect(["Good", "Average", "Poor"]).toContain(body.prediction);
    expect(body.confidence).toBeGreaterThan(0);
    expect(body.stored).toBe(true);
    expect(body.recommendations.at(-1).category).toBe("disclaimer");
    expect(body.guardrail.applied).toBe(false);
    expect(body.input.systolic_bp).toBe(118);
    expect(body.input.diastolic_bp).toBe(76);
  });

  test("TC-API.2 field wajib hilang -> 400 dengan details", async ({ request }) => {
    const res = await request.post(`${API}/predictions`, { data: { gender: "Male" } });
    expect(res.status()).toBe(400);
    const body = await res.json();
    expect(body.error).toBe("validasi gagal");
    expect(body.details.join(" ")).toContain("systolic_bp");
  });

  test("TC-API.3 nilai di luar batas -> 400", async ({ request }) => {
    const res = await request.post(`${API}/predictions`, { data: { ...VALID_INPUT, stress_level: 99 } });
    expect(res.status()).toBe(400);
    expect((await res.json()).details.join(" ")).toContain("stress_level");
  });

  test("TC-API.4 bmi_category tak dikenal -> 400", async ({ request }) => {
    const res = await request.post(`${API}/predictions`, { data: { ...VALID_INPUT, bmi_category: "Gemuk" } });
    expect(res.status()).toBe(400);
    expect((await res.json()).details.join(" ")).toContain("bmi_category");
  });

  test("TC-API.5 guardrail input ekstrem: label Poor + alasan + rekomendasi", async ({ request }) => {
    const res = await request.post(`${API}/predictions`, { data: SEVERE_INPUT });
    expect(res.status()).toBe(201);
    const body = await res.json();
    expect(body.prediction).toBe("Poor");
    expect(body.guardrail.reasons.length).toBeGreaterThanOrEqual(4);
    // F-01: `applied` berarti "label berubah", bukan "guardrail menyala".
    expect(body.guardrail.applied).toBe(body.prediction !== body.model_prediction);
    const categories = body.recommendations.map((r: { category: string }) => r.category);
    expect(categories).toEqual(expect.arrayContaining(["peringatan_klinis", "stres", "tekanan_darah", "detak_jantung"]));
  });

  test("TC-API.6 guardrail mengubah label Average -> Poor saat tidur < 5 jam", async ({ request }) => {
    const res = await request.post(`${API}/predictions`, { data: { ...VALID_INPUT, sleep_duration: 4.9 } });
    expect(res.status()).toBe(201);
    const body = await res.json();
    expect(body.model_prediction).not.toBe("Poor");
    expect(body.prediction).toBe("Poor");
    expect(body.guardrail.applied).toBe(true);
    expect(body.guardrail.reasons.join(" ")).toContain("Durasi tidur 4.9 jam");
  });

  test("TC-API.7 riwayat, detail, dan rekomendasi konsisten", async ({ request }) => {
    const created = await (await request.post(`${API}/predictions`, { data: VALID_INPUT })).json();
    const history = await (await request.get(`${API}/predictions?limit=20`)).json();
    const row = history.data.find((item: { id: number }) => item.id === created.id);
    expect(row).toBeTruthy();
    expect(row.predicted_quality).toBe(created.prediction);

    const detail = await (await request.get(`${API}/predictions/${created.id}`)).json();
    expect(detail.id).toBe(created.id);

    const recs = await (await request.get(`${API}/predictions/${created.id}/recommendations`)).json();
    expect(recs.count).toBeGreaterThan(0);
    expect(recs.data.at(-1).category).toBe("disclaimer");
  });

  test("TC-API.8 prediksi tak dikenal -> 404 JSON", async ({ request }) => {
    const res = await request.get(`${API}/predictions/99999999`);
    expect(res.status()).toBe(404);
    expect((await res.json()).error).toBe("prediksi tidak ditemukan");
  });

  test("TC-API.9 metode salah -> 405 JSON, bukan HTML", async ({ request }) => {
    const res = await request.delete(`${API}/predictions`);
    expect(res.status()).toBe(405);
    expect((await res.json()).error).toBe("method tidak diizinkan");
  });

  test("TC-API.10 riwayat tanpa token membuka data semua user", async ({ request }) => {
    // defect F-03: tanpa token user_id = NULL -> query tanpa filter, email user ikut terkirim.
    // Fixture dibuat sendiri agar test tidak bergantung isi DB sebelumnya.
    const user = await registerUser(request, uniqueEmail("leak"));
    const created = await (
      await request.post(`${API}/predictions`, {
        data: VALID_INPUT,
        headers: { Authorization: `Bearer ${user.token}` },
      })
    ).json();
    expect(created.stored).toBe(true);

    const res = await request.get(`${API}/predictions?limit=50`);
    expect(res.status()).toBe(200);
    const body = await res.json();
    const row = body.data.find((item: { id: number }) => item.id === created.id);
    expect(row).toBeTruthy();
    expect(row.user_email).toBe(user.email);
  });
});
