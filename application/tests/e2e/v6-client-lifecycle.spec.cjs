const { test, expect } = require("@playwright/test");
const path = require("node:path");
const fs = require("node:fs");

const clientEmail = process.env.E2E_CLIENT_EMAIL;
const clientPassword = process.env.E2E_CLIENT_PASSWORD;
const adminEmail = process.env.E2E_ADMIN_EMAIL;
const adminPassword = process.env.E2E_ADMIN_PASSWORD;
const screenshotDir = process.env.E2E_SCREENSHOT_DIR;

function dateOffset(days) {
  const date = new Date();
  date.setUTCHours(12, 0, 0, 0);
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
}

async function findStay(page, fromOffset, throughOffset, usedCategories = new Set()) {
  for (let offset = fromOffset; offset <= throughOffset; offset += 2) {
    const arrivee = dateOffset(offset);
    const depart = dateOffset(offset + 2);
    const response = await page.request.get(
      `/api/disponibilites?arrivee=${arrivee}&depart=${depart}&personnes=1`
    );
    expect(response.status(), "availability endpoint").toBe(200);
    const rooms = await response.json();
    const room = rooms.find(item => !usedCategories.has(item.categorie));
    if (room) return { arrivee, depart, categorie: room.categorie, chambre: room.num_chambre };
  }
  throw new Error(`No available validation room between offsets ${fromOffset} and ${throughOffset}.`);
}

async function signIn(page, email, password, destination) {
  await page.goto("/login.html");
  await page.locator('#lf [name="email"]').fill(email);
  await page.locator('#lf [name="password"]').fill(password);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(destination);
}

async function createBooking(page, stay) {
  await page.goto("/booking.html");
  await page.locator('#booking-step-1 [name="room"]').selectOption({ label: stay.categorie });
  await page.locator('#booking-step-1 [name="arrival"]').fill(stay.arrivee);
  await page.locator('#booking-step-1 [name="departure"]').fill(stay.depart);
  await page.locator('#booking-step-1 [name="adults"]').fill("1");
  await page.locator('#booking-step-1 [name="children"]').fill("0");
  await page.locator('#booking-step-1 button[type="submit"]').click();
  await expect(page.locator('[data-step="2"]')).toBeVisible();
  await page.locator(".availability-card", { hasText: stay.categorie })
    .locator("[data-select-room]").click();
  await expect(page.locator('[data-step="3"]')).toBeVisible();
  await page.locator('#booking-step-3 [name="first"]').fill("Validation");
  await page.locator('#booking-step-3 [name="last"]').fill("Client");
  await page.locator('#booking-step-3 [name="email"]').fill(clientEmail);
  await page.locator('#booking-step-3 [name="phone"]').fill("+33 1 00 00 00 00");
  await page.locator('#booking-step-3 [name="card"]').fill("4242 4242 4242 4242");
  await page.locator('#booking-step-3 [name="expiry"]').fill("2099-12");
  await page.locator('#booking-step-3 [name="cvv"]').fill("123");
  await page.locator('#booking-step-3 button[type="submit"]').click();
  await expect(page.locator('[data-step="4"]')).toBeVisible();
  await expect(page.locator("#booking-confirm")).toBeVisible();
  const reservationResponsePromise = page.waitForResponse(response =>
    new URL(response.url()).pathname === "/api/reservations"
      && response.request().method() === "POST", { timeout: 30000 });
  const paymentResponsePromise = page.waitForResponse(response =>
    new URL(response.url()).pathname === "/api/client/paiements"
      && response.request().method() === "POST", { timeout: 30000 }).catch(() => null);
  await page.locator("#booking-confirm-button").click();
  const reservationResponse = await reservationResponsePromise;
  expect(reservationResponse.status(), await reservationResponse.text()).toBe(200);
  const paymentResponse = await paymentResponsePromise;
  expect(paymentResponse, "deposit payment request was not sent").toBeTruthy();
  expect(paymentResponse.status(), await paymentResponse.text()).toBe(200);
  await page.waitForURL(/reservations\.html\?created=\d+/, { timeout: 15000 });
  const id = Number(new URL(page.url()).searchParams.get("created"));
  await expect(page.locator("#main")).toContainText(`réservation n° ${id}`);
  return id;
}

async function payDeposit(page, reservationId) {
  await page.locator(`[data-open="${reservationId}"]`).click();
  const form = page.locator("#simulated-payment");
  await expect(form).toBeVisible();
  await form.locator('[name="numero_carte"]').fill("4242 4242 4242 4242");
  await form.locator('[name="expiration"]').fill("2099-12");
  await form.locator('[name="cvv"]').fill("123");
  await form.getByRole("button", { name: /Simuler le paiement/ }).click();
  await expect(page.locator("#dst")).toContainText("Aucun montant n'a été encaissé");
  await expect(page.locator("#dlg-body")).toContainText("Confirmée");
}

async function payBalance(page, reservationId) {
  await page.goto("/reservations.html");
  await page.locator(`[data-open="${reservationId}"]`).click();
  const form = page.locator("#simulated-payment");
  await expect(form).toHaveAttribute("data-type", "solde");
  await form.locator('[name="numero_carte"]').fill("4242 4242 4242 4242");
  await form.locator('[name="expiration"]').fill("2099-12");
  await form.locator('[name="cvv"]').fill("123");
  const responsePromise = page.waitForResponse(response =>
    new URL(response.url()).pathname === "/api/client/paiements"
      && response.request().method() === "POST");
  await form.getByRole("button", { name: /Simuler le paiement/ }).click();
  const response = await responsePromise;
  expect(response.status()).toBe(200);
  await expect(page.locator("#dst")).toContainText("Aucun montant n'a été encaissé");
}

async function cancelBooking(page, reservationId, expectedRefunds) {
  const responsePromise = page.waitForResponse(response =>
    new URL(response.url()).pathname === `/api/reservations/${reservationId}/annuler`
      && response.request().method() === "POST");
  if (!(await page.locator("#dlg").isVisible()))
    await page.locator(`[data-open="${reservationId}"]`).click();
  page.once("dialog", dialog => dialog.accept());
  await page.locator("#dlg-body [data-cancel]").click();
  const response = await responsePromise;
  expect(response.status()).toBe(200);
  expect((await response.json()).remboursements_crees).toBe(expectedRefunds);
  await expect(page.locator("#dlg-body")).toContainText("Annulée");
}

test("live client booking, payment, stay, laundry, invoice PDF and cancellation RG12", async ({ page, browser }) => {
  test.setTimeout(180000);
  if (!clientEmail || !clientPassword || !adminEmail || !adminPassword)
    throw new Error("Validation credentials are required; this live workflow must not be skipped.");
  if (screenshotDir) fs.mkdirSync(screenshotDir, { recursive: true });

  await signIn(page, clientEmail, clientPassword, /account\.html$/);
  const occupiedStay = await findStay(page, 15, 180);
  const bookingId = await createBooking(page, occupiedStay);
  if (screenshotDir) await page.screenshot({ path: path.join(screenshotDir, "v6-client-booking-created.png"), fullPage: true });
  await page.locator(`[data-open="${bookingId}"]`).click();
  const confirmationPopup = page.waitForEvent("popup");
  await page.locator("#prn").click();
  const confirmationPage = await confirmationPopup;
  await expect(confirmationPage.locator("body")).toContainText(`Confirmation de réservation`);
  await expect(confirmationPage.locator("body")).toContainText(`n° ${bookingId}`);
  const confirmationPdf = await confirmationPage.pdf({ format: "A4", printBackground: true });
  expect(confirmationPdf.subarray(0, 5).toString("ascii")).toBe("%PDF-");
  await confirmationPage.close();
  const calendarDownload = page.waitForEvent("download");
  await page.locator("#calendar-download").click();
  const calendarFile = await calendarDownload;
  expect(calendarFile.suggestedFilename()).toBe(`maison-aurel-reservation-${bookingId}.ics`);
  const calendarContents = fs.readFileSync(await calendarFile.path(), "utf8");
  expect(calendarContents).toContain(`DTSTART;VALUE=DATE:${occupiedStay.arrivee.replace(/-/g, "")}`);
  expect(calendarContents).toContain(`DTEND;VALUE=DATE:${occupiedStay.depart.replace(/-/g, "")}`);

  const staffContext = await browser.newContext();
  const staffPage = await staffContext.newPage();
  try {
    await signIn(staffPage, adminEmail, adminPassword, /staff\.html$/);
    await staffPage.locator('#tabs button[data-id="res"]').click();
    await staffPage.locator(`[data-checkin="${bookingId}"]`).click();
    await expect(staffPage.locator("#cfm")).toBeVisible();
    await staffPage.locator('#cfm [name="c"]').selectOption(String(occupiedStay.chambre));
    await staffPage.locator('#cfm button[type="submit"]').click();
    await expect(staffPage.locator("#view")).toContainText("en_cours");
    if (screenshotDir) await staffPage.screenshot({ path: path.join(screenshotDir, "v6-staff-checkin.png"), fullPage: true });

    await page.goto("/blanchisserie.html");
    await expect(page.locator("#laundry-form")).toBeVisible();
    await page.locator('#laundry-form [name="article"]').fill("Chemise de validation");
    await page.locator('#laundry-form [name="quantity"]').fill("2");
    const orderResponse = page.waitForResponse(response =>
      new URL(response.url()).pathname === "/api/laundry/orders"
      && response.request().method() === "POST");
    await page.locator('#laundry-form button[type="submit"]').click();
    const createdOrder = await orderResponse;
    expect(createdOrder.status()).toBe(200);
    const order = await createdOrder.json();
    await expect(page.locator("#laundry-status")).toContainText("Commande enregistrée");
    if (screenshotDir) await page.screenshot({ path: path.join(screenshotDir, "v6-client-laundry-submitted.png"), fullPage: true });

    await staffPage.locator('#tabs button[data-id="laundry"]').click();
    await expect(staffPage.locator(`[data-laundry-status="${order.id_commande}"]`)).toHaveValue("recue");
    for (const status of ["lavage", "sechage", "repassage", "prete", "livree"]) {
      const control = staffPage.locator(`[data-laundry-status="${order.id_commande}"]`);
      await control.selectOption(status);
      await expect(staffPage.locator(`[data-laundry-status="${order.id_commande}"]`)).toHaveValue(status);
    }
    if (screenshotDir) await staffPage.screenshot({ path: path.join(screenshotDir, "v6-staff-laundry-delivered.png"), fullPage: true });

    await payBalance(page, bookingId);
    if (screenshotDir) await page.screenshot({ path: path.join(screenshotDir, "v6-client-balance-paid.png"), fullPage: true });

    await staffPage.locator('#tabs button[data-id="res"]').click();
    const stayResponse = await staffPage.request.get("/api/sejours", {
      headers: { Authorization: `Bearer ${await staffPage.evaluate(() => JSON.parse(localStorage.getItem("aurel_session")).token)}` }
    });
    expect(stayResponse.status()).toBe(200);
    const stays = await stayResponse.json();
    const activeStay = stays.find(item => Number(item.num_reservation) === bookingId);
    expect(activeStay, "check-in created a stay").toBeTruthy();
    const checkoutResponse = staffPage.waitForResponse(response =>
      new URL(response.url()).pathname === `/api/checkout/${activeStay.num_sejour}`
        && response.request().method() === "POST");
    let checkoutMessage;
    staffPage.once("dialog", async dialog => {
      checkoutMessage = dialog.message();
      await dialog.accept();
    });
    await staffPage.locator(`[data-out="${activeStay.num_sejour}"]`).click();
    const checkout = await checkoutResponse;
    expect(checkout.status(), await checkout.text()).toBe(200);
    expect(checkoutMessage).toContain("Check-out effectué");
    await expect(staffPage.locator("#view")).toContainText("Réservations");
    if (screenshotDir) await staffPage.screenshot({ path: path.join(screenshotDir, "v6-staff-checkout.png"), fullPage: true });

    await page.goto("/releve.html");
    await expect(page.locator("#main h1")).toHaveText("Factures et paiements");
    const printButton = page.locator("[data-print-invoice]").first();
    await expect(printButton).toBeVisible();
    const popupPromise = page.waitForEvent("popup");
    await printButton.click();
    const invoicePage = await popupPromise;
    await expect(invoicePage.locator("body")).toContainText("Total TTC");
    if (screenshotDir) {
      await invoicePage.screenshot({ path: path.join(screenshotDir, "v6-client-invoice-print-view.png"), fullPage: true });
      await invoicePage.pdf({ path: path.join(screenshotDir, "v6-facture-client.pdf"), format: "A4", printBackground: true });
    }
    await invoicePage.close();
    if (screenshotDir) await page.screenshot({ path: path.join(screenshotDir, "v6-client-invoices.png"), fullPage: true });

    await page.goto("/reservations.html");
    const review = page.locator("form[data-review]").first();
    if (await review.count()) {
      await review.locator('[name="commentaire"]').fill("Parcours de validation client");
      await review.getByRole("button", { name: "Publier mon avis" }).click();
      await expect(page.locator("#main")).toContainText("Parcours de validation client");
    }
    await page.goto("/remarques.html");
    await page.locator('#rf [name="svc"]').selectOption("blanchisserie");
    await page.locator('#rf [name="msg"]').fill("Réclamation de validation du parcours client.");
    await page.locator('#rf button[type="submit"]').click();
    await expect(page.locator("#main")).toContainText("Réclamation de validation du parcours client.");
    if (screenshotDir) await page.screenshot({ path: path.join(screenshotDir, "v6-client-complaint.png"), fullPage: true });

    const farStay = await findStay(page, 220, 360);
    const farId = await createBooking(page, farStay);
    await cancelBooking(page, farId, 1);
    const token = await page.evaluate(() => JSON.parse(localStorage.getItem("aurel_session")).token);
    const paymentsResponse = await page.request.get("/api/paiements", { headers: { Authorization: `Bearer ${token}` } });
    expect(paymentsResponse.status()).toBe(200);
    expect((await paymentsResponse.json()).some(item =>
      Number(item.num_reservation) === farId && item.type_paiement === "remboursement"
        && item.statut_remboursement === "a_traiter")).toBeTruthy();
    if (screenshotDir) await page.screenshot({ path: path.join(screenshotDir, "v6-client-cancellation-refund-48h.png"), fullPage: true });

    const nearStay = await findStay(page, 1, 13);
    const nearId = await createBooking(page, nearStay);
    await cancelBooking(page, nearId, 0);
    if (screenshotDir) await page.screenshot({ path: path.join(screenshotDir, "v6-client-cancellation-no-refund-under-48h.png"), fullPage: true });
  } finally {
    await staffContext.close();
  }
});
