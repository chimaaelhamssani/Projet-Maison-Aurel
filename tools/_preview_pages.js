const path = require("path");
const { chromium } = require(path.join("C:\\Users\\USER\\Downloads\\MAISON_AUREL", "application", "node_modules", "playwright"));
(async () => {
  const browser = await chromium.launch({ channel: "msedge", headless: true });
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, locale: "fr-FR" });
  const page = await ctx.newPage();
  const errors = [];
  page.on("console", m => { if (m.type() === "error") errors.push("CONSOLE: " + m.text()); });
  page.on("pageerror", e => errors.push("PAGEERROR: " + e.message));
  page.on("response", r => { if (r.status() >= 400) errors.push(`HTTP ${r.status()} ${r.url()}`); });
  for (const p of ["index.html", "rooms.html", "booking.html", "offres.html", "restaurant.html", "spa.html", "blanchisserie-maison.html"]) {
    errors.length = 0;
    await page.goto("http://127.0.0.1:8083/" + p, { waitUntil: "load", timeout: 30000 }).catch(e => errors.push("GOTO: " + e.message));
    await page.waitForTimeout(2500);
    console.log(p, "| title=", await page.title(), "| h1=", (await page.locator("h1").allTextContents()).join(" / ").slice(0, 80), "| errors=", errors.slice(0, 2).join(" ;; "));
  }
  await browser.close();
})();
