const { test, expect } = require("@playwright/test");
const path = require("node:path");

test("contact page displays the configured demonstration hotel details", async ({ page }) => {
  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));

  const response = await page.request.get("/api/configuration");
  expect(response.ok()).toBeTruthy();
  const hotel = await response.json();
  expect(hotel.adresse).toBe("12 rue des Lumières");
  expect(hotel.ville).toBe("75004 Paris");
  expect(hotel.telephone).toBe("+33 1 99 00 00 00");
  expect(hotel.email).toBeTruthy();

  await page.goto("/contact.html");
  await expect(page.locator("[data-hotel-address]").first()).toContainText("12 rue des Lumières");
  await expect(page.locator("[data-hotel-phone]").first()).toContainText("+33 1 99 00 00 00");
  await expect(page.locator("[data-hotel-email]").first()).toContainText(hotel.email);
  await expect(page.locator("body")).not.toContainText("Coordonnées officielles non confirmées.");
  expect(pageErrors).toEqual([]);
});

test("contact form sends the expected request payload to the API", async ({ page }) => {
  let payload = null;
  await page.route("**/api/contact", async route => {
    payload = route.request().postDataJSON();
    await route.fulfill({ status: 200, contentType: "application/json", body: "{}" });
  });

  await page.goto("/contact.html");
  await page.locator('#cf [name="fullname"]').fill("Test validation");
  await page.locator('#cf [name="email"]').fill("test-validation@example.invalid");
  await page.locator('#cf [name="message"]').fill("Message de validation frontend");
  await page.getByRole("button", { name: "Envoyer le message" }).click();

  await expect(page.locator("#status")).toContainText("Message envoyé");
  expect(payload).toEqual({
    nom: "Test validation",
    email: "test-validation@example.invalid",
    message: "Message de validation frontend",
    type: "contact"
  });
});

test("newsletter sends explicit consent and records the API response", async ({ page }) => {
  let payload = null;
  await page.route("**/api/contact", async route => {
    payload = route.request().postDataJSON();
    await route.fulfill({ status: 200, contentType: "application/json", body: "{}" });
  });

  await page.goto("/");
  await page.locator('#news [name="email"]').fill("newsletter@example.invalid");
  await page.locator('#news [name="ok"]').check();
  await page.locator('#news button[type="submit"]').click();

  await expect(page.locator("#news-status")).toContainText("Votre consentement est enregistré");
  expect(payload).toEqual({
    nom: "",
    email: "newsletter@example.invalid",
    message: "Consentement à la newsletter",
    type: "newsletter",
    consentement: true
  });
});

test("guest offers page displays the published offers", async ({ page }) => {
  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));

  const response = await page.request.get("/api/offres");
  expect(response.ok()).toBeTruthy();
  const offers = await response.json();

  await page.goto("/offres.html");
  if (offers.length)
    await expect(page.locator("#offers-list")).toContainText(offers[0].titre);
  else
    await expect(page.locator("#offers-list")).toContainText("Aucune offre active pour le moment.");
  expect(pageErrors).toEqual([]);
});

test("offer reservation links preserve selected dates and travelers", async ({ page }) => {
  const query = new URLSearchParams({
    arrival: "2027-10-13",
    departure: "2027-10-18",
    adults: "2",
    children: "1"
  });
  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));

  for (const code of ["LINGE5", "WEEKEND27"]) {
    await page.goto(`/offres.html?${query}`);
    const link = page.locator(`#offers-list a[href*="promo=${code}"]`);
    await expect(link).toBeVisible();
    await link.click();
    await expect(page).toHaveURL(/booking\.html/);
    const destination = new URL(page.url());
    expect(destination.searchParams.get("promo")).toBe(code);
    expect(destination.searchParams.get("arrival")).toBe("2027-10-13");
    expect(destination.searchParams.get("departure")).toBe("2027-10-18");
    expect(destination.searchParams.get("adults")).toBe("2");
    expect(destination.searchParams.get("children")).toBe("1");
    await expect(page.locator('[name="promo"]')).toHaveValue(code);
    await expect(page.locator('[name="arrival"]')).toHaveValue("2027-10-13");
    await expect(page.locator('[name="departure"]')).toHaveValue("2027-10-18");
    await expect(page.locator('[name="adults"]')).toHaveValue("2");
    await expect(page.locator('[name="children"]')).toHaveValue("1");
  }
  expect(pageErrors).toEqual([]);
});

test("homepage map and Google Maps link target the configured postal area", async ({ page }) => {
  const response = await page.request.get("/api/configuration");
  expect(response.ok()).toBeTruthy();
  const hotel = await response.json();
  const place = [hotel.ville || hotel.adresse, "France"].filter(Boolean).join(", ");

  await page.goto("/");
  await expect(page.locator("#home-map-link")).toBeVisible();
  const mapSource = await page.locator("#home-map").getAttribute("src");
  const mapLink = await page.locator("#home-map-link").getAttribute("href");
  expect(new URL(mapSource).searchParams.get("q")).toBe(place);
  expect(new URL(mapLink).searchParams.get("query")).toBe(place);
  expect(place).not.toContain("93100 Montreuil");
});

test("home page renders hotel, events and FAQ content from the live API", async ({ page }) => {
  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  const paths = ["/api/configuration", "/api/categories", "/api/evenements", "/api/faq"];
  const responses = await Promise.all(paths.map(path => page.request.get(path)));
  for (const response of responses) expect(response.ok()).toBeTruthy();
  const [hotel, rooms, events, faq] =
    await Promise.all(responses.map(response => response.json()));

  await page.goto("/");
  await expect(page.locator("h1")).toHaveText(hotel.nom);
  await expect(page.locator("#hero-fallback")).toHaveAttribute("src", "/images/v4/hero-user-paris.png");
  await expect(page.locator("#home-hotel-name")).toHaveText(hotel.nom || /Exemple à remplacer/);
  const place = [hotel.adresse, hotel.ville].filter(Boolean).join(", ");
  if (hotel.adresse) await expect(page.locator("#home-hotel-address")).toHaveText(place);
  if (hotel.telephone) await expect(page.locator("#home-hotel-phone a")).toHaveAttribute("href", `tel:${encodeURIComponent(hotel.telephone)}`);
  if (hotel.email) await expect(page.locator("#home-hotel-email a")).toHaveAttribute("href", `mailto:${encodeURIComponent(hotel.email)}`);
  if (place) {
    const mapPlace = [hotel.ville || place, "France"].filter(Boolean).join(", ");
    const mapSource = await page.locator("#home-map").getAttribute("src");
    const mapLink = page.locator("#home-map-link");
    expect(new URL(mapSource).searchParams.get("q")).toBe(mapPlace);
    await expect(mapLink).toBeVisible();
    expect(new URL(await mapLink.getAttribute("href")).searchParams.get("query")).toBe(mapPlace);
    expect(mapPlace).not.toContain("93100 Montreuil");
  } else {
    await expect(page.locator(".home-location-map")).toBeHidden();
  }
  if (!hotel.nom || !hotel.adresse || !hotel.telephone || !hotel.email)
    await expect(page.locator("#home-location-note")).toContainText("Exemple à remplacer");
  else
    await expect(page.locator("#home-location-note")).toBeHidden();
  await expect(page.locator("#hb-room option")).toHaveCount(rooms.length + 1);
  if (events.length) await expect(page.locator("#home-events")).toContainText(events[0].titre);
  if (faq.length) await expect(page.locator("#home-faq")).toContainText(faq[0].question);
  await expect(page.locator("body")).not.toContainText(/rooftop/i);
  expect(pageErrors).toEqual([]);
});

test("room catalog and published room services use the live database data", async ({ page }) => {
  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  const [categoriesResponse, packagesResponse, servicesResponse] = await Promise.all([
    page.request.get("/api/categories"),
    page.request.get("/api/forfaits"),
    page.request.get("/api/services")
  ]);
  for (const response of [categoriesResponse, packagesResponse, servicesResponse])
    expect(response.ok()).toBeTruthy();
  const [categories, packages, services] = await Promise.all([
    categoriesResponse.json(), packagesResponse.json(), servicesResponse.json()
  ]);

  await page.goto("/rooms.html");
  await expect(page.locator("#rooms-intro-summary")).toContainText(`${categories.length} chambres et suites`);
  await expect(page.locator("#rooms-grid article, #suites-grid article")).toHaveCount(categories.length);
  await expect(page.locator("#rooms-grid img, #suites-grid img").first()).toHaveAttribute("alt", categories[0].libelle);
  if (packages.length)
    await expect(page.locator("#rooms-packages")).toContainText(packages[0].libelle);
  if (services.length)
    await expect(page.locator("#rooms-services")).toContainText(services[0].libelle);
  await expect(page.locator("body")).not.toContainText(/rooftop/i);

  expect(pageErrors).toEqual([]);
});

test("booking form calculates availability through the real frontend", async ({ page }) => {
  let stay = null;
  for (let offset = 14; offset <= 365 && !stay; offset += 14) {
    const arrival = new Date();
    arrival.setUTCHours(12, 0, 0, 0);
    arrival.setUTCDate(arrival.getUTCDate() + offset);
    const departure = new Date(arrival);
    departure.setUTCDate(departure.getUTCDate() + 2);
    const arrivee = arrival.toISOString().slice(0, 10);
    const depart = departure.toISOString().slice(0, 10);
    const response = await page.request.get(
      `/api/disponibilites?arrivee=${arrivee}&depart=${depart}&personnes=2`
    );
    expect(response.ok()).toBeTruthy();
    const available = await response.json();
    if (available.length) stay = {
      arrivee, depart, categorie: available[0].categorie,
      capacite: Number(available[0].capacite), prix: Number(available[0].prix_total)
    };
  }
  expect(stay, "validation database should have an available future room").not.toBeNull();

  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  await page.goto("/booking.html");
  const roomSelect = page.locator("#booking-room");
  const visibleRoomLabels = await roomSelect.locator("option").allTextContents();
  expect(visibleRoomLabels.filter(label => label === stay.categorie)).toHaveLength(1);
  await roomSelect.selectOption({ label: stay.categorie });
  const roomLabels = (await roomSelect.locator("option").allTextContents()).slice(1);
  expect(roomLabels).toEqual([...roomLabels].sort((a, b) => a.localeCompare(b, "fr", { sensitivity: "base" })));
  await page.locator('[name="arrival"]').fill(stay.arrivee);
  await page.locator('[name="departure"]').fill(stay.depart);
  await page.locator('[name="adults"]').fill("1");
  await page.locator('[name="children"]').fill("1");
  await page.locator('#booking-step-1 button[type="submit"]').click();
  await expect(page.locator('[data-step="2"]')).toBeVisible();
  await expect(page.locator("#booking-availability")).toContainText(stay.categorie);
  const expectedPrice = await page.evaluate(value =>
    new Intl.NumberFormat("fr-FR", { style: "currency", currency: "EUR" }).format(value),
  stay.prix);
  await expect(page.locator("#booking-availability")).toContainText(expectedPrice);
  expect(pageErrors).toEqual([]);
});

test("invalid login is reported by the frontend form without an API write", async ({ page }) => {
  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));

  await page.goto("/login.html");
  await page.locator('#lf [name="email"]').fill("adresse-invalide");
  await page.locator('[name="password"]').fill("non-utilise");
  await page.getByRole("button", { name: "Se connecter" }).click();
  await expect(page.locator("#status")).toContainText("Indiquez votre e-mail et votre mot de passe.");
  expect(pageErrors).toEqual([]);
});

test("OTP verification page identifies log mode without claiming email delivery", async ({ page }) => {
  await page.goto("/verify.html?email=client%40validation.invalid&mode_otp=log");
  await expect(page.locator("#delivery-note")).toContainText("aucun e-mail n'a été envoyé");
  await expect(page.locator("#delivery-note")).toContainText("journaux du backend de validation");
});

test("client registration opens verification with the configured log mode", async ({ page }) => {
  const email = process.env.E2E_NEW_CLIENT_EMAIL;
  const password = process.env.E2E_NEW_CLIENT_PASSWORD;
  test.skip(!email || !password, "Set E2E_NEW_CLIENT_EMAIL and E2E_NEW_CLIENT_PASSWORD for the validation copy.");

  await page.goto("/signup.html");
  await page.locator('#sf [name="email"]').fill(email);
  await page.locator('#sf [name="password"]').fill(password);
  await page.locator('#sf [name="password2"]').fill(password);
  await page.locator("#next").click();
  await page.locator('#sf [name="first"]').fill("Client");
  await page.locator('#sf [name="last"]').fill("Validation");
  await page.locator('#sf [name="country"]').selectOption("France");
  await page.locator('#sf [name="phone"]').fill("+33000000091");
  await page.locator('#sf [name="cgu"]').check();
  await page.locator("#go").click();

  await page.waitForURL(/verify\.html\?.*mode_otp=log/);
  await expect(page.locator("#delivery-note")).toContainText("aucun e-mail n'a été envoyé");
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({ path: path.join(process.env.E2E_SCREENSHOT_DIR, "client-otp-log-pending.png"), fullPage: true });
  }
});

test("client verifies a log-mode OTP and can sign in", async ({ page }) => {
  const email = process.env.E2E_NEW_CLIENT_EMAIL;
  const password = process.env.E2E_NEW_CLIENT_PASSWORD;
  const code = process.env.E2E_OTP_CODE;
  test.skip(!email || !password || !code, "Set E2E_NEW_CLIENT_EMAIL, E2E_NEW_CLIENT_PASSWORD and E2E_OTP_CODE for the validation copy.");

  await page.goto(`/verify.html?email=${encodeURIComponent(email)}&mode_otp=log`);
  await page.locator('#vf [name="code"]').fill(code);
  await page.getByRole("button", { name: "Vérifier" }).click();
  await page.waitForURL(/login\.html\?email=/);
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({ path: path.join(process.env.E2E_SCREENSHOT_DIR, "client-otp-verified.png"), fullPage: true });
  }
  await page.locator('#lf [name="email"]').fill(email);
  await page.locator('#lf [name="password"]').fill(password);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(/account\.html$/);
  await expect(page.locator("#main")).toContainText("Bonjour Client");
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({ path: path.join(process.env.E2E_SCREENSHOT_DIR, "client-account-authenticated.png"), fullPage: true });
  }
});

test("staff page surfaces an API failure instead of silently showing login", async ({ page }) => {
  await page.addInitScript(() => {
    localStorage.setItem("aurel_session", JSON.stringify({ token: "validation-invalid-token", role: "admin" }));
  });
  await page.route("**/api/moi", route => route.fulfill({
    status: 503,
    contentType: "application/json",
    body: JSON.stringify({ message: "Backend de validation indisponible." })
  }));

  await page.goto("/staff.html");
  await expect(page.locator("#view")).toContainText("Backend de validation indisponible.");
  await expect(page).toHaveURL(/staff\.html/);
});

test("event pages and the homepage display database events and FAQ answers", async ({ page }) => {
  test.setTimeout(60000);
  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));

  const [eventResponse, faqResponse] = await Promise.all([
    page.request.get("/api/evenements"),
    page.request.get("/api/faq")
  ]);
  expect(eventResponse.ok()).toBeTruthy();
  expect(faqResponse.ok()).toBeTruthy();
  const events = await eventResponse.json();
  const faq = await faqResponse.json();

  await page.goto("/evenements.html");
  await expect(page.getByRole("heading", { name: "Des instants à partager" })).toBeVisible();
  if (events.length) {
    await expect(page.locator("#event-list")).toContainText(events[0].titre);
    await expect(page.locator("#event-list img").first()).toHaveAttribute("alt", events[0].image_alt);
  } else {
    await expect(page.locator("#event-list")).toContainText("Aucun événement publié pour le moment.");
  }

  await page.goto("/");
  if (events.length)
    await expect(page.locator("#home-events")).toContainText(events[0].titre);
  else
    await expect(page.locator("#home-events")).not.toContainText("Impossible de charger");
  if (faq.length) {
    await expect(page.locator("#home-faq")).toContainText(faq[0].question);
    await expect(page.locator("#home-faq")).toContainText(faq[0].reponse);
  } else {
    await expect(page.locator("#home-faq")).not.toContainText("Impossible de charger");
  }
  expect(pageErrors).toEqual([]);
});

test("legal pages do not publish fictional identity or terms", async ({ page }) => {
  for (const [path, heading, notice] of [
    ["/mentions-legales.html", "Mentions légales", "n'ont pas été fournies"],
    ["/cgv.html", "Conditions de vente", "n'ont pas été fournies"],
    ["/confidentialite.html", "Confidentialité", "n'a pas été fournie"]
  ]) {
    await page.goto(path);
    await expect(page.getByRole("heading", { name: heading })).toBeVisible();
    await expect(page.locator("body")).toContainText(notice);
    await expect(page.locator("body")).not.toContainText(/démonstration|fictif|12 rue des Lumières|contact@maison-aurel\.com/i);
  }
});

test("admin can open the hotel configuration and employee screens", async ({ page }) => {
  const email = process.env.MAISON_AUREL_ADMIN_EMAIL;
  const password = process.env.MAISON_AUREL_ADMIN_PASSWORD;
  if (!email || !password) throw new Error("Set MAISON_AUREL_ADMIN_EMAIL and MAISON_AUREL_ADMIN_PASSWORD for the validation copy.");

  await page.goto("/login.html");
  await page.getByRole("textbox", { name: "E-mail", exact: true }).fill(email);
  await page.getByLabel("Mot de passe").fill(password);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(/\/staff\.html$/);
  await page.getByRole("button", { name: "Administration" }).click();

  await expect(page.locator("#hotel-settings-form")).toBeVisible();
  await expect(page.locator("#employee-management")).toContainText(email);
  await expect(page.locator("#employee-management")).not.toContainText("ERREUR:");
});

for (const [role, canManage] of [["finance", false], ["laundry", true]]) {
  test(`${role} ${canManage ? "can manage" : "can only view"} laundry order status`, async ({ page }) => {
    await page.addInitScript(() => {
      localStorage.setItem("aurel_session", JSON.stringify({ token: "validation-token" }));
    });
    await page.route("**/api/**", async route => {
      const path = new URL(route.request().url()).pathname;
      const body = path === "/api/moi"
        ? { email: `${role}@validation.invalid`, nom: "Validation", prenom: role, role }
        : path === "/api/laundry/orders"
          ? [{
            id_commande: "00000000-0000-4000-8000-000000000001",
            date_commande: "2026-12-20T08:00:00",
            prenom: "Client",
            nom: "Validation",
            articles: [{ article: "Chemise", quantite: 2, service: "Pressing" }],
            express: false,
            montant: 14,
            statut: "recue"
          }]
          : [];
      await route.fulfill({ status: 200, contentType: "application/json", body: JSON.stringify(body) });
    });

    await page.goto("/staff.html");
    await page.getByRole("button", { name: "Blanchisserie" }).click();
    const statusControl = page.locator("[data-laundry-status]");
    if (canManage) {
      await expect(statusControl).toHaveCount(1);
      await expect(statusControl).toHaveValue("recue");
    } else {
      await expect(statusControl).toHaveCount(0);
      await expect(page.locator("#view")).toContainText("recue");
    }
  });
}

test("client reservations remain visible after refresh and re-login", async ({ page }) => {
  const email = process.env.E2E_CLIENT_EMAIL;
  const password = process.env.E2E_CLIENT_PASSWORD;
  test.skip(!email || !password, "Set E2E_CLIENT_EMAIL and E2E_CLIENT_PASSWORD for the validation copy.");

  const offersResponse = await page.request.get("/api/offres");
  expect(offersResponse.ok()).toBeTruthy();
  const offers = await offersResponse.json();

  await page.goto("/login.html");
  await page.locator('#lf [name="email"]').fill(email);
  await page.locator('#lf [name="password"]').fill(password);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(/account\.html/);
  await expect(page.locator("#main")).toContainText("Les offres de la maison");
  if (offers.length) await expect(page.locator("#main")).toContainText(offers[0].titre);
  await page.goto("/reservations.html");
  await expect(page.locator("#main h1").last()).toHaveText("Vos réservations");
  const firstView = await page.locator("#main").innerText();

  await page.reload();
  await expect(page.locator("#main")).toContainText("Vos réservations");
  expect(await page.locator("#main").innerText()).toBe(firstView);

  await page.locator("#out").click();
  await page.goto("/login.html");
  await page.locator('#lf [name="email"]').fill(email);
  await page.locator('#lf [name="password"]').fill(password);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(/account\.html/);
  await page.goto("/reservations.html");
  await expect(page.locator("#main")).toContainText("Vos réservations");
  expect(await page.locator("#main").innerText()).toBe(firstView);
});

test("client edit form sends category and room count to the reservation API", async ({ page }) => {
  const email = process.env.E2E_CLIENT_EMAIL;
  const password = process.env.E2E_CLIENT_PASSWORD;
  test.skip(!email || !password, "Set E2E_CLIENT_EMAIL and E2E_CLIENT_PASSWORD for the validation copy.");

  await page.goto("/login.html");
  await page.locator('#lf [name="email"]').fill(email);
  await page.locator('#lf [name="password"]').fill(password);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(/account\.html/);
  const token = await page.evaluate(() =>
    JSON.parse(localStorage.getItem("aurel_session")).token);
  const headers = { Authorization: `Bearer ${token}` };
  const arrival = new Date();
  arrival.setUTCHours(12, 0, 0, 0);
  arrival.setUTCDate(arrival.getUTCDate() + 160);
  const departure = new Date(arrival);
  departure.setUTCDate(departure.getUTCDate() + 2);
  const arrivee = arrival.toISOString().slice(0, 10);
  const depart = departure.toISOString().slice(0, 10);
  const availability = await page.request.get(
    `/api/disponibilites?arrivee=${arrivee}&depart=${depart}&personnes=2`,
    { headers });
  expect(availability.status()).toBe(200);
  const room = (await availability.json())[0];
  expect(room).toBeTruthy();
  const categories = await page.request.get("/api/categories");
  expect(categories.status()).toBe(200);
  const category = (await categories.json()).find(item => item.libelle === room.categorie);
  expect(category).toBeTruthy();
  const booking = await page.request.post("/api/reservations", {
    headers,
    data: {
      id_categorie: category.id_categorie,
      date_arrivee: arrivee,
      date_depart: depart,
      nb_adultes: 2,
      nb_enfants: 0,
      nb_chambres: 1
    }
  });
  expect(booking.status()).toBe(200);
  const reservation = (await booking.json()).num_reservation;

  await page.goto("/reservations.html");
  await page.locator(`[data-open="${reservation}"]`).click();
  await page.locator("[data-edit]").click();
  await expect(page.locator('#ef [name="category"]')).toHaveValue(String(category.id_categorie));
  await page.locator('#ef [name="rooms"]').fill("1");
  const responsePromise = page.waitForResponse(response =>
    new URL(response.url()).pathname === `/api/reservations/${reservation}`
      && response.request().method() === "PUT");
  await page.locator('#ef button[type="submit"]').click();
  const response = await responsePromise;
  expect(response.status()).toBe(200);
  const payload = response.request().postDataJSON();
  expect(payload.id_categorie).toBe(category.id_categorie);
  expect(payload.nb_chambres).toBe(1);
});
