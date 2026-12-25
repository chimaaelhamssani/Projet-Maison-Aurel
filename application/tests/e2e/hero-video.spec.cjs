const { test, expect } = require('@playwright/test');

const BASE = 'http://127.0.0.1:8083';

test('hero: affiche la photo locale fournie, sans video ni 404', async ({ page }) => {
  const consoleErrors = [];
  const failed = [];
  const notFound = [];
  page.on('console', m => { if (m.type() === 'error') consoleErrors.push(m.text()); });
  page.on('requestfailed', r => failed.push(r.url()));
  page.on('response', r => { if (r.status() === 404) notFound.push(r.url()); });

  await page.goto(BASE + '/index.html', { waitUntil: 'domcontentloaded', timeout: 30000 });
  await page.waitForTimeout(500);

  const state = await page.evaluate(() => {
    const image = document.querySelector('#hero-fallback');
    const videos = [...document.querySelectorAll('video.hero-video')];
    return {
      loaded: image.complete && image.naturalWidth > 0,
      src: new URL(image.src).pathname,
      sources: videos.map(video => video.getAttribute('src') || ''),
      hidden: document.body.classList.contains('hero-poster-only'),
    };
  });

  expect(state.loaded).toBe(true);
  expect(state.src).toBe('/images/v4/hero-user-paris.png');
  expect(state.sources.every(source => source === '')).toBe(true);
  expect(state.hidden).toBe(true);
  if (notFound.length) console.log('NOT_FOUND_URLS=', JSON.stringify(notFound));
  expect(consoleErrors).toEqual([]);
  expect(failed).toEqual([]);
});

test('hero: prefers-reduced-motion -> poster seul (pas de lecture video)', async ({ browser }) => {
  const context = await browser.newContext({ reducedMotion: 'reduce' });
  const page = await context.newPage();
  const consoleErrors = [];
  page.on('console', m => { if (m.type() === 'error') consoleErrors.push(m.text()); });
  await page.goto(BASE + '/index.html', { waitUntil: 'domcontentloaded', timeout: 30000 });
  await page.waitForTimeout(2500);
  const state = await page.evaluate(() => {
    const videos = [...document.querySelectorAll('video.hero-video')];
    return {
      sources: videos.map(v => v.getAttribute('src') || ''),
      paused: videos[0] ? videos[0].paused : null,
      poster: videos[0] ? videos[0].poster : null,
    };
  });
  const heroErrors = consoleErrors.filter(e => !e.includes('net::ERR_CONNECTION_RESET') && !e.includes('Failed to load resource'));
  expect(heroErrors).toEqual([]);
  expect(state.paused).toBe(true);
  expect(state.sources.every(s => s === '')).toBe(true);
  expect(state.poster).toContain('/images/v4/hero-user-paris.png');
  await context.close();
});
