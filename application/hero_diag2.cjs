const { chromium } = require('playwright');
(async () => {
  const browser = await chromium.launch({ headless: true });
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
  const consoleErrors = [];
  const failed = [];
  page.on('console', m => { if (m.type() === 'error') consoleErrors.push(m.text()); });
  page.on('requestfailed', r => failed.push({ url: r.url(), err: r.failure()?.errorText }));
  page.on('response', r => { if (r.status() === 404) console.log('404:', r.url()); });
  await page.goto('http://127.0.0.1:8083/index.html', { waitUntil: 'networkidle', timeout: 30000 });
  await page.waitForTimeout(5000);
  console.log('CONSOLE_ERRORS=', JSON.stringify(consoleErrors));
  console.log('FAILED_REQUESTS=', JSON.stringify(failed));
  await browser.close();
})();
