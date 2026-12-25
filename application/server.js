// Serveur de développement MAISON AUREL : proxy vers Spring Boot / PostgreSQL.
// Lancer : node server.js
const http = require("http");
const https = require("https");
const fs = require("fs");
const path = require("path");

try { process.loadEnvFile(path.join(__dirname, ".env")); } catch { /* .env local absent : Spring utilise ses propres variables */ }

const PORT = Number(process.env.PORT) || 5000;
const API_BACKEND = process.env.API_BACKEND || "http://localhost:8080";
const PUBLIC = path.join(__dirname, "public");

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".json": "application/json",
  ".svg": "image/svg+xml",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".png": "image/png",
  ".webp": "image/webp",
  ".ico": "image/x-icon",
  ".woff2": "font/woff2"
};

function json(res, status, data) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" });
  res.end(JSON.stringify(data));
}

function proxyApi(req, res) {
  let target;
  try { target = new URL(req.url, API_BACKEND); }
  catch { return json(res, 500, { message: "API_BACKEND invalide." }); }

  const transport = target.protocol === "https:" ? https : http;
  const upstream = transport.request({
    protocol: target.protocol,
    hostname: target.hostname,
    port: target.port || (target.protocol === "https:" ? 443 : 80),
    method: req.method,
    path: target.pathname + target.search,
    headers: { ...req.headers, host: target.host }
  }, response => {
    res.writeHead(response.statusCode || 502, response.headers);
    response.pipe(res);
  });
  upstream.on("error", error => {
    console.error("[API proxy]", error.message);
    if (!res.headersSent) json(res, 502, { message: "Backend Spring Boot injoignable. Lancez-le sur " + API_BACKEND + "." });
  });
  req.pipe(upstream);
}

function serveStatic(req, res) {
  let pathname;
  try { pathname = decodeURIComponent(new URL(req.url, "http://localhost").pathname); }
  catch { return json(res, 400, { message: "URL invalide." }); }
  if (pathname.split("/").some(part => part.startsWith("."))) return notFound(res);

  let file = path.join(PUBLIC, pathname);
  if (!file.startsWith(PUBLIC)) return notFound(res);
  if (pathname.endsWith("/")) file = path.join(PUBLIC, "index.html");
  if (!path.extname(file) && fs.existsSync(file + ".html")) file += ".html";

  fs.stat(file, (error, stats) => {
    if (error || !stats.isFile()) return notFound(res);
    res.writeHead(200, {
      "Content-Type": MIME[path.extname(file).toLowerCase()] || "application/octet-stream",
      "Cache-Control": "no-store"
    });
    fs.createReadStream(file).pipe(res);
  });
}

function notFound(res) {
  const page = path.join(PUBLIC, "404.html");
  res.writeHead(404, { "Content-Type": "text/html; charset=utf-8" });
  fs.existsSync(page) ? fs.createReadStream(page).pipe(res) : res.end("404");
}

http.createServer((req, res) => {
  const pathname = new URL(req.url, "http://localhost").pathname;
  if (pathname.startsWith("/api/")) return proxyApi(req, res);
  return serveStatic(req, res);
}).listen(PORT, () => {
  console.log(`MAISON AUREL : http://localhost:${PORT}`);
  console.log(`API Spring Boot : ${API_BACKEND}`);
});
