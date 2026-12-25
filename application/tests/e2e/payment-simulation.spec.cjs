const { test, expect } = require("@playwright/test");
const path = require("node:path");

const clientEmail = process.env.E2E_PAYMENT_CLIENT_EMAIL;
const clientPassword = process.env.E2E_PAYMENT_CLIENT_PASSWORD;
const successReservation = process.env.E2E_PAYMENT_SUCCESS_RESERVATION;
const declinedReservation = process.env.E2E_PAYMENT_DECLINED_RESERVATION;
const screenshotDir = process.env.E2E_SCREENSHOT_DIR;

async function signIn(page) {
  await page.goto("/login.html");
  await page.locator('#lf [name="email"]').fill(clientEmail);
  await page.locator('#lf [name="password"]').fill(clientPassword);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(/account\.html$/);
}

async function openPaymentForm(page, reservationId) {
  await page.goto(`/reservations.html?created=${reservationId}`);
  await page.locator(`[data-open="${reservationId}"]`).click();
  await expect(page.locator("#dlg")).toBeVisible();
  await expect(page.locator("#simulated-payment")).toBeVisible();
  await expect(page.locator("#dlg-body")).toContainText("n'est pas un encaissement réel");
}

test("client simulates an accepted payment from the reservation dossier", async ({ page }) => {
  test.skip(!clientEmail || !clientPassword || !successReservation,
    "Requires an authenticated validation client and its pending reservation on port 8083.");

  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  await signIn(page);
  await openPaymentForm(page, successReservation);

  const form = page.locator("#simulated-payment");
  await form.locator('[name="numero_carte"]').fill("4242 4242 4242 4242");
  await form.locator('[name="expiration"]').fill("2099-12");
  await form.locator('[name="cvv"]').fill("123");
  await form.getByRole("button", { name: /Simuler le paiement/ }).click();

  await expect(page.locator("#dst")).toContainText("Aucun montant n'a été encaissé");
  await expect(page.locator("#dst")).toContainText("SIM-");
  await expect(page.locator("#dlg-body")).toContainText("Confirmée");
  await expect(page.locator("#dlg-body")).toContainText("carte_simulee");
  await expect(page.locator("#simulated-payment")).toHaveCount(0);
  if (screenshotDir) {
    await page.screenshot({
      path: path.join(screenshotDir, "client-payment-simulation-success.png"),
      fullPage: true
    });
  }
  expect(pageErrors).toEqual([]);
});

test("client sees a simulated decline without a payment record", async ({ page }) => {
  test.skip(!clientEmail || !clientPassword || !declinedReservation,
    "Requires an authenticated validation client and a second pending reservation on port 8083.");

  await signIn(page);
  await openPaymentForm(page, declinedReservation);

  const form = page.locator("#simulated-payment");
  await form.locator('[name="numero_carte"]').fill("4000 0000 0000 0002");
  await form.locator('[name="expiration"]').fill("2099-12");
  await form.locator('[name="cvv"]').fill("123");
  await form.getByRole("button", { name: /Simuler le paiement/ }).click();

  await expect(page.locator("#pay-simulation-status")).toContainText("Carte de test refusée");
  await expect(page.locator("#dlg-body")).toContainText("En attente");
  await expect(page.locator("#simulated-payment")).toBeVisible();
  if (screenshotDir) {
    await page.screenshot({
      path: path.join(screenshotDir, "client-payment-simulation-declined.png"),
      fullPage: true
    });
  }
});
