import { useCallback, useEffect, useMemo, useState } from "react";
import { api } from "../lib/api";
import { Alert, Button, Card, Pill, Spinner, Stat } from "./ui";

const TOKEN_KEY = "sleepwise.adminToken";

export default function UsersPanel() {
  // State sesi login admin
  const [authToken, setAuthToken] = useState(() => localStorage.getItem(TOKEN_KEY) ?? "");
  const [adminUser, setAdminUser] = useState(null);
  const [checkingSession, setCheckingSession] = useState(Boolean(localStorage.getItem(TOKEN_KEY)));

  // State form login
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [loginBusy, setLoginBusy] = useState(false);

  // State daftar user & filter
  const [users, setUsers] = useState([]);
  const [loadingUsers, setLoadingUsers] = useState(false);
  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState("all"); // all | active | banned

  // State pesan & modal konfirmasi
  const [error, setError] = useState("");
  const [successMsg, setSuccessMsg] = useState("");
  const [actionBusy, setActionBusy] = useState(false);
  const [banModal, setBanModal] = useState(null); // { user, reason }
  const [deleteModal, setDeleteModal] = useState(null); // user object

  const logout = useCallback(() => {
    localStorage.removeItem(TOKEN_KEY);
    setAuthToken("");
    setAdminUser(null);
    setUsers([]);
  }, []);

  const loadUsers = useCallback(
    async (tokenToUse) => {
      setLoadingUsers(true);
      setError("");
      try {
        const res = await api.adminUsers(tokenToUse);
        setUsers(res.data ?? []);
      } catch (err) {
        setError(err.message);
        if (err.message.toLowerCase().includes("token")) {
          logout();
        }
      } finally {
        setLoadingUsers(false);
      }
    },
    [logout]
  );

  // Cek apakah token admin yang tersimpan di browser masih berlaku
  useEffect(() => {
    if (!authToken) {
      setCheckingSession(false);
      return;
    }
    let cancelled = false;
    (async () => {
      try {
        const res = await api.me(authToken);
        if (cancelled) return;
        if (res.data?.role !== "admin") {
          logout();
          setError("Akses ditolak: akun ini bukan admin.");
        } else {
          setAdminUser(res.data);
          await loadUsers(authToken);
        }
      } catch {
        if (!cancelled) logout();
      } finally {
        if (!cancelled) setCheckingSession(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [authToken, loadUsers, logout]);

  async function handleLogin(e) {
    e.preventDefault();
    setError("");
    setSuccessMsg("");
    setLoginBusy(true);
    try {
      const res = await api.login(email, password);
      const userData = res.data;
      if (userData.role !== "admin") {
        throw new Error("Akun ini memiliki role 'user'. Gunakan akun dengan role 'admin'.");
      }
      localStorage.setItem(TOKEN_KEY, userData.token);
      setAuthToken(userData.token);
      setAdminUser(userData);
      setPassword("");
      await loadUsers(userData.token);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoginBusy(false);
    }
  }

  async function handleConfirmBan(e) {
    e.preventDefault();
    if (!banModal) return;
    setActionBusy(true);
    setError("");
    setSuccessMsg("");
    try {
      const res = await api.adminBanUser(banModal.user.id, true, banModal.reason, authToken);
      setSuccessMsg(res.message);
      setBanModal(null);
      await loadUsers(authToken);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionBusy(false);
    }
  }

  async function handleUnban(user) {
    setActionBusy(true);
    setError("");
    setSuccessMsg("");
    try {
      const res = await api.adminBanUser(user.id, false, "", authToken);
      setSuccessMsg(res.message);
      await loadUsers(authToken);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionBusy(false);
    }
  }

  async function handleConfirmDelete() {
    if (!deleteModal) return;
    setActionBusy(true);
    setError("");
    setSuccessMsg("");
    try {
      const res = await api.adminDeleteUser(deleteModal.id, authToken);
      setSuccessMsg(res.message);
      setDeleteModal(null);
      await loadUsers(authToken);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionBusy(false);
    }
  }

  const filteredUsers = useMemo(() => {
    const q = search.trim().toLowerCase();
    return users.filter((u) => {
      if (statusFilter === "active" && u.is_banned) return false;
      if (statusFilter === "banned" && !u.is_banned) return false;
      if (!q) return true;
      return (
        u.full_name?.toLowerCase().includes(q) ||
        u.email?.toLowerCase().includes(q) ||
        String(u.id) === q
      );
    });
  }, [users, search, statusFilter]);

  const stats = useMemo(() => {
    const banned = users.filter((u) => u.is_banned).length;
    return { total: users.length, active: users.length - banned, banned };
  }, [users]);

  if (checkingSession) {
    return (
      <Card>
        <Spinner label="Memeriksa sesi admin…" />
      </Card>
    );
  }

  // Tampilan 1: Form Login jika belum masuk sebagai admin
  if (!adminUser) {
    return (
      <Card
        title="Login Admin SleepWise"
        subtitle="Masuk menggunakan akun yang memiliki role admin untuk mengelola pengguna."
        className="mx-auto max-w-md"
      >
        {error && (
          <div className="mb-4">
            <Alert>{error}</Alert>
          </div>
        )}
        <form onSubmit={handleLogin} className="space-y-4">
          <label className="block">
            <span className="mb-1 block text-xs font-medium text-slate-300">Email Admin</span>
            <input
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="admin@sleepwise.com"
              className="w-full rounded-xl border border-white/10 bg-slate-950/60 px-3 py-2 text-sm text-white outline-none focus:border-emerald-400"
            />
          </label>
          <label className="block">
            <span className="mb-1 block text-xs font-medium text-slate-300">Kata Sandi</span>
            <input
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••"
              className="w-full rounded-xl border border-white/10 bg-slate-950/60 px-3 py-2 text-sm text-white outline-none focus:border-emerald-400"
            />
          </label>
          <Button type="submit" disabled={loginBusy} className="w-full">
            {loginBusy ? "Memverifikasi…" : "Masuk sebagai Admin"}
          </Button>
        </form>
      </Card>
    );
  }

  // Tampilan 2: Dashboard Manajemen User
  return (
    <div className="space-y-5">
      {error && <Alert>{error}</Alert>}
      {successMsg && <Alert tone="green">{successMsg}</Alert>}

      <Card
        title="Manajemen Akun Pengguna"
        subtitle={`Login sebagai ${adminUser.nama_lengkap} (${adminUser.email})`}
        right={
          <div className="flex items-center gap-2">
            <Button variant="subtle" onClick={() => loadUsers(authToken)} disabled={loadingUsers}>
              {loadingUsers ? "Memuat…" : "Refresh"}
            </Button>
            <Button variant="ghost" onClick={logout}>
              Keluar
            </Button>
          </div>
        }
      >
        {/* Ringkasan Statistik User */}
        <div className="mb-5 grid grid-cols-1 gap-3 sm:grid-cols-3">
          <Stat label="Total Akun" value={stats.total} />
          <Stat label="Akun Aktif" value={stats.active} tone="green" />
          <Stat label="Akun Diblokir (Ban)" value={stats.banned} tone="amber" />
        </div>

        {/* Pencarian & Filter Status */}
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Cari nama, email, atau ID user…"
            className="w-full rounded-xl border border-white/10 bg-slate-950/60 px-3 py-2 text-sm text-white outline-none focus:border-emerald-400 sm:max-w-xs"
          />
          <div className="flex gap-2">
            {[
              { id: "all", label: "Semua" },
              { id: "active", label: "Aktif" },
              { id: "banned", label: "Diblokir" },
            ].map((tab) => (
              <button
                key={tab.id}
                type="button"
                onClick={() => setStatusFilter(tab.id)}
                className={`rounded-xl px-3 py-1.5 text-xs font-medium transition ${
                  statusFilter === tab.id
                    ? "bg-emerald-500 text-slate-950"
                    : "border border-white/10 text-slate-300 hover:bg-white/5"
                }`}
              >
                {tab.label}
              </button>
            ))}
          </div>
        </div>

        {/* Tabel Daftar User */}
        {loadingUsers ? (
          <div className="py-8 text-center">
            <Spinner label="Mengambil data pengguna…" />
          </div>
        ) : filteredUsers.length === 0 ? (
          <p className="py-8 text-center text-sm text-slate-400">
            Tidak ada data pengguna yang cocok dengan filter.
          </p>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full border-collapse text-left text-sm">
              <thead>
                <tr className="border-b border-white/10 text-[11px] uppercase tracking-wider text-slate-400">
                  <th className="py-3 pr-3">User</th>
                  <th className="px-3 py-3">Role</th>
                  <th className="px-3 py-3">Prediksi</th>
                  <th className="px-3 py-3">Status</th>
                  <th className="py-3 pl-3 text-right">Aksi</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-white/5">
                {filteredUsers.map((u) => {
                  const isSelf = u.id === adminUser.id;
                  const isAdmin = u.role === "admin";
                  return (
                    <tr key={u.id} className="hover:bg-white/[0.02]">
                      <td className="py-3 pr-3">
                        <div className="font-medium text-white">
                          {u.full_name}{" "}
                          {isSelf && <span className="text-xs text-emerald-400">(Anda)</span>}
                        </div>
                        <div className="text-xs text-slate-400">
                          #{u.id} · {u.email}
                        </div>
                      </td>
                      <td className="px-3 py-3">
                        <Pill tone={isAdmin ? "blue" : "slate"}>{u.role}</Pill>
                      </td>
                      <td className="px-3 py-3 text-slate-300">{u.total_predictions ?? 0}x</td>
                      <td className="px-3 py-3">
                        {u.is_banned ? (
                          <div>
                            <Pill tone="red">Diblokir</Pill>
                            {u.ban_reason && (
                              <p className="mt-1 max-w-xs text-[11px] text-rose-300/90">
                                Alasan: {u.ban_reason}
                              </p>
                            )}
                          </div>
                        ) : (
                          <Pill tone="green">Aktif</Pill>
                        )}
                      </td>
                      <td className="py-3 pl-3 text-right">
                        {isAdmin ? (
                          <span className="text-xs text-slate-500">Dilindungi</span>
                        ) : (
                          <div className="inline-flex flex-wrap justify-end gap-2">
                            {u.is_banned ? (
                              <Button
                                variant="ghost"
                                className="px-3 py-1.5 text-xs"
                                disabled={actionBusy}
                                onClick={() => handleUnban(u)}
                              >
                                Buka Blokir
                              </Button>
                            ) : (
                              <Button
                                variant="subtle"
                                className="px-3 py-1.5 text-xs text-amber-300 hover:bg-amber-500/20"
                                disabled={actionBusy}
                                onClick={() => setBanModal({ user: u, reason: "" })}
                              >
                                Ban
                              </Button>
                            )}
                            <Button
                              variant="danger"
                              className="px-3 py-1.5 text-xs"
                              disabled={actionBusy}
                              onClick={() => setDeleteModal(u)}
                            >
                              Hapus
                            </Button>
                          </div>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </Card>

      {/* Modal Konfirmasi Ban User */}
      {banModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-sm">
          <div className="w-full max-w-md rounded-2xl border border-white/15 bg-slate-900 p-6 shadow-2xl">
            <h3 className="text-lg font-bold text-white">Blokir (Ban) Akun User</h3>
            <p className="mt-1 text-sm text-slate-400">
              Akun <strong className="text-white">{banModal.user.full_name}</strong> (
              {banModal.user.email}) tidak akan bisa login atau mengakses aplikasi SleepWise.
            </p>
            <form onSubmit={handleConfirmBan} className="mt-4 space-y-4">
              <label className="block">
                <span className="mb-1 block text-xs font-medium text-slate-300">
                  Alasan Pemblokiran (akan ditampilkan ke user saat login)
                </span>
                <input
                  type="text"
                  value={banModal.reason}
                  onChange={(e) => setBanModal({ ...banModal, reason: e.target.value })}
                  placeholder="Contoh: Aktivitas spam / penyalahgunaan akun"
                  className="w-full rounded-xl border border-white/10 bg-slate-950/80 px-3 py-2 text-sm text-white outline-none focus:border-amber-400"
                />
              </label>
              <div className="flex justify-end gap-2">
                <Button
                  type="button"
                  variant="ghost"
                  disabled={actionBusy}
                  onClick={() => setBanModal(null)}
                >
                  Batal
                </Button>
                <Button
                  type="submit"
                  disabled={actionBusy}
                  className="bg-amber-500 text-slate-950 hover:bg-amber-400"
                >
                  {actionBusy ? "Memblokir…" : "Konfirmasi Ban"}
                </Button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Modal Konfirmasi Hapus Permanen */}
      {deleteModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-sm">
          <div className="w-full max-w-md rounded-2xl border border-rose-500/30 bg-slate-900 p-6 shadow-2xl">
            <h3 className="text-lg font-bold text-rose-300">Hapus Akun Permanen?</h3>
            <p className="mt-2 text-sm text-slate-300">
              Anda yakin ingin menghapus akun <strong>{deleteModal.full_name}</strong> (
              {deleteModal.email})?
            </p>
            <p className="mt-2 rounded-xl bg-rose-500/10 p-3 text-xs text-rose-200">
              Tindakan ini tidak dapat dibatalkan. Seluruh data profil, riwayat prediksi tidur, dan
              notifikasi milik akun ini akan dihapus permanen dari database.
            </p>
            <div className="mt-5 flex justify-end gap-2">
              <Button
                type="button"
                variant="ghost"
                disabled={actionBusy}
                onClick={() => setDeleteModal(null)}
              >
                Batal
              </Button>
              <Button
                type="button"
                variant="danger"
                disabled={actionBusy}
                onClick={handleConfirmDelete}
              >
                {actionBusy ? "Menghapus…" : "Ya, Hapus Permanen"}
              </Button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}