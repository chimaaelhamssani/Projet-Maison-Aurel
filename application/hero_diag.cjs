const { chromium } = require('playwright');
(async () => {
  const browser = await chromium.launch({ headless: true });
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
  const consoleErrors = [];
  const failedRequests = [];
  page.on('console', m => { if (m.type() === 'error') consoleErrors.push(m.text()); });
  page.on('requestfailed', r => failedRequests.push({ url: r.url(), err: r.failure()?.errorText }));
  await page.goto('http://127.0.0.1:8083/index.html', { waitUntil: 'networkidle', timeout: 30000 });
  await page.waitForTimeout(4000);
  const video = await page.evaluate(() => {
    const v = document.querySelector('video.hero-video');
    if (!v) return { found: false };
    const r = v.getBoundingClientRect();
    return {
      found: true,
      hasSrc: !!v.src,
      src: v.src,
      poster: v.poster,
      readyState: v.readyState,
      networkState: v.networkState,
      error: v.error ? { code: v.error.code, message: v.error.message } : null,
      paused: v.paused,
      rect: { w: r.width, h: r.height },
      currentSrc: v.currentSrc,
    };
  });
  const posterLoaded = await page.evaluate(async () => {
    const i = new Image();
    i.src = '/media/hero-poster.jpg';
    return new Promise(res => { i.onload = () => res(true); i.onerror = () => res(false); setTimeout(() => res(false), 5000); });
  });
  console.log('VIDEO_STATE=' + JSON.stringify(video));
  console.log('POSTER_LOADED=' + posterLoaded);
  console.log('CONSOLE_ERRORS=' + JSON.stringify(consoleErrors));
  console.log('FAILED_REQUESTS=' + JSON.stringify(failedRequests));
  await page.screenshot({ path: 'C:\\Users\\USER\\Downloads\\MAISON_AUREL\\docs\\audit\\screens\\hero-desktop-fixed.png' });
  await browser.close();
})();
