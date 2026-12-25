const { chromium } = require('C:/Users/USER/Downloads/MAISON_AUREL/application/node_modules/playwright-core');
const BASE = 'http://127.0.0.1:8083';
const results = [];
const log = (name, ok, extra = '') => { results.push({ name, ok }); console.log(`${ok ? 'PASS' : 'FAIL'} :: ${name} ${extra}`); };

(async () => {
  const browser = await chromium.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true, args: ['--no-sandbox'] });
  const page = await browser.newPage();
  const errors = [];
  page.on('pageerror', e => errors.push(`pageerror ${e.message}`));
  page.on('console', m => { if (m.type() === 'error') errors.push(`console ${m.text()}`); });
  const posts = [];
  page.on('response', async r => {
    if (r.request().method() === 'POST' && /\/api\/(spa|laundry)\/reservations|\/api\/laundry\/orders/.test(r.url())) {
      posts.push({ url: r.url(), status: r.status(), body: await r.text().catch(() => '') });
    }
  });

  await page.goto(`${BASE}/login.html`, { waitUntil: 'networkidle' });
  await page.locator('input[type=email], input[name=email]').first().fill('demo.client@maison-aurel.test');
  await page.locator('input[type=password], input[name=password]').first().fill('Test1234!');
  await page.locator('button[type=submit], button:has-text("Se connecter")').first().click();
  await page.waitForTimeout(3500);
  log('client login', !!(await page.evaluate(() => JSON.parse(localStorage.getItem('maison-aurel-session') || sessionStorage.getItem('maison-aurel-session') || '{}')?.token)), page.url());

  const tomorrow = await page.evaluate(() => { const d = new Date(); d.setDate(d.getDate() + 1); return d.toISOString().slice(0, 10); });

  await page.goto(`${BASE}/spa.html`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(1200);
  const card = page.locator('[data-service]').first();
  await card.click();
  await page.waitForTimeout(300);
  await page.locator('#spa-modal-date').fill(tomorrow);
  await page.locator('#spa-modal-date').dispatchEvent('change');
  await page.waitForTimeout(1800);
  const times = await page.locator('#spa-modal-time option').allTextContents();
  log('spa availability loaded', times.some(t => /^\d\d:\d\d$/.test(t.trim())), times.slice(0, 6).join(','));
  await page.locator('#spa-modal-time').selectOption({ index: 1 });
  await page.locator('#spa-modal-persons').fill('2');
  await page.locator('#spa-modal-persons').dispatchEvent('change');
  await page.waitForTimeout(1000);
  await page.locator('#spa-modal-time').selectOption({ index: 1 });
  const spaSummary = await page.locator('#spa-modal-summary').innerText();
  log('spa recap shows date, time and total', /Récapitulatif/.test(spaSummary) && /Total\s*:\s*\d+,\d{2}\s*€/.test(spaSummary), spaSummary.replace(/\n/g, ' | '));
  await page.locator('#spa-modal-reserve').click();
  await page.waitForTimeout(2500);
  const spaStatus = await page.locator('#spa-modal-status').innerText();
  log('spa confirmation same page', spaStatus.includes('Demande confirmée'), spaStatus);
  log('spa POST 200', posts.some(p => p.url.includes('/spa/reservations') && p.status === 200), JSON.stringify(posts.find(p => p.url.includes('/spa/reservations'))?.status));
  const listNow = await page.locator('#spa-my-reservations').innerText();
  log('spa appears in Mes réservations spa', /Confirmée/.test(listNow) && /Soin|Accès|Rituels|Séance/.test(listNow), listNow.replace(/\n/g, ' | ').slice(0, 240));
  await page.locator('#spa-modal-close').click();
  await page.reload({ waitUntil: 'networkidle' });
  await page.waitForTimeout(1200);
  const listReload = await page.locator('#spa-my-reservations').innerText();
  log('spa reservation persists after refresh', /Confirmée/.test(listReload), listReload.replace(/\n/g, ' | ').slice(0, 180));

  await page.goto(`${BASE}/blanchisserie-maison.html`, { waitUntil: 'networkidle' });
  await page.waitForTimeout(1800);
  await page.locator('[data-open-laundry]').first().click();
  await page.waitForTimeout(400);
  let row = page.locator('#laundry-article-rows fieldset').first();
  await row.locator('select[name=article]').selectOption({ label: 'Blazer' });
  await row.locator('select[name=treatment]').selectOption({ label: 'Lavage' });
  await page.waitForTimeout(300);
  const laundrySummary = await page.locator('#laundry-summary').innerText();
  log('Blazer Lavage shows a price', /Blazer/.test(laundrySummary) && /Lavage/.test(laundrySummary) && /9,00\s*€/.test(laundrySummary) && !/indisponible|confirmer/i.test(laundrySummary), laundrySummary.replace(/\n/g, ' | '));
  await page.locator('#laundry-order-form button[type=submit]').click();
  await page.waitForTimeout(3500);
  const laundryStatus = await page.locator('#laundry-order-status').innerText();
  log('laundry confirmation same page', /Votre demande a bien été envoyée/.test(laundryStatus), laundryStatus);
  log('laundry POST 200', posts.some(p => p.url.includes('/laundry/orders') && p.status === 200), JSON.stringify(posts.filter(p => p.url.includes('/laundry/orders')).map(p => p.status)));
  const laundryList = await page.locator('#laundry-my-requests').innerText();
  log('laundry appears in Mes demandes de blanchisserie', /Blazer/.test(laundryList) && /Confirm/.test(laundryList), laundryList.replace(/\n/g, ' | ').slice(0, 260));
  await page.locator('.laundry-dialog-close').first().click();
  await page.reload({ waitUntil: 'networkidle' });
  await page.waitForTimeout(1800);
  const laundryReload = await page.locator('#laundry-my-requests').innerText();
  log('laundry order persists after refresh', /Blazer/.test(laundryReload), laundryReload.replace(/\n/g, ' | ').slice(0, 220));

  log('no browser JS errors', errors.length === 0, errors.join(' | ').slice(0, 400));
  console.log('POSTS', JSON.stringify(posts.map(p => ({ url: p.url, status: p.status }))));
  const failed = results.filter(r => !r.ok);
  console.log(`TOTAL ${results.length - failed.length}/${results.length}`);
  await browser.close();
  process.exit(failed.length ? 1 : 0);
})().catch(e => { console.error('FATAL', e); process.exit(2); });
