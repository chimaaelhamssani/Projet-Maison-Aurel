const { chromium } = require('playwright');
const BASE = 'http://127.0.0.1:8083';
(async () => {
  const browser = await chromium.launch({ executablePath: 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe', headless: true, args: ['--no-sandbox'] });
  const page = await browser.newPage();
  const setVal = (sel, v) => page.locator(sel).evaluate((el, val) => {
    if (el.tagName === 'SELECT') { el.value = val; el.dispatchEvent(new Event('change', { bubbles: true })); }
    else { el.value = val; el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true })); }
  }, v);
  await page.goto(`${BASE}/login.html`, { waitUntil: 'domcontentloaded' }); await page.waitForTimeout(1200);
  await page.locator('input[type=email], input[name=email]').first().fill('demo.client@maison-aurel.test');
  await page.locator('input[type=password], input[name=password]').first().fill('Test1234!');
  await page.locator('button[type=submit], button:has-text("Se connecter")').first().click();
  await page.waitForTimeout(3500);
  await page.goto(`${BASE}/blanchisserie-maison.html`, { waitUntil: 'domcontentloaded' }); await page.waitForTimeout(2000);
  await page.locator('[data-open-laundry]').first().click(); await page.waitForTimeout(600);
  const cases = [
    ['Chemise', 'Lavage', '5'],
    ['Chemise', 'Repassage', '7'],
    ['Chemise', 'Lavage et repassage', '12'],
    ['Chemise', 'Nettoyage à sec', '12']
  ];
  for (const [article, treatment, expected] of cases) {
    // reset to one row
    await page.locator('#laundry-article-rows fieldset').first().locator('select[name=article]').evaluate((el) => { el.value = 'Chemise'; el.dispatchEvent(new Event('change', { bubbles: true })); });
    await page.locator('#laundry-article-rows fieldset').first().locator('select[name=treatment]').evaluate((el) => { el.value = treatment; el.dispatchEvent(new Event('change', { bubbles: true })); });
    await page.waitForTimeout(250);
    const text = await page.locator('#laundry-summary').innerText();
    const ok = text.includes(expected + ' € / pièce');
    console.log(`${ok ? 'PASS' : 'FAIL'} :: ${article} / ${treatment} -> expected ${expected}€ | ${text.replace(/\n/g, ' ')}`);
  }
  await browser.close();
})().catch(e => { console.error('FATAL', e); process.exit(1); });
