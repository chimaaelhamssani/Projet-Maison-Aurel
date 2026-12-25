const { test, expect } = require("@playwright/test");

const BASE = "http://127.0.0.1:8083";

test("accueil desktop: hero sans voile, recherche visible et footer clair", async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto(BASE + "/index.html", { waitUntil: "domcontentloaded", timeout: 30000 });
  await page.locator("footer.ft").waitFor();

  const state = await page.evaluate(() => {
    const hero = document.querySelector(".home-hero");
    const media = document.querySelector(".home-hero .hero-media");
    const overlay = document.querySelector(".home-hero .hero-overlay");
    const button = document.querySelector(".home-hero form.bookbar.pill .btn");
    const footer = document.querySelector("footer.ft");
    const rect = button.getBoundingClientRect();
    return {
      heroAfter: getComputedStyle(hero, "::after").content,
      mediaAfter: getComputedStyle(media, "::after").content,
      overlayDisplay: getComputedStyle(overlay).display,
      button: { width: rect.width, height: rect.height },
      footerBackground: getComputedStyle(footer).backgroundColor,
      footerColor: getComputedStyle(footer).color,
      panelHrefs: [...footer.querySelectorAll(".ft-tiles a")].map(link => link.getAttribute("href")),
    };
  });

  expect(state.heroAfter).toBe("none");
  expect(state.mediaAfter).toBe("none");
  expect(state.overlayDisplay).toBe("none");
  expect(state.button.width).toBeGreaterThan(0);
  expect(state.button.height).toBeGreaterThanOrEqual(46);
  expect(state.footerBackground).toBe("rgb(244, 241, 235)");
  expect(state.footerColor).toBe("rgb(23, 23, 23)");
  expect(state.panelHrefs).toEqual([
    "restaurant.html",
    "spa.html",
    "blanchisserie-maison.html",
  ]);
});

test("accueil mobile: recherche visible sans débordement horizontal", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto(BASE + "/index.html", { waitUntil: "domcontentloaded", timeout: 30000 });

  const state = await page.evaluate(() => {
    const button = document.querySelector(".home-hero form.bookbar.pill .btn");
    const rect = button.getBoundingClientRect();
    return {
      buttonVisible: getComputedStyle(button).display !== "none" && rect.width > 0 && rect.height > 0,
      buttonHeight: rect.height,
      overflow: document.documentElement.scrollWidth - window.innerWidth,
    };
  });

  expect(state.buttonVisible).toBe(true);
  expect(state.buttonHeight).toBeGreaterThanOrEqual(46);
  expect(state.overflow).toBeLessThanOrEqual(0);
});
