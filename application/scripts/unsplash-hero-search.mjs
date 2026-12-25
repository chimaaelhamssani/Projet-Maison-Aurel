// Script local (Node) : recherche Unsplash /search/photos + téléchargement des photos hero.
// Lire UNSPLASH_ACCESS_KEY depuis application/.env (jamais affiché, jamais committé).
// Usage : node scripts/unsplash-hero-search.mjs   (depuis application/)

import fs from "fs";
import path from "path";

const ROOT = process.cwd();
const ENV_FILE = path.join(ROOT, ".env");
const OUT_DIR = path.join(ROOT, "public", "images");
const SUMMARY_FILE = path.join(ROOT, "unsplash-hero-summary.json");

const QUERIES = [
  "Paris hotel facade",
  "Haussmann building Paris",
  "Paris rooftops zinc",
  "elegant hotel salon",
  "boutique hotel Paris",
  "luxury hotel room",
];
const PER_PAGE = 3;
const MAX_BYTES = 500 * 1024; // objectif < 500 Ko

function loadEnv() {
  if (!fs.existsSync(ENV_FILE)) return {};
  const text = fs.readFileSync(ENV_FILE, "utf8");
  const env = {};
  for (const line of text.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#")) continue;
    const eq = trimmed.indexOf("=");
    if (eq === -1) continue;
    const key = trimmed.slice(0, eq).trim();
    const value = trimmed.slice(eq + 1).trim();
    env[key] = value;
  }
  return env;
}

const env = loadEnv();
const ACCESS_KEY = env.UNSPLASH_ACCESS_KEY;
if (!ACCESS_KEY) {
  console.error("UNSPLASH_ACCESS_KEY introuvable dans .env");
  process.exit(1);
}
console.log("Clé Unsplash chargée depuis .env (non affichée).");

async function apiGet(url) {
  const res = await fetch(url, {
    headers: {
      Authorization: `Client-ID ${ACCESS_KEY}`,
      "Accept-Version": "v1",
    },
  });
  if (!res.ok) {
    const txt = await res.text().catch(() => "");
    throw new Error(`API ${res.status} ${res.statusText} ${txt}`);
  }
  return res.json();
}

function slugify(s) {
  return s.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/-+/g, "-").replace(/^-|-$/g, "");
}

function downloadUrl(urlPhoto, width = 1920, quality = 75) {
  const u = new URL(urlPhoto);
  u.searchParams.set("w", String(width));
  u.searchParams.set("q", String(quality));
  u.searchParams.set("fm", "jpg");
  return u.toString();
}

async function downloadImage(url, dest) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`DL ${res.status} ${res.statusText}`);
  const ct = res.headers.get("content-type") || "";
  if (!ct.startsWith("image/")) throw new Error(`Pas une image : ${ct}`);
  const buf = Buffer.from(await res.arrayBuffer());
  fs.writeFileSync(dest, buf);
  return { bytes: buf.length, contentType: ct };
}

const results = [];
let totalReq = 0;

for (const query of QUERIES) {
  const url = `https://api.unsplash.com/search/photos?query=${encodeURIComponent(query)}&orientation=landscape&per_page=${PER_PAGE}&order_by=relevant&content_filter=low`;
  totalReq++;
  let data;
  try {
    data = await apiGet(url);
  } catch (err) {
    console.error(`ERREUR recherche "${query}":`, err.message);
    continue;
  }
  const photos = data.results || [];
  console.log(`\n=== "${query}" : ${photos.length} résultat(s) ===`);
  for (const p of photos) {
    const user = p.user || {};
    const photo = {
      query,
      id: p.id,
      slug: p.slug,
      photographer: user.name || "Inconnu",
      photographerUsername: user.username || "",
      photographerProfile: user.links?.html || "",
      photoPage: p.links?.html || "",
      description: p.description || p.alt_description || "",
      width: p.width,
      height: p.height,
      color: p.color,
      urlsRegular: p.urls?.regular,
      urlsSmall: p.urls?.small,
      downloaded: null,
      file: null,
      bytes: null,
      credit: `Photo by ${user.name || "Inconnu"} on Unsplash`,
    };
    // Télécharger (regular d'abord, sinon small si trop lourd)
    let chosenUrl = photo.urlsRegular;
    let fileName = `hero-unsplash-${slugify(query)}-${p.id}.jpg`;
    let dest = path.join(OUT_DIR, fileName);
    let ok = false;
    for (const candidate of [photo.urlsRegular, photo.urlsSmall].filter(Boolean)) {
      try {
        const dlUrl = downloadUrl(candidate, 1920, 75);
        const info = await downloadImage(dlUrl, dest);
        if (info.bytes <= MAX_BYTES) {
          photo.downloaded = dlUrl;
          photo.file = path.relative(ROOT, dest);
          photo.bytes = info.bytes;
          photo.contentType = info.contentType;
          ok = true;
          break;
        } else {
          console.log(`  ${p.id} : ${(info.bytes / 1024).toFixed(0)} Ko (trop lourd, essai small)`);
        }
      } catch (err) {
        console.error(`  DL échec ${p.id}:`, err.message);
      }
    }
    if (!ok && photo.urlsSmall) {
      // dernier recours small
      try {
        const dlUrl = downloadUrl(photo.urlsSmall, 1920, 75);
        const info = await downloadImage(dlUrl, dest);
        photo.downloaded = dlUrl;
        photo.file = path.relative(ROOT, dest);
        photo.bytes = info.bytes;
        photo.contentType = info.contentType;
        ok = true;
      } catch (err) {
        console.error(`  DL small échec ${p.id}:`, err.message);
      }
    }
    if (ok) {
      results.push(photo);
      console.log(`  OK ${p.id} ${photo.photographer} | ${photo.width}x${photo.height} | ${(photo.bytes / 1024).toFixed(0)} Ko | ${photo.description.slice(0, 90)}`);
    } else {
      console.log(`  SKIP ${p.id} (téléchargement échoué ou trop lourd)`);
    }
  }
  // petite pause entre requêtes pour respecter le rate limit
  await new Promise((r) => setTimeout(r, 700));
}

fs.writeFileSync(SUMMARY_FILE, JSON.stringify({ totalReq, count: results.length, results }, null, 2));
console.log(`\nTerminé. ${results.length} photo(s) téléchargée(s). Résumé : ${SUMMARY_FILE}`);
