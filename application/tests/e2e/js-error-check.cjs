const { chromium } = require('playwright');
const BASE = 'http://127.0.0.1:8083';
(async () => {
  const browser = await chromium.launch({ executablePath: 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe', headless: true, args: ['--no-sandbox'] });
  const ctx = await browser.newContext();
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', e => errors.push('[pageerror] ' + e.message));
  page.on('console', m => { if (m.type() === 'error') errors.push('[console.error] ' + m.text()); });
  await page.goto(`${BASE}/login.html`, { waitUntil: 'domcontentloaded' }); await page.waitForTimeout(1200);
  await page.locator('input[type=email], input[name=email]').first().fill('demo.client@maison-aurel.test');
  await page.locator('input[type=password], input[name=password]').first().fill('Test1234!');
  await page.locator('button[type=submit], button:has-text("Se connecter")').first().click();
  await page.waitForTimeout(3500);
  await page.goto(`${BASE}/blanchisserie-maison.html`, { waitUntil: 'domcontentloaded' }); await page.waitForTimeout(2500);
  console.log('JS errors on laundry page:', errors.length ? errors : 'none');
  // open espace client reservations page and check it loads without error
  await page.goto(`${BASE}/account.html`, { waitUntil: 'domcontentloaded' }); await page.waitForTimeout(2500);
  console.log('account url:', page.url());
  await browser.close();
})().catch(e => { console.error('FATAL', e); process.exit(1); });
