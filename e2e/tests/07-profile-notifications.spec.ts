import { expect, test } from "@playwright/test";
import { API, PASSWORD, registerUser, uniqueEmail } from "./helpers";

test.describe("Profil & notifikasi", () => {
  test("TC-PR.1 GET profil butuh token dan mengembalikan field lengkap", async ({ request }) => {
    expect((await request.get(`${API}/auth/profile`)).status()).toBe(401);

    const user = await registerUser(request, uniqueEmail("profil"));
    const res = await request.get(`${API}/auth/profile`, { headers: { Authorization: `Bearer ${user.token}` } });
    expect(res.status()).toBe(200);
    const data = (await res.json()).data;
    expect(data.email).toBe(user.email);
    expect(data.avatar_id).toBe("default-1");
    expect(data.username).toBe("");
  });

  test("TC-PR.2 POST profil menyimpan perubahan", async ({ request }) => {
    const user = await registerUser(request, uniqueEmail("update"));
    const res = await request.post(`${API}/auth/profile`, {
      headers: { Authorization: `Bearer ${user.token}` },
      data: {
        full_name: "Nama Baru E2E",
        username: "e2e-user",
        birth_date: "1999-05-04",
        gender: "Perempuan",
        occupation: "Perawat",
        avatar_id: "avatar-3",
      },
    });
    expect(res.status()).toBe(200);
    const data = (await res.json()).data;
    expect(data.nama_lengkap).toBe("Nama Baru E2E");
    expect(data.username).toBe("e2e-user");
    expect(data.gender).toBe("Perempuan");
    expect(data.avatar_id).toBe("avatar-3");

    const again = await (await request.get(`${API}/auth/profile`, { headers: { Authorization: `Bearer ${user.token}` } })).json();
    expect(again.data.occupation).toBe("Perawat");
  });

  test("TC-PR.3 validasi profil: gender asing & tanggal salah ditolak", async ({ request }) => {
    const user = await registerUser(request, uniqueEmail("validasi"));
    const badGender = await request.post(`${API}/auth/profile`, {
      headers: { Authorization: `Bearer ${user.token}` },
      data: { full_name: "Nama Valid", gender: "Robot" },
    });
    expect(badGender.status()).toBe(400);
    expect((await badGender.json()).error).toContain("jenis kelamin");

    const badDate = await request.post(`${API}/auth/profile`, {
      headers: { Authorization: `Bearer ${user.token}` },
      data: { full_name: "Nama Valid", birth_date: "04-05-1999" },
    });
    expect(badDate.status()).toBe(400);
    expect((await badDate.json()).error).toContain("YYYY-MM-DD");
  });

  test("TC-PR.4 notifikasi: daftar berisi 3 kategori default", async ({ request }) => {
    const res = await request.get(`${API}/notifications`);
    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body.count).toBeGreaterThanOrEqual(3);
    const categories = body.data.map((n: { category: string }) => n.category);
    expect(categories).toEqual(expect.arrayContaining(["digital_sunset", "bedtime_streak", "circadian_milestone"]));
  });

  test("TC-PR.5 notifikasi: tandai satu & semua sudah dibaca", async ({ request }) => {
    const list = await (await request.get(`${API}/notifications`)).json();
    const target = list.data[0];
    const one = await request.post(`${API}/notifications/${target.id}/read`);
    expect(one.status()).toBe(200);
    expect((await one.json()).success).toBe(true);

    const all = await request.post(`${API}/notifications/read-all`);
    expect(all.status()).toBe(200);
    expect((await all.json()).success).toBe(true);
  });

  test("TC-PR.6 pengaturan notifikasi tersimpan per user", async ({ request }) => {
    const user = await registerUser(request, uniqueEmail("notif"));
    const payload = {
      digital_sunset_enabled: false,
      bedtime_streak_enabled: true,
      circadian_milestone_enabled: false,
      push_notification_enabled: true,
    };
    const put = await request.put(`${API}/notifications/settings`, {
      headers: { Authorization: `Bearer ${user.token}` },
      data: payload,
    });
    expect(put.status()).toBe(200);
    expect(await put.json()).toEqual(payload);

    const get = await (await request.get(`${API}/notifications/settings`, { headers: { Authorization: `Bearer ${user.token}` } })).json();
    expect(get).toEqual(payload);
  });

  test("TC-PR.7 password baru bisa dipakai login setelah registrasi ulang", async ({ request }) => {
    // memastikan kebijakan kata sandi konsisten pada jalur login (bukan hanya register)
    const user = await registerUser(request, uniqueEmail("relogin"));
    const ok = await request.post(`${API}/auth/login`, { data: { email: user.email, kata_sandi: PASSWORD } });
    expect(ok.status()).toBe(200);
  });

  test("TC-PR.8 username tidak unik: dua akun boleh memakai username sama", async ({ request }) => {
    // defect F-08: kolom users.username tidak punya UNIQUE KEY, jadi identitas tampilan bisa bentrok.
    const a = await registerUser(request, uniqueEmail("dupname-a"));
    const b = await registerUser(request, uniqueEmail("dupname-b"));
    const shared = `sama-${Date.now()}`;

    const resA = await request.post(`${API}/auth/profile`, {
      headers: { Authorization: `Bearer ${a.token}` },
      data: { full_name: "User A", username: shared },
    });
    const resB = await request.post(`${API}/auth/profile`, {
      headers: { Authorization: `Bearer ${b.token}` },
      data: { full_name: "User B", username: shared },
    });

    expect(resA.status()).toBe(200);
    expect(resB.status()).toBe(200);
    expect((await resB.json()).data.username).toBe(shared);
  });
});
