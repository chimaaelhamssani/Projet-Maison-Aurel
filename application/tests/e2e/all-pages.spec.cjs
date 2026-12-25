const { test, expect } = require("@playwright/test");

const pages = [
  "403.html", "404.html", "account.html", "accueil-v2.html", "aide.html",
  "blanchisserie.html", "blanchisserie-maison.html", "booking.html", "booking-spa.html", "cgv.html", "chambres-disponibles.html",
  "client-guides.html", "confidentialite.html", "contact.html", "credits-photos.html",
  "espace-pro.html", "evenements.html", "experiences.html", "favoris.html",
  "fidelite.html", "forgot.html", "guide-marais.html", "guide-montmartre.html",
  "guide-quais.html", "guide-saintgermain.html", "guides.html", "index.html",
  "informations.html", "login.html", "mentions-legales.html", "offres.html",
  "parametres.html", "preferences.html", "releve.html", "remarques.html",
  "reservations.html", "reset.html", "restaurant.html",
  "room.html", "rooms.html", "sejour.html", "services.html", "signup.html",
  "spa.html", "staff.html", "verify.html"
];

test("every existing page loads without JavaScript errors", async ({ page }) => {
  test.setTimeout(180_000);
  for (const path of pages) {
    const errors = [];
    page.on("pageerror", error => errors.push(error.message));
    const response = await page.goto("/" + path);
    expect(response?.ok(), path).toBeTruthy();
    await page.waitForLoadState("domcontentloaded");
    expect(errors, path).toEqual([]);
    page.removeAllListeners("pageerror");
  }
});

test("internal links point to existing pages", async ({ page }) => {
  test.setTimeout(120_000);
  for (const path of pages) {
    await page.goto("/" + path);
    const links = await page.locator("a[href]").evaluateAll(nodes =>
      nodes.map(node => node.getAttribute("href")).filter(Boolean));
    for (const href of links) {
      if (/^(mailto:|tel:|https?:)/i.test(href)) continue;
      const url = new URL(href, page.url());
      if (url.pathname.endsWith(".html")) {
        const target = url.pathname.split("/").pop();
        expect(pages.includes(target), `${path} -> ${href}`).toBeTruthy();
        if (url.hash) {
          const anchor = decodeURIComponent(url.hash.slice(1));
          if (url.pathname === new URL(page.url()).pathname) {
            expect(await page.locator("#" + anchor).count(), `${path} -> ${href}`).toBeGreaterThan(0);
          } else {
            const response = await page.request.get(url.pathname + url.search);
            expect(response.ok(), `${path} -> ${href}`).toBeTruthy();
            const html = await response.text();
            expect(html.includes('id="' + anchor + '"'), `${path} -> ${href}`).toBeTruthy();
          }
        }
      }
    }
  }
});

test("public pages remain usable at mobile width", async ({ page }) => {
  test.setTimeout(60_000);
  await page.setViewportSize({ width: 390, height: 844 });
  for (const path of [
    "index.html", "accueil-v2.html", "rooms.html", "booking.html", "restaurant.html",
    "spa.html", "blanchisserie-maison.html", "experiences.html", "evenements.html",
    "guides.html", "contact.html"
  ]) {
    await page.goto("/" + path);
    await page.waitForLoadState("domcontentloaded");
    const overflow = await page.evaluate(() =>
      document.documentElement.scrollWidth - window.innerWidth);
    expect(overflow, path).toBeLessThanOrEqual(1);
  }
});

test("every page has no broken images or empty interactive controls", async ({ page }) => {
  test.setTimeout(120_000);
  for (const path of pages) {
    await page.goto("/" + path);
    await page.waitForLoadState("domcontentloaded");
    await page.evaluate(async () => {
      for (let y = 0; y < document.body.scrollHeight; y += 600) {
        window.scrollTo(0, y);
        await new Promise(resolve => setTimeout(resolve, 25));
      }
    });
    await page.waitForTimeout(150);
    const broken = await page.locator("img").evaluateAll(images =>
      images.filter(image => image.complete && image.naturalWidth === 0)
        .map(image => image.getAttribute("src")));
    expect(broken, path).toEqual([]);
    expect(await page.locator('a[href="#"]').count(), path).toBe(0);
    const emptyButtons = await page.locator("button").evaluateAll(buttons =>
      buttons.filter(button => {
        const style = getComputedStyle(button);
        return style.display !== "none" && style.visibility !== "hidden"
          && !button.textContent.trim() && !button.getAttribute("aria-label");
      }).length);
    expect(emptyButtons, path).toBe(0);
  }
});
