// Pont entre le site et le backend Spring Boot (PostgreSQL). Remplace Firebase.
const KEY = "aurel_session";
export const session = {
  get() {
    let raw;
    try { raw = localStorage.getItem(KEY); }
    catch { throw new Error("Le navigateur bloque le stockage de session pour ce site."); }
    if (!raw) return null;
    try { return JSON.parse(raw); }
    catch { throw new Error("La session enregistrée est illisible. Effacez les données du site puis reconnectez-vous."); }
  },
  set(v) {
    try { localStorage.setItem(KEY, JSON.stringify(v)); }
    catch { throw new Error("Le navigateur ne permet pas d'enregistrer la session. Autorisez le stockage local pour ce site et réessayez."); }
    meCache = null;
  },
  clear() {
    try { localStorage.removeItem(KEY); }
    catch { throw new Error("Le navigateur bloque la suppression de la session pour ce site."); }
  }
};

/** Appel de l'API. Lève une Error dont le message est lisible (en français). */
export async function api(path, { method = "GET", body, auth = true } = {}) {
  const headers = { "content-type": "application/json" };
  const s = session.get();
  if (auth && s?.token) headers.Authorization = "Bearer " + s.token;
  let r;
  try { r = await fetch("/api" + path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) }); }
  catch { throw Object.assign(new Error("Serveur injoignable. Le backend est-il lancé (mvn spring-boot:run) ?"), { status: 0 }); }
  let data = null;
  try { data = await r.json(); } catch {}
  if (!r.ok) {
    if (r.status === 401 && auth) session.clear();
    throw Object.assign(new Error(data?.message || ("Erreur " + r.status)), { status: r.status });
  }
  return data;
}

/** Profil de la personne connectée (ou null). */
let meCache = null;
export async function me() {
  if (!session.get()?.token) return null;
  if (meCache) return meCache;
  try { meCache = await api("/moi"); return meCache; }
  catch (error) {
    if (error?.status === 401) return null;
    throw error;
  }
}
export const logout = () => { session.clear(); meCache = null; };
export const fullName = u => [u?.prenom, u?.nom].filter(Boolean).join(" ");
export const STAFF_ROLES = ["admin", "dg", "operations", "reception", "reservation", "housekeeping", "laundry", "fnb", "finance"];
export const homeOf = role => role === "client" ? "account.html" : "staff.html";

/** Identifiant d'URL déterministe basé sur la catégorie renvoyée par PostgreSQL. */
export const roomId = category => `cat${category.id_categorie}`;

export async function loadRooms() {
  const cats = await api("/categories", { auth: false });
  if (!Array.isArray(cats)) throw new Error("Réponse invalide lors du chargement des catégories de chambres.");
  return cats.map(c => ({
      id: roomId(c),
      catId: c.id_categorie,
      name: c.libelle,
      price: Number(c.prix_base),
      capacity: Number(c.capacite),
      size: Number(c.superficie),
      bed: c.type_lit,
      desc: c.description,
      equipments: Array.isArray(c.equipements) ? c.equipements : [],
      image: c.image
  }));
}

/** Disponibilité réelle (chambres physiques libres) + prix total tenant compte des saisons. */
export async function quote(room, arrival, departure, guests = 1) {
  const nights = Math.round((new Date(departure) - new Date(arrival)) / 864e5);
  if (!Number.isInteger(nights) || nights < 1) return { nights: 0, free: 0, total: 0 };
  const list = await api(`/disponibilites?arrivee=${arrival}&depart=${departure}&personnes=${guests}`, { auth: false });
  const mine = list.filter(x => x.categorie === room.name);
  return { nights, free: mine.length, total: mine.length ? Number(mine[0].prix_total) : null };
}

export const eur = n => new Intl.NumberFormat("fr-FR", { style: "currency", currency: "EUR", maximumFractionDigits: 0 }).format(n);
export const eur2 = n => new Intl.NumberFormat("fr-FR", { style: "currency", currency: "EUR" }).format(n);
export const fmtDate = iso => new Date(String(iso).slice(0, 10) + "T12:00:00").toLocaleDateString("fr-FR", { day: "numeric", month: "long", year: "numeric" });
export const esc = v => String(v ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
