import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const OUT = path.join(ROOT, "public", "images", "blanchisserie");
const ENV = path.join(ROOT, ".env");
if (fs.existsSync(ENV)) for (const line of fs.readFileSync(ENV, "utf8").split(/\r?\n/)) {
  const m = line.match(/^\s*([A-Z_]+)\s*=\s*(.*?)\s*$/);
  if (m && !(m[1] in process.env)) process.env[m[1]] = m[2].replace(/^["']|["']$/g, "");
}
const KEY = process.env.UNSPLASH_ACCESS_KEY;
if (!KEY) throw new Error("UNSPLASH_ACCESS_KEY absent de application/.env");

const ITEMS = [
  ["articles/chemise", "white dress shirt hanger light background"],
  ["articles/chemisier", "elegant blouse silk light background"],
  ["articles/t-shirt", "white t-shirt folded light background"],
  ["articles/polo", "polo shirt clothing light background"],
  ["articles/debardeur", "tank top clothing light background"],
  ["articles/sweatshirt", "sweatshirt clothing light background"],
  ["articles/pantalon", "tailored trousers folded light background"],
  ["articles/jean", "blue jeans folded light background"],
  ["articles/short", "shorts clothing light background"],
  ["articles/jupe", "skirt clothing light background"],
  ["articles/legging", "leggings clothing light background"],
  ["articles/veste", "tailored jacket light background"],
  ["articles/blazer", "blazer jacket clothing light background"],
  ["articles/costume", "men suit clothing light background"],
  ["articles/gilet", "waistcoat vest clothing light background"],
  ["articles/manteau", "winter coat clothing light background"],
  ["articles/impermeable", "trench coat raincoat light background"],
  ["articles/robe", "elegant dress light background"],
  ["articles/robe-soiree", "evening gown dress light background"],
  ["articles/robe-cocktail", "cocktail dress light background"],
  ["articles/ensemble", "women suit set clothing light background"],
  ["articles/tenue-traditionnelle", "traditional embroidered clothing light background"],
  ["articles/pull", "knit sweater folded light background"],
  ["articles/cardigan", "cardigan knitwear light background"],
  ["articles/gilet-laine", "wool vest knitwear light background"],
  ["articles/cachemire", "cashmere sweater folded light background"],
  ["articles/soie", "silk garment fabric light background"],
  ["articles/pyjama", "pajamas folded light background"],
  ["articles/chemise-nuit", "nightgown sleepwear light background"],
  ["articles/sous-vetement", "underwear clothing light background"],
  ["articles/chaussettes", "socks folded light background"],
  ["articles/foulard", "silk scarf light background"],
  ["articles/echarpe", "wool scarf light background"],
  ["articles/cravate", "silk necktie tie light background"],
  ["articles/lingerie", "lingerie lace light background"],
  ["articles/linge_de_corps", "folded white linen towels light background"],
  ["prestations/lavage-pliage", "clean folded laundry light background"],
  ["prestations/lavage-repassage", "folded pressed clothes light background"],
  ["prestations/repassage", "ironing clothes light background"],
  ["prestations/nettoyage-sec", "dry cleaning garment cover light background"],
  ["prestations/textiles-delicats", "delicate garment care silk light background"],
  ["hero", "elegant folded white shirts laundry atelier light"],
  ["sections/feature-01", "steam ironing shirt atelier"],
  ["sections/feature-02", "clothes on hangers light atelier"]
];

const used = new Set();
const hashes = new Set();
const credits = [];
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function api(url) {
  const res = await fetch(url, {
    headers: { Authorization: `Client-ID ${KEY}`, "Accept-Version": "v1" }
  });
  if (!res.ok) throw new Error(`Unsplash HTTP ${res.status}`);
  return res.json();
}

async function download(item) {
  const [name, query] = item;
  const target = path.join(OUT, `${name}.jpg`);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  const data = await api(`https://api.unsplash.com/search/photos?query=${encodeURIComponent(query)}&per_page=10&orientation=squarish&content_filter=high`);
  const pick = (data.results || []).find(photo => !used.has(photo.id));
  if (!pick) throw new Error(`aucun résultat pour « ${query} »`);
  used.add(pick.id);
  const raw = pick.urls.raw || pick.urls.regular;
  const sep = raw.includes("?") ? "&" : "?";
  const res = await fetch(`${raw}${sep}w=1200&h=1000&fit=crop&crop=entropy&q=82&fm=jpg`);
  if (!res.ok) throw new Error(`téléchargement HTTP ${res.status}`);
  const buffer = Buffer.from(await res.arrayBuffer());
  const hash = crypto.createHash("sha256").update(buffer).digest("hex");
  if (hashes.has(hash)) throw new Error("image en doublon");
  hashes.add(hash);
  fs.writeFileSync(target, buffer);
  credits.push({ file: `${name}.jpg`, query, id: pick.id, author: pick.user.name, page: pick.links.html, description: pick.alt_description || "" });
  console.log(`OK ${name}.jpg ${Math.round(buffer.length / 1024)} Ko — ${pick.alt_description || pick.user.name}`);
}

for (const item of ITEMS) {
  for (let attempt = 1; attempt <= 2; attempt++) {
    try { await download(item); break; }
    catch (error) {
      console.log(`ESSAI ${attempt} ${item[0]} : ${error.message}`);
      if (attempt === 2) credits.push({ file: `${item[0]}.jpg`, query: item[1], error: error.message });
      await sleep(1200);
    }
  }
  await sleep(350);
}
fs.writeFileSync(path.join(OUT, "unsplash-credits.json"), JSON.stringify(credits, null, 2));
const failures = credits.filter(c => c.error);
console.log(`TERMINE ${credits.length - failures.length}/${ITEMS.length} images, échecs=${failures.length}`);
if (failures.length) process.exitCode = 1;
