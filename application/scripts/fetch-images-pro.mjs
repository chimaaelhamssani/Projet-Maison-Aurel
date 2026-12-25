// Photos Unsplash des espaces employés : une photo par RÔLE (tableau de bord + menu) et une par MODULE (bandeau de page).
// Même méthode que scripts/fetch-images.mjs : clé dans .env (UNSPLASH_ACCESS_KEY), relançable (images déjà faites ignorées), crédits ajoutés à CREDITS-PHOTOS.txt.
// Usage :  node scripts/fetch-images-pro.mjs            -> tout (18 photos, ~36 appels : sous la limite de 50/heure)
//          node scripts/fetch-images-pro.mjs roles      -> seulement les rôles   (aussi : modules)
//          node scripts/fetch-images-pro.mjs --dry      -> simulation       |   --force -> retélécharge
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const IMG = path.join(ROOT, "public", "images"), CREDITS = path.join(ROOT, "CREDITS-PHOTOS.txt"), DONE_FILE = path.join(ROOT, ".unsplash-done-pro.json");
const UNSPLASH = "https://api.unsplash.com";
const envFile = path.join(ROOT, ".env");
if (fs.existsSync(envFile)) for (const l of fs.readFileSync(envFile, "utf8").split(/\r?\n/)) { const m = l.match(/^\s*([A-Z_]+)\s*=\s*(.*?)\s*$/); if (m && !(m[1] in process.env)) process.env[m[1]] = m[2].replace(/^["']|["']$/g, ""); }
const KEY = process.env.UNSPLASH_ACCESS_KEY;

const GROUPS = {
  roles: [   // image du rôle : bandeau du tableau de bord + fond du menu (clés = roles.json)
    ["pro/role-admin.jpg", "server room technician data center"], ["pro/role-dg.jpg", "luxury hotel executive office meeting"],
    ["pro/role-operations.jpg", "hotel manager team briefing salon"], ["pro/role-reception.jpg", "luxury hotel reception desk concierge"],
    ["pro/role-reservation.jpg", "hotel booking agent laptop desk"], ["pro/role-housekeeping.jpg", "hotel housekeeping making bed linen"],
    ["pro/role-laundry.jpg", "hotel laundry ironing folded linen"], ["pro/role-fnb.jpg", "fine dining restaurant waiter plating spa treatment"],
    ["pro/role-finance.jpg", "accountant calculator invoices office"]],
  modules: [   // bandeau de chaque page (clés = modules de roles.json)
    ["pro/mod-frontdesk.jpg", "hotel check-in guest luggage reception"], ["pro/mod-reservations.jpg", "hotel reservation calendar diary pen"],
    ["pro/mod-housekeeping.jpg", "hotel room cleaning trolley corridor"], ["pro/mod-laundry.jpg", "industrial laundry white towels"],
    ["pro/mod-services.jpg", "hotel concierge desk salon flowers"], ["pro/mod-admin.jpg", "team meeting office laptops"],
    ["pro/mod-audit.jpg", "documents audit ledger desk"], ["pro/mod-profil.jpg", "hotel staff uniform portrait salon"]]
};
const args = process.argv.slice(2), DRY = args.includes("--dry"), FORCE = args.includes("--force"), wanted = args.filter(a => !a.startsWith("--"));
const done = new Set(!FORCE && fs.existsSync(DONE_FILE) ? JSON.parse(fs.readFileSync(DONE_FILE, "utf8")) : []);
const markDone = f => { done.add(f); fs.writeFileSync(DONE_FILE, JSON.stringify([...done], null, 1)); };
const used = new Set(), credits = [], sleep = ms => new Promise(r => setTimeout(r, ms));

async function api(url, headers) {
  for (let t = 1; t <= 3; t++) {
    const r = await fetch(url, { headers });
    if (r.ok) return r;
    if (r.status === 429 || (r.status === 403 && /rate/i.test(await r.clone().text()))) { console.log("  limite d'appels atteinte (50/heure) : relancez la même commande dans une heure, les images déjà faites sont ignorées."); flush(); process.exit(1); }
    if (t === 3) throw new Error(`HTTP ${r.status}`);
    await sleep(800 * t);
  }
}
async function photo([file, q]) {
  const target = path.join(IMG, file);
  if (!FORCE && fs.existsSync(target) && !DRY) return console.log(`  déjà présent  ${file}`);
  const h = { Authorization: `Client-ID ${KEY}`, "Accept-Version": "v1" };
  let pick = null, words = q.split(" ");
  while (!pick && words.length) {
    const res = await (await api(`${UNSPLASH}/search/photos?query=${encodeURIComponent(words.join(" "))}&per_page=12&orientation=landscape&content_filter=high`, h)).json();
    pick = (res.results || []).find(p => !used.has(p.id)); if (!pick) words.pop();
  }
  if (!pick) return console.log(`  RIEN trouvé   ${file}  («${q}»)`);
  used.add(pick.id);
  if (DRY) return console.log(`  [dry] ${file}  <-  ${pick.user.name}`);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  const raw = pick.urls.raw || pick.urls.regular, sep = raw.includes("?") ? "&" : "?";
  const r = await api(`${raw}${sep}w=1600&q=78&fit=crop&fm=jpg`, h); fs.writeFileSync(target, Buffer.from(await r.arrayBuffer()));
  await api(pick.links.download_location, h).catch(() => {});      // exigé par Unsplash
  credits.push(`${file} : ${pick.user.name} - ${pick.links.html}`); markDone(file);
  console.log(`  OK  ${file}  ${Math.round(fs.statSync(target).size / 1024)} Ko  (${pick.user.name})`);
}
function flush() {
  if (!credits.length || DRY) return;
  const old = fs.existsSync(CREDITS) ? fs.readFileSync(CREDITS, "utf8").split(/\r?\n/).filter(l => l.trim() && !credits.some(c => l.startsWith(c.split(" ")[0] + " "))) : [];
  fs.writeFileSync(CREDITS, [...old, ...credits].join("\n") + "\n");
}
if (!KEY && !DRY) { console.error("Clé manquante : ajoutez UNSPLASH_ACCESS_KEY=... dans .env"); process.exit(1); }
for (const [k, list] of Object.entries(GROUPS)) { if (wanted.length && !wanted.includes(k)) continue; console.log(`\n${k} (${list.length})`); for (const it of list) { try { await photo(it); } catch (e) { console.log(`  ERREUR ${it[0]} : ${e.message}`); } } }
flush();
console.log(DRY ? "\nSimulation terminée." : "\nTerminé. Rechargez avec Ctrl+F5. Sans image, un fond de secours (images/hero.jpg) s'affiche : rien n'est cassé.");
