const { chromium } = require("C:\\Users\\USER\\Downloads\\MAISON_AUREL\\application\\node_modules\\playwright");
const adminEmail = process.env.MAISON_AUREL_ADMIN_EMAIL;
const adminPassword = process.env.MAISON_AUREL_ADMIN_PASSWORD;

if (!adminEmail || !adminPassword) {
  throw new Error("Définir MAISON_AUREL_ADMIN_EMAIL et MAISON_AUREL_ADMIN_PASSWORD pour les captures admin.");
}

(async () => {
  const { mkdirSync } = require("fs");
  const out = "C:\\Users\\USER\\Downloads\\MAISON_AUREL\\docs\\audit\\screens";
  mkdirSync(out, { recursive: true });
  const browser = await chromium.launch({
    headless: true,
    executablePath: "C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe"
  });
  const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
  await page.goto("http://127.0.0.1:8083/login.html", { waitUntil: "networkidle" });
  await page.getByRole("textbox", { name: "E-mail", exact: true }).fill(adminEmail);
  await page.getByLabel("Mot de passe").fill(adminPassword);
  await Promise.all([
    page.waitForURL("**/staff.html"),
    page.getByRole("button", { name: "Se connecter" }).click(),
  ]);
  await page.getByRole("button", { name: "Administration" }).click();
  await page.locator("#employee-management tr[data-employee]").first().waitFor();
  await page.screenshot({ path: `${out}\\admin.png`, fullPage: true });
  await page.locator("#employee-management").screenshot({ path: `${out}\\admin-employees.png` });
  await page.locator("#hotel-settings").screenshot({ path: `${out}\\admin-settings.png` });
  await browser.close();
  console.log(`captures=3 dossier=${out}`);
})();
