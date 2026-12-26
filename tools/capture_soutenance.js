const fs = require("fs");
const path = require("path");
const root = "C:\\Users\\USER\\Downloads\\MAISON_AUREL";
const { chromium } = require(path.join(root, "application", "node_modules", "playwright"));
const out = path.join(root, "presentation-assets", "captures-v2");
fs.mkdirSync(out, { recursive: true });
const BASE = "http://127.0.0.1:8083";

async function token(email, password = "Test1234!") {
  const r = await fetch(BASE + "/api/auth/connexion", {
    method: "POST", headers: { "content-type": "application/json" },
    body: JSON.stringify({ email, mot_de_passe: password })
  });
  if (!r.ok) throw new Error("Login failed " + email + " " + r.status);
  return r.json();
}

async function mask(page) {
  await page.evaluate(() => {
    const emailRe = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/g;
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    const nodes = [];
    while (walker.nextNode()) nodes.push(walker.currentNode);
    for (const n of nodes) if (emailRe.test(n.nodeValue || "")) n.nodeValue = (n.nodeValue || "").replace(emailRe, "••••••@••••••");
    document.querySelectorAll('input[type="password"]').forEach(i => { i.value = ""; i.setAttribute("value", ""); });
    document.querySelectorAll('input[type="email"]').forEach(i => { if (i.value) { i.value = "••••••@••••••"; } });
  });
}

async function shot(page, name) {
  await mask(page);
  await page.screenshot({ path: path.join(out, name + ".png"), fullPage: false });
  console.log("CAPTURE", name);
}

(async () => {
  const browser = await chromium.launch({ channel: "msedge", headless: true });
  const anon = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  const p = await anon.newPage();
  p.on("dialog", d => d.dismiss());

  // Public pages
  await p.goto(BASE + "/index.html", { waitUntil: "load" });
  await p.waitForTimeout(2500);
  await shot(p, "01-accueil");

  await p.goto(BASE + "/rooms.html", { waitUntil: "load" });
  await p.waitForTimeout(2000);
  await p.locator("#chambres").scrollIntoViewIfNeeded();
  await p.waitForTimeout(800);
  await shot(p, "02-chambres");

  await p.goto(BASE + "/booking.html", { waitUntil: "load" });
  await p.waitForTimeout(1500);
  await p.fill('#booking-step-1 [name="arrival"]', "2028-04-10");
  await p.fill('#booking-step-1 [name="departure"]', "2028-04-12");
  await p.click('#booking-step-1 button[type="submit"]');
  await p.waitForTimeout(2500);
  await shot(p, "03-reservation");

  await p.goto(BASE + "/offres.html", { waitUntil: "load" });
  await p.waitForTimeout(2500);
  await p.locator("#offres").scrollIntoViewIfNeeded();
  await p.waitForTimeout(800);
  await shot(p, "04-offres");

  await p.goto(BASE + "/restaurant.html", { waitUntil: "load" });
  await p.waitForTimeout(2500);
  await shot(p, "05-restaurant");

  await p.goto(BASE + "/spa.html", { waitUntil: "load" });
  await p.waitForTimeout(3500);
  await p.locator("#spa-api-services").scrollIntoViewIfNeeded().catch(() => {});
  await p.waitForTimeout(1000);
  await shot(p, "06-spa");

  // Client session
  const client = await token("demo.client@maison-aurel.test");
  const cctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  await cctx.addInitScript(s => localStorage.setItem("aurel_session", JSON.stringify(s)), { token: client.token, role: client.role });
  const cp = await cctx.newPage();
  cp.on("dialog", d => d.dismiss());

  await cp.goto(BASE + "/blanchisserie.html", { waitUntil: "load" });
  await cp.waitForTimeout(3500);
  await shot(cp, "07-blanchisserie");

  await cp.goto(BASE + "/account.html", { waitUntil: "load" });
  await cp.waitForTimeout(3500);
  await shot(cp, "08-espace-client");

  // Reception session
  const rec = await token("demo.reception@maison-aurel.test");
  const rctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  await rctx.addInitScript(s => localStorage.setItem("aurel_session", JSON.stringify(s)), { token: rec.token, role: rec.role });
  const rp = await rctx.newPage();
  rp.on("dialog", d => d.dismiss());

  await rp.goto(BASE + "/staff.html#res", { waitUntil: "load" });
  await rp.waitForTimeout(3000);
  await shot(rp, "09-reception");

  // check-in dialog (do not submit)
  const checkinBtn = rp.locator("[data-checkin]").first();
  if (await checkinBtn.count()) {
    await checkinBtn.click();
    await rp.waitForTimeout(1800);
    await shot(rp, "10-checkin");
    await rp.locator("#dlg-x").click().catch(() => {});
  } else {
    console.log("NO CHECKIN BUTTON");
  }

  await rp.goto(BASE + "/staff.html#sej", { waitUntil: "load" });
  await rp.waitForTimeout(2500);
  await shot(rp, "11-sejours-checkout");

  await rp.goto(BASE + "/staff.html#requests", { waitUntil: "load" });
  await rp.waitForTimeout(3000);
  await shot(rp, "12-services");

  await rp.goto(BASE + "/staff.html#fac", { waitUntil: "load" });
  await rp.waitForTimeout(3000);
  await shot(rp, "13-factures-paiements");

  // Finance session for dashboard
  const fin = await token("demo.finance@maison-aurel.test");
  const fctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  await fctx.addInitScript(s => localStorage.setItem("aurel_session", JSON.stringify(s)), { token: fin.token, role: fin.role });
  const fp = await fctx.newPage();
  fp.on("dialog", d => d.dismiss());
  await fp.goto(BASE + "/staff.html#bord", { waitUntil: "load" });
  await fp.waitForTimeout(3500);
  await shot(fp, "14-tableau-bord");

  await browser.close();
  console.log("DONE");
})().catch(e => { console.error(e); process.exit(1); });
