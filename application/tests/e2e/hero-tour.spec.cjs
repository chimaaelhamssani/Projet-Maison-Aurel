const { test, expect } = require('@playwright/test');
const BASE = 'http://127.0.0.1:8083';

// L’image fournie par l’utilisateur est le hero; aucune vidéo de fond n’est lancée.
test('hero: image de Paris affichee sans video de fond, erreur console ou 404', async ({ page }) => {
  const consoleErrors = [];
  const failed = [];
  const notFound = [];
  page.on('console', m => { if (m.type() === 'error') consoleErrors.push(m.text()); });
  page.on('requestfailed', r => failed.push(r.url()));
  page.on('response', r => { if (r.status() === 404) notFound.push(r.url()); });

  await page.goto(BASE + '/index.html', { waitUntil: 'domcontentloaded', timeout: 30000 });
  await page.waitForTimeout(2500);

  const state = await page.evaluate(() => {
    const videos = [...document.querySelectorAll('video.hero-video')];
    const tourUi = document.querySelector('.hero-tour-ui');
    const image = document.querySelector('#hero-fallback');
    return {
      count: videos.length,
      shown: videos.filter(v => v.classList.contains('show')).length,
      sources: videos.map(v => v.getAttribute('src') || ''),
      imageLoaded: image.complete && image.naturalWidth > 0,
      imageSrc: new URL(image.src).pathname,
      tourUiHidden: tourUi ? tourUi.hidden : null,
      segs: document.querySelectorAll('.hero-seg').length,
    };
  });

  expect(consoleErrors).toEqual([]);
  expect(failed).toEqual([]);
  expect(notFound).toEqual([]);
  expect(state.count).toBe(2);
  expect(state.shown).toBe(0);
  expect(state.sources.every(source => source === '')).toBe(true);
  expect(state.imageLoaded).toBe(true);
  expect(state.imageSrc).toBe('/images/v4/hero-user-paris.png');
  expect(state.tourUiHidden).toBe(true);
  expect(state.segs).toBe(0);
  expect(await page.locator('body').getAttribute('class')).toContain('hero-poster-only');
});

test('hero: prefers-reduced-motion = poster seul (pas de lecture)', async ({ page, browser }) => {
  const context = await browser.newContext({ reducedMotion: 'reduce' });
  const p = await context.newPage();
  const consoleErrors = [];
  p.on('console', m => { if (m.type() === 'error') consoleErrors.push(m.text()); });
  await p.goto(BASE + '/index.html', { waitUntil: 'domcontentloaded', timeout: 30000 });
  await p.waitForTimeout(1500);
  const state = await p.evaluate(() => {
    const videos = [...document.querySelectorAll('video.hero-video')];
    return { sources: videos.map(v => v.getAttribute('src') || ''), paused: videos[0] ? videos[0].paused : null };
  });
  const heroErrors = consoleErrors.filter(e => !e.includes('net::ERR_CONNECTION_RESET') && !e.includes('Failed to load resource'));
  expect(heroErrors).toEqual([]);
  expect(state.paused).toBe(true);
  expect(state.sources.every(s => s === '')).toBe(true);
  await context.close();
});

test('hero: bouton son conservé, accessibilité sans erreur', async ({ page }) => {
  const consoleErrors = [];
  page.on('console', m => { if (m.type() === 'error') consoleErrors.push(m.text()); });
  await page.goto(BASE + '/index.html', { waitUntil: 'domcontentloaded', timeout: 30000 });
  await page.waitForTimeout(2500);
  const controls = await page.evaluate(() => ({
    sonToggle: !!document.querySelector('#hero-son-toggle'),
    audioPresent: !!document.querySelector('#hero-ambience'),
    videoCount: document.querySelectorAll('video.hero-video').length,
  }));
  const heroErrors = consoleErrors.filter(e => !e.includes('net::ERR_CONNECTION_RESET') && !e.includes('Failed to load resource'));
  expect(controls.sonToggle).toBe(true);
  expect(controls.audioPresent).toBe(true);
  expect(controls.videoCount).toBe(2);
  expect(heroErrors).toEqual([]);
});
