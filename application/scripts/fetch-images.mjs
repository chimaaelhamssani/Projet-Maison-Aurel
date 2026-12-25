// Remplace les photos des pages Événements, Expériences et Espace client par des photos Unsplash
// (même nombre d'images que dans chaque page) et télécharge une vidéo pour le hero (Pexels : Unsplash n'a pas de vidéos).
//
// Usage (depuis le dossier du projet) :
//   node scripts/fetch-images.mjs                 -> tout
//   node scripts/fetch-images.mjs events          -> seulement Événements (aussi : experiences, account, guides, hero, video)
//   node scripts/fetch-images.mjs espace1        -> bandeaux de l'espace client (puis : espace2, guides)
//   node scripts/fetch-images.mjs --force         -> retélécharge même les images déjà faites
//   node scripts/fetch-images.mjs --dry           -> affiche ce qui serait fait, sans rien télécharger
// Les clés se lisent dans le fichier .env (jamais écrites dans le code) :
//   UNSPLASH_ACCESS_KEY=xxxxxxxx
//   PEXELS_API_KEY=xxxxxxxx      (facultatif, seulement pour la vidéo du hero)
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const IMG = path.join(ROOT, "public", "images");
const BACKUP = path.join(IMG, "_avant-unsplash");
const CREDITS = path.join(ROOT, "CREDITS-PHOTOS.txt");
const UNSPLASH = process.env.UNSPLASH_API || "https://api.unsplash.com";
const PEXELS = process.env.PEXELS_API || "https://api.pexels.com";

// --- lecture de .env (sans dépendance) ---
const envFile = path.join(ROOT, ".env");
if (fs.existsSync(envFile)) for (const l of fs.readFileSync(envFile, "utf8").split(/\r?\n/)) {
  const m = l.match(/^\s*([A-Z_]+)\s*=\s*(.*?)\s*$/); if (m && !(m[1] in process.env)) process.env[m[1]] = m[2].replace(/^["']|["']$/g, "");
}
const KEY = process.env.UNSPLASH_ACCESS_KEY, PKEY = process.env.PEXELS_API_KEY;

// --- une ligne par image : [fichier, recherche Unsplash]. Le nombre de lignes = le nombre d'images de la page. ---
const GROUPS = {
  events: [   // evenements.html : 6 espaces
    ["evt1.jpg", "luxury hotel suite terrace city view"], ["evt2.jpg", "rooftop terrace garden dinner evening"],
    ["evt3.jpg", "restaurant private dining event table"], ["evt4.jpg", "hotel spa pool wellness"],
    ["evt5.jpg", "hotel salon lounge champagne"], ["evt6.jpg", "pastry chef workshop desserts"]],
  experiences: [   // experiences.html : 4 expériences
    ["exp-renaissance.jpg", "spa hammam sauna relaxation"], ["exp-famille.jpg", "family hotel breakfast suite"],
    ["exp-sens.jpg", "romantic dinner wine pairing restaurant"], ["exp-duo.jpg", "couple champagne hotel room"]],
  account: [   // espace client : offres + bandeau
    ["offer-hiver.jpg", "christmas market winter lights"], ["offer-spa.jpg", "spa towels morning pool"],
    ["offer-laundry.jpg", "folded white linen towels hotel"]],
  // --- V7 : espace client (une photo par page + statuts + aide + connexion). Sous-dossier public/images/espace/ ---
  espace1: [   // bandeaux des pages de l'espace client (13)
    ["espace/hero-apercu.jpg", "luxury hotel salon paris elegant"], ["espace/hero-reservations.jpg", "hotel salon luggage"],
    ["espace/hero-favoris.jpg", "luxury hotel suite bedroom white linen"], ["espace/hero-fidelite.jpg", "luxury hotel indoor pool evening"],
    ["espace/hero-releve.jpg", "hotel writing desk notebook pen lamp"], ["espace/hero-chambres.jpg", "hotel bedroom morning light window"],
    ["espace/hero-offres.jpg", "paris winter christmas lights hotel"], ["espace/hero-guides.jpg", "paris rooftops"],
    ["espace/hero-preferences.jpg", "hotel bed pillows white linen"], ["espace/hero-remarques.jpg", "hotel concierge desk salon"],
    ["espace/hero-informations.jpg", "hotel desk stationery letter"], ["espace/hero-parametres.jpg", "hotel key card door room"],
    ["espace/hero-aide.jpg", "hotel reception"]],
  espace2: [   // statuts du programme, rubriques d'aide, pages de connexion (11)
    ["espace/tier-classique.jpg", "hotel room classic bed linen"], ["espace/tier-argent.jpg", "hotel breakfast tray bed"], ["espace/tier-or.jpg", "luxury hotel suite"],
    ["espace/help-reservation.jpg", "hotel reservation suitcase passport"], ["espace/help-paiement.jpg", "hotel invoice reception desk"], ["espace/help-sejour.jpg", "hotel terrace breakfast morning"],
    ["espace/help-fidelite.jpg", "hotel spa towels candle"], ["espace/help-compte.jpg", "hotel desk laptop coffee"],
    ["espace/auth-login.jpg", "luxury hotel salon chandelier"], ["espace/auth-signup.jpg", "hotel suite bed window curtains"], ["espace/auth-verify.jpg", "hotel mailbox keys reception"]],
  guides: [   // index.html : « Guides et inspiration » (4 photos du quartier)
    ["guide1.jpg", "paris marais street architecture"], ["guide2.jpg", "montmartre paris sacre coeur streets"],
    ["guide3.jpg", "paris cafe terrace"], ["guide4.jpg", "seine river paris bridges sunset"]],
  site: [   // visuels métier manquants : chambres, restauration et bien-être
    ["room1.jpg", "luxury hotel bedroom classic neutral linen"], ["room2.jpg", "luxury hotel superior bedroom Paris"],
    ["room3.jpg", "luxury hotel deluxe bedroom sitting area"], ["room4.jpg", "luxury junior suite bedroom terrace"],
    ["room5.jpg", "luxury hotel presidential suite private terrace"],
    ["restaurant.jpg", "luxury hotel restaurant dining room"], ["rooftop.jpg", "Paris luxury hotel rooftop garden terrace"],
    ["garden.jpg", "luxury hotel rooftop garden dining"], ["terrace.jpg", "Paris hotel private room terrace"],
    ["pool.jpg", "luxury hotel indoor swimming pool"], ["patisserie.jpg", "French patisserie pastry display hotel"],
    ["reserve1.jpg", "luxury hotel bedroom reservation"], ["reserve2.jpg", "luxury hotel suite details"],
    ["spa.jpg", "luxury hotel spa wellness interior"], ["spa-club1.jpg", "luxury hotel spa indoor pool"],
    ["spa-club2.jpg", "luxury hotel hammam steam room"], ["spa-club3.jpg", "luxury hotel wellness relaxation"],
    ["spa-soins1.jpg", "luxury hotel spa massage treatment"]],
  roomCategories: [
    ["room-executive.jpg", "elegant hotel bedroom neutral decor", "BFSShtx4g-s"],
    ["room-premium.jpg", "luxury bedroom ornate chandelier", "Xph_EJ-22vE"],
    ["room-balcony.jpg", "luxury hotel room large bed and balcony view", "uZoA9WaygLQ"],
    ["room-terrace.jpg", "hotel bedroom with balcony and desk", "itKZS85p8v0"],
    ["room-prestige.jpg", "luxurious bedroom with four-poster bed", "Iko_wUSGExA"],
    ["room-junior.jpg", "luxury junior suite bedroom sitting area Paris"],
    ["room-aurel.jpg", "luxury presidential suite bedroom Paris private terrace"]
  ],
  pageHeroes: [
    ["hero-home.jpg", "luxury paris hotel facade haussmann architecture"],
    ["hero-rooms.jpg", "luxury paris hotel suite elegant bedroom"],
    ["hero-restaurant.jpg", "luxury paris hotel restaurant elegant dining room"],
    ["hero-spa.jpg", "luxury hotel indoor spa pool paris"],
    ["hero-experiences.jpg", "luxury paris hotel breakfast suite romantic"],
    ["hero-events.jpg", "luxury paris hotel rooftop event dinner"],
    ["hero-rooftop.jpg", "paris luxury hotel rooftop garden terrace"],
    ["hero-booking.jpg", "luxury paris hotel concierge reservation reception"],
    ["hero-contact.jpg", "elegant paris hotel concierge reception"],
    ["hero-stay.jpg", "luxury hotel suite room service paris"],
    ["hero-services.jpg", "luxury hotel restaurant spa concierge paris"],
    ["room3.jpg", "luxury hotel deluxe bedroom sitting area"],
    ["room4.jpg", "luxury junior suite bedroom terrace paris"],
    ["room5.jpg", "luxury presidential suite bedroom private terrace paris"]
  ],
  hero: [["hero.jpg", "luxury hotel paris facade"]]       // image d'affiche du hero (poster de la vidéo)
};
const args = process.argv.slice(2), DRY = args.includes("--dry");
const wanted = args.filter(a => !a.startsWith("--"));
const run = k => !wanted.length || wanted.includes(k);
const DONE_FILE = path.join(ROOT, ".unsplash-done.json"), FORCE = args.includes("--force");
const done = new Set(!FORCE && fs.existsSync(DONE_FILE) ? JSON.parse(fs.readFileSync(DONE_FILE, "utf8")) : []);
const markDone = f => { done.add(f); fs.writeFileSync(DONE_FILE, JSON.stringify([...done], null, 1)); };
const used = new Set(), credits = [];
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function api(url, headers) {
  for (let t = 1; t <= 3; t++) {
    const r = await fetch(url, { headers });
    if (r.ok) return r;
    if (r.status === 429 || (r.status === 403 && /rate/i.test(await r.clone().text()))) { console.log("  limite d'appels atteinte (50/heure en mode démo) : relancez la même commande dans une heure, les images déjà téléchargées sont ignorées."); process.exit(1); }
    if (t === 3) throw new Error(`HTTP ${r.status} sur ${new URL(url).pathname}`);
    await sleep(800 * t);
  }
}
const save = async (url, file, headers) => { const r = await api(url, headers); fs.writeFileSync(file, Buffer.from(await r.arrayBuffer())); return fs.statSync(file).size; };

async function photo([file, q, photoId]) {
  const target = path.join(IMG, file);
  if (!FORCE && fs.existsSync(target) && !DRY) return console.log(`  déjà présent  ${file}`);
  const h = { Authorization: `Client-ID ${KEY}`, "Accept-Version": "v1" };
  // Si la recherche ne donne rien, on la raccourcit mot par mot (jusqu'à 1 mot) avant d'abandonner.
  let pick = null;
  if (photoId) {
    const res = await api(`${UNSPLASH}/photos/${encodeURIComponent(photoId)}`, h);
    pick = await res.json();
    if (used.has(pick.id)) throw new Error(`Photo Unsplash déjà utilisée dans ce groupe : ${photoId}`);
  } else {
    let words = q.split(" ");
    while (!pick && words.length) {
      const res = await (await api(`${UNSPLASH}/search/photos?query=${encodeURIComponent(words.join(" "))}&per_page=12&orientation=landscape&content_filter=high`, h)).json();
      pick = (res.results || []).find(p => !used.has(p.id));          // une photo différente par emplacement
      if (!pick) words.pop();
    }
  }
  if (!pick) return console.log(`  RIEN trouvé   ${file}  («${q}»)`);
  used.add(pick.id);
  if (DRY) return console.log(`  [dry] ${file}  <-  ${pick.user.name} (${pick.id})`);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  if (fs.existsSync(target)) { const b = path.join(BACKUP, file); fs.mkdirSync(path.dirname(b), { recursive: true }); if (!fs.existsSync(b)) fs.copyFileSync(target, b); }   // sauvegarde de l'ancienne image
  const raw = pick.urls.raw || pick.urls.regular, sep = raw.includes("?") ? "&" : "?";
  const kb = Math.round(await save(`${raw}${sep}w=1800&q=80&fit=crop&fm=jpg`, target) / 1024);
  await api(pick.links.download_location, h).catch(() => {});             // exigé par Unsplash pour compter le téléchargement
  credits.push(`${file} : ${pick.user.name} - ${pick.links.html}`);
  markDone(file);
  console.log(`  OK  ${file}  ${kb} Ko  (${pick.user.name})`);
}

async function video() {
  if (!PKEY) return console.log("  Vidéo ignorée : Unsplash ne propose que des photos. Ajoutez PEXELS_API_KEY=... dans .env (clé gratuite sur pexels.com/api) pour télécharger une vidéo.");
  const res = await (await api(`${PEXELS}/videos/search?query=${encodeURIComponent("luxury hotel")}&orientation=landscape&size=medium&per_page=15`, { Authorization: PKEY })).json();
  const cands = (res.videos || []).filter(v => v.duration >= 8 && v.duration <= 40).map(v => ({ v, f: (v.video_files || []).filter(f => f.file_type === "video/mp4" && f.width >= 1280 && f.width <= 1920).sort((a, b) => a.width - b.width)[0] })).filter(x => x.f);
  if (!cands.length) return console.log("  Aucune vidéo adaptée trouvée.");
  const { v, f } = cands[0];
  if (DRY) return console.log(`  [dry] hero.mp4  <-  ${v.user.name} (${f.width}px)`);
  const mb = (await save(f.link, path.join(IMG, "hero.mp4")) / 1048576).toFixed(1);
  credits.push(`hero.mp4 (vidéo) : ${v.user.name} - ${v.url} (Pexels)`);
  console.log(`  OK  hero.mp4  ${mb} Mo  (${v.user.name})`);
}

if (!KEY && !DRY) { console.error("Clé manquante : créez un fichier .env à la racine du projet avec la ligne UNSPLASH_ACCESS_KEY=votre_clé"); process.exit(1); }
fs.mkdirSync(IMG, { recursive: true });
for (const [k, list] of Object.entries(GROUPS)) { if (!run(k)) continue; console.log(`\n${k} (${list.length} image${list.length > 1 ? "s" : ""})`); for (const it of list) { try { await photo(it); } catch (e) { console.log(`  ERREUR ${it[0]} : ${e.message}`); } } }
if (run("hero") || run("video")) { console.log("\nvidéo du hero"); try { await video(); } catch (e) { console.log("  ERREUR vidéo : " + e.message); } }
if (credits.length && !DRY) {   // crédits : on remplace les lignes des fichiers mis à jour
  const old = fs.existsSync(CREDITS) ? fs.readFileSync(CREDITS, "utf8").split(/\r?\n/).filter(l => l.trim() && !credits.some(c => l.startsWith(c.split(" ")[0] + " "))) : [];
  fs.writeFileSync(CREDITS, [...old, ...credits].join("\n") + "\n");
}
console.log(DRY ? "\nSimulation terminée." : "\nTerminé. Rechargez le site avec Ctrl+F5.");
