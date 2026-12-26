const path = require("path");
const root = "C:\\Users\\USER\\Downloads\\MAISON_AUREL";
const { chromium } = require(path.join(root, "application", "node_modules", "playwright"));
const out = path.join(root, "presentation-assets", "captures-v2");
const BASE = "http://127.0.0.1:8083";
async function token(email) {
  const r = await fetch(BASE + "/api/auth/connexion", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ email, mot_de_passe: "Test1234!" }) });
  return r.json();
}
async function mask(page) {
  await page.evaluate(() => {
    const re = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/g;
    const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT); const n = [];
    while (w.nextNode()) n.push(w.currentNode);
    for (const t of n) if (re.test(t.nodeValue || "")) t.nodeValue = (t.nodeValue || "").replace(re, "••••••@••••••");
    document.querySelectorAll('input[type="password"]').forEach(i => { i.value = ""; });
    document.querySelectorAll('input[type="email"]').forEach(i => { if (i.value) i.value = "••••••@••••••"; });
  });
}
async function shot(page, name) { await mask(page); await page.screenshot({ path: path.join(out, name + ".png") }); console.log("CAPTURE", name); }
(async () => {
  const browser = await chromium.launch({ channel: "msedge", headless: true });
  const rec = await token("demo.reception@maison-aurel.test");
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  await ctx.addInitScript(s => localStorage.setItem("aurel_session", JSON.stringify(s)), { token: rec.token, role: rec.role });
  async function staffTab(tab, name, scroll = 0) {
    const p = await ctx.newPage();
    p.on("dialog", d => d.dismiss());
    await p.goto(BASE + "/staff.html", { waitUntil: "load" });
    await p.evaluate(t => { location.hash = t; location.reload(); }, tab);
    await p.waitForLoadState("load");
    await p.waitForTimeout(3000);
    if (scroll) { await p.evaluate(y => window.scrollTo(0, y), scroll); await p.waitForTimeout(600); }
    await shot(p, name);
    await p.close();
  }
  await staffTab("sej", "11-sejours-checkout", 140);
  await staffTab("requests", "12-services", 120);
  await staffTab("fac", "13-factures-paiements", 140);

  // reception tab + check-in dialog on reservation 68 (last button)
  const rp = await ctx.newPage();
  rp.on("dialog", d => d.dismiss());
  await rp.goto(BASE + "/staff.html#res", { waitUntil: "load" });
  await rp.waitForTimeout(3000);
  await rp.evaluate(() => window.scrollTo(0, 120));
  const btns = rp.locator("[data-checkin]");
  const count = await btns.count();
  console.log("checkin buttons", count);
  if (count) {
    await btns.nth(count - 1).scrollIntoViewIfNeeded();
    await btns.nth(count - 1).click();
    await rp.waitForTimeout(1800);
    await shot(rp, "10-checkin");
  }
  await rp.close();

  // client blanchisserie scrolled to request form
  const cl = await token("demo.client@maison-aurel.test");
  const cctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  await cctx.addInitScript(s => localStorage.setItem("aurel_session", JSON.stringify(s)), { token: cl.token, role: cl.role });
  const cp = await cctx.newPage();
  await cp.goto(BASE + "/blanchisserie.html", { waitUntil: "load" });
  await cp.waitForTimeout(3000);
  await cp.evaluate(() => { const h = [...document.querySelectorAll('h1,h2,h3')].find(x => /Demander un service/i.test(x.textContent)); if (h) h.scrollIntoView({ block: 'start' }); window.scrollBy(0, -80); });
  await cp.waitForTimeout(800);
  await shot(cp, "07-blanchisserie");
  await cctx.close();

  // booking step 2 scrolled a bit to show cards
  const anon = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  const bp = await anon.newPage();
  await bp.goto(BASE + "/booking.html", { waitUntil: "load" });
  await bp.waitForTimeout(1200);
  await bp.fill('#booking-step-1 [name="arrival"]', "2028-04-10");
  await bp.fill('#booking-step-1 [name="departure"]', "2028-04-12");
  await bp.click('#booking-step-1 button[type="submit"]');
  await bp.waitForTimeout(2500);
  await bp.evaluate(() => window.scrollTo(0, 220));
  await bp.waitForTimeout(500);
  await shot(bp, "03-reservation");
  await anon.close();
  await browser.close();
  console.log("DONE FIX");
})().catch(e => { console.error(e); process.exit(1); });
