// Telecharge depuis Unsplash les images manquantes de public/images.
// A placer dans le dossier "application", puis :  node telecharger-images.mjs
import fs from "node:fs";
import path from "node:path";

const API = process.env.UNSPLASH_API || "https://api.unsplash.com";
const env = fs.existsSync(".env") ? fs.readFileSync(".env", "utf8") : "";
const KEY = process.env.UNSPLASH_ACCESS_KEY || env.match(/^\s*UNSPLASH_ACCESS_KEY\s*=\s*["']?([^"'\r\n]+)/m)?.[1]?.trim();
if (!KEY) { console.error("Cle manquante : definissez UNSPLASH_ACCESS_KEY."); process.exit(1); }
if (!fs.existsSync("public")) { console.error("Lancez ce script dans le dossier 'application' (celui qui contient public)."); process.exit(1); }

const Q = {
  bar: "hotel lounge coffee counter", bath: "marble hotel bathroom", chef: "chef plating dish kitchen",
  evt1: "luxury hotel suite terrace", evt2: "rooftop garden dinner table", evt3: "private dining room restaurant",
  evt4: "hotel spa pool", evt5: "elegant hotel salon lounge", evt6: "pastry chef desserts",
  "exp-duo": "couple hotel room breakfast", "exp-famille": "family hotel breakfast", "exp-renaissance": "hammam spa relaxation",
  "exp-sens": "fine dining candlelight table", exp1: "paris walk morning", exp2: "afternoon tea hotel",
  garden: "parisian hotel garden courtyard", guide1: "paris streets architecture", guide2: "paris museum",
  guide3: "paris flower market", guide4: "seine river paris", hero: "luxury hotel facade paris evening",
  laundry: "folded white shirts laundry", salon: "luxury hotel salon interior", "menu-brunch": "brunch table",
  "menu-carte": "gourmet dish fine dining", "menu-cocktails": "fruit mocktail glass", "menu-salon": "coffee and pastries",
  "menu-nouvelan": "festive dinner table decoration", "menu-petitdej": "hotel breakfast croissant",
  "offer-hiver": "hot chocolate winter", "offer-laundry": "pressed shirts hanger", "offer-spa": "spa towels stones",
  patisserie: "french pastry", pool: "indoor hotel pool", reserve1: "restaurant table setting", reserve2: "massage room spa",
  restaurant: "elegant restaurant interior", rooftop: "paris rooftop terrace", room1: "classic hotel room bed",
  room2: "bright hotel bedroom desk", room3: "hotel room bathtub", room4: "junior suite living room",
  room5: "penthouse hotel suite", "spa-club1": "gym fitness room hotel", "spa-club2": "sauna interior",
  "spa-club3": "swimming pool spa", "spa-soins1": "facial treatment spa", spa: "spa interior calm", terrace: "hotel terrace chairs"
};

// liste des images reellement utilisees par le site
const files = [];
const walk = d => fs.readdirSync(d, { withFileTypes: true }).forEach(e => {
  const p = path.join(d, e.name);
  if (e.isDirectory()) walk(p); else if (/\.(html|js|css)$/.test(e.name)) files.push(p);
});
walk("public");
const wanted = [...new Set(files.flatMap(f => fs.readFileSync(f, "utf8").match(/images\/[\w-]+\.jpg/g) || []))].sort();
const dir = path.join("public", "images");
fs.mkdirSync(dir, { recursive: true });
const headers = { Authorization: "Client-ID " + KEY, "Accept-Version": "v1" };
const used = new Set();
let done = 0;

for (const rel of wanted) {
  const name = path.basename(rel, ".jpg"), target = path.join(dir, name + ".jpg");
  if (fs.existsSync(target)) continue;                       // ne remplace jamais une image existante
  try {
    const r = await fetch(`${API}/search/photos?orientation=landscape&content_filter=high&per_page=10&query=${encodeURIComponent(Q[name] || "luxury hotel")}`, { headers });
    if (r.status === 401) { console.error("Cle Unsplash refusee."); process.exit(1); }
    if (r.status === 403 || r.status === 429) { console.log("\nLimite Unsplash atteinte : relancez la meme commande dans 1 heure."); break; }
    if (!r.ok) throw new Error("erreur " + r.status);
    const photo = (await r.json()).results.find(p => !used.has(p.id));
    if (!photo) throw new Error("aucune photo trouvee");
    used.add(photo.id);
    const img = await fetch(photo.urls.raw + "&w=1600&q=80&fm=jpg&fit=max");
    if (!img.ok) throw new Error("telechargement " + img.status);
    fs.writeFileSync(target, Buffer.from(await img.arrayBuffer()));
    await fetch(photo.links.download_location, { headers });  // demande par les regles Unsplash
    fs.appendFileSync("CREDITS-PHOTOS.txt", `${name}.jpg : ${photo.user.name} (Unsplash) ${photo.links.html}\n`);
    console.log("OK", ++done, name + ".jpg");
  } catch (e) { console.log("ECHEC", name, "-", e.message); }
}
console.log(`\n${wanted.filter(w => fs.existsSync(path.join("public", w))).length} / ${wanted.length} images presentes.`);
