const { test, expect } = require("@playwright/test");

const BASE = "http://127.0.0.1:8083";

test("accueil éditorial: sections, images distinctes et galerie", async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto(BASE + "/index.html", { waitUntil: "domcontentloaded", timeout: 30000 });

  await expect(page.locator(".brach-intro")).toBeVisible();
  await expect(page.locator(".brach-design")).toBeVisible();
  await expect(page.locator(".brach-gallery")).toBeVisible();
  await expect(page.locator(".brach-table")).toBeVisible();
  await expect(page.locator(".brach-wellness")).toBeVisible();
  await expect(page.locator(".brach-experiences")).toBeVisible();

  const state = await page.evaluate(() => {
    const sources = [...document.querySelectorAll("main img")]
      .map(image => image.getAttribute("src"))
      .filter(Boolean);
    const gallery = document.querySelector("[data-brach-gallery]");
    return {
      uniqueImages: new Set(sources).size,
      imageCount: sources.length,
      gallerySrc: gallery.querySelector("figure img").getAttribute("src"),
      overflow: document.documentElement.scrollWidth - window.innerWidth,
    };
  });

  expect(state.imageCount).toBeGreaterThanOrEqual(12);
  expect(state.uniqueImages).toBeGreaterThanOrEqual(12);
  expect(state.overflow).toBeLessThanOrEqual(1);

  await page.locator("[data-brach-next]").click();
  await page.waitForTimeout(260);
  await expect(page.locator("[data-brach-gallery] figure img")).toHaveAttribute("src", "images/room2.jpg");
  await expect(page.locator("[data-brach-counter]")).toHaveText("02 / 05");
});

test("accueil mobile: menu, recherche et largeur", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto(BASE + "/index.html", { waitUntil: "domcontentloaded", timeout: 30000 });

  await expect(page.locator(".home-hero form#hb")).toBeVisible();
  await expect(page.locator(".home-hero form#hb button[type=submit]")).toBeVisible();

  await page.locator("header.top .burger").click();
  await expect(page.locator("#menu")).toHaveClass(/open/);
  await page.locator("#menu details summary").filter({ hasText: "Maison Aurel" }).click();
  await expect(page.locator("#menu a[href='rooms.html']")).toBeVisible();
  await page.locator("#menu .menu-close").click();
  await expect(page.locator("#menu")).not.toHaveClass(/open/);

  const overflow = await page.evaluate(() =>
    document.documentElement.scrollWidth - window.innerWidth);
  expect(overflow).toBeLessThanOrEqual(1);
});
