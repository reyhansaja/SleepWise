const BASE = "/api";

async function request(path, { method = "GET", body, formData, token, authToken } = {}) {
  const headers = {};
  if (body) headers["Content-Type"] = "application/json";
  if (token) headers["X-Training-Token"] = token;
  if (authToken) headers["Authorization"] = `Bearer ${authToken}`;

  const res = await fetch(`${BASE}${path}`, {
    method,
    headers,
    body: formData ?? (body ? JSON.stringify(body) : undefined),
  });

  const text = await res.text();
  let data = {};
  try {
    data = text ? JSON.parse(text) : {};
  } catch {
    data = { error: text };
  }

  if (!res.ok) {
    const detail = data.details?.join(" · ") ?? data.error ?? res.statusText;
    throw new Error(detail || "Permintaan gagal");
  }
  return data;
}

export const api = {
  // Endpoint ML Training (bawaan)
  health: () => request("/health"),
  uploads: () => request("/ml/uploads"),
  upload: (file, token, purpose = "train") => {
    const formData = new FormData();
    formData.append("file", file);
    if (purpose) formData.append("purpose", purpose);
    return request("/ml/upload", { method: "POST", formData, token });
  },
  train: (payload, token) => request("/ml/train", { method: "POST", body: payload, token }),
  runs: (limit = 10) => request(`/ml/runs?limit=${limit}`),
  run: (runId) => request(`/ml/runs/${runId}`),
  promote: (runId, modelKey, token) =>
    request(`/ml/runs/${runId}/promote`, { method: "POST", body: { model_key: modelKey }, token }),

  // Endpoint Autentikasi & Admin User (baru)
  login: (email, kataSandi) =>
    request("/auth/login", { method: "POST", body: { email, kata_sandi: kataSandi } }),
  me: (authToken) => request("/auth/me", { authToken }),
  adminUsers: (authToken) => request("/admin/users", { authToken }),
  adminBanUser: (userId, isBanned, banReason, authToken) =>
    request(`/admin/users/${userId}/ban`, {
      method: "PATCH",
      body: { is_banned: isBanned, ban_reason: banReason },
      authToken,
    }),
  adminDeleteUser: (userId, authToken) =>
    request(`/admin/users/${userId}`, { method: "DELETE", authToken }),
};

export const pct = (value, digits = 2) =>
  value === null || value === undefined ? "—" : `${(Number(value) * 100).toFixed(digits)}%`;