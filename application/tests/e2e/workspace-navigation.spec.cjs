const { test, expect } = require("@playwright/test");
const path = require("node:path");

async function loginLiveAdmin(page) {
  await loginWithCredentials(page, process.env.E2E_ADMIN_EMAIL, process.env.E2E_ADMIN_PASSWORD,
    /staff\.html(?:#.*)?$/);
}

async function loginWithCredentials(page, email, password, destination = /account\.html(?:#.*)?$/) {
  await page.goto("/login.html");
  await page.locator('#lf [name="email"]').fill(email);
  await page.locator('#lf [name="password"]').fill(password);
  await page.getByRole("button", { name: "Se connecter" }).click();
  await page.waitForURL(destination);
}

async function mockRole(page, role) {
  const state = { rolePermissionPosts: [] };
  await page.addInitScript(() => {
    localStorage.setItem("aurel_session", JSON.stringify({ token: "workspace-navigation-test" }));
  });
  await page.route("**/api/**", async route => {
    const endpoint = new URL(route.request().url()).pathname;
    let body = [];
    if (endpoint === "/api/moi") {
      body = { role, id_client: role === "client" ? 1 : null, prenom: "Validation", nom: "Navigation" };
    } else if (endpoint === "/api/admin/role-permissions") {
      body = [{
        id_role: 1,
        code_role: "admin",
        libelle: "Administrateur",
        departement: "Direction",
        code_permission: "users.manage",
        actif: true
      }];
    } else if (endpoint.startsWith("/api/admin/role-permissions/") && route.request().method() === "POST") {
      state.rolePermissionPosts.push(endpoint);
      body = { id_role: 1, code_role: "admin", code_permission: "users.manage", actif: true };
    } else if (endpoint === "/api/configuration") {
      body = {
        nom: "MAISON AUREL",
        devise: "EUR",
        taux_acompte: 30,
        points_par_euro: 2,
        seuil_fidelite_argent: 500,
        seuil_fidelite_or: 1500
      };
    } else if (endpoint === "/api/stats/occupation") {
      body = [{
        mois: "2027-02",
        nuitees_vendues: 4,
        nuitees_disponibles: 532,
        taux_occupation: 0.75,
        adr: 180,
        revpar: 1.35
      }];
    } else if (endpoint === "/api/stats/services") {
      body = [{ libelle: "Petit-déjeuner", type_service: "restaurant", chiffre_affaires: 44 }];
    }
    await route.fulfill({ status: 200, contentType: "application/json", body: JSON.stringify(body) });
  });
  return state;
}

test("client navigation exposes blanchisserie.html", async ({ page }) => {
  await mockRole(page, "client");
  await page.goto("/blanchisserie.html");

  const link = page.locator('#nav a[href="blanchisserie.html"]');
  await expect(link).toBeVisible();
  await expect(link).toContainText("blanchisserie");
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "laundry-client-navigation.png"),
      fullPage: true
    });
  }
});

test("staff navigation opens its laundry workflow from blanchisserie.html", async ({ page }) => {
  await mockRole(page, "laundry");
  await page.goto("/staff.html");

  const link = page.locator('#tabs a[href="blanchisserie.html"]');
  await expect(link).toBeVisible();
  await link.click();
  await page.waitForURL(/staff\.html#laundry$/);
  await expect(page.locator("#view h1")).toHaveText("Commandes de blanchisserie");
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "laundry-staff-navigation.png"),
      fullPage: true
    });
  }
});

test("staff dashboard displays ADR, RevPAR and service revenue values", async ({ page }) => {
  await mockRole(page, "admin");
  await page.goto("/staff.html");

  await expect(page.locator("#view")).toContainText("ADR dernier mois");
  await expect(page.locator("#view")).toContainText("180,00");
  await expect(page.locator("#view")).toContainText("RevPAR dernier mois");
  await expect(page.locator("#view")).toContainText("1,35");
  await expect(page.locator("#view")).toContainText("Petit-déjeuner");
  await expect(page.locator("#view")).toContainText("44,00");
});

test("a slower dashboard response cannot replace the staff view selected afterwards", async ({ page }) => {
  await mockRole(page, "admin");
  await page.route("**/api/stats/occupation", async route => {
    await new Promise(resolve => setTimeout(resolve, 500));
    await route.fulfill({ status: 200, contentType: "application/json", body: "[]" });
  });
  await page.goto("/staff.html");
  await page.locator('#tabs button[data-id="res"]').click();
  await expect(page.locator("#view h1")).toHaveText("Réservations");
  await page.waitForTimeout(600);
  await expect(page.locator("#view h1")).toHaveText("Réservations");
});

test("admin can assign a known role permission from the administration screen", async ({ page }) => {
  const state = await mockRole(page, "admin");
  await page.goto("/staff.html#admin");

  const form = page.locator("#role-permission-add");
  await expect(form).toBeVisible();
  await form.locator('[name="role"]').selectOption("1");
  await form.locator('[name="permission"]').selectOption("users.manage");
  await form.getByRole("button", { name: "Ajouter / réactiver" }).click();

  await expect(page.locator("#role-permission-status")).toContainText("Permission activée");
  expect(state.rolePermissionPosts).toEqual(["/api/admin/role-permissions/1/users.manage"]);
});

test("live admin dashboard renders database-backed occupancy and service metrics", async ({ page }) => {
  test.skip(!process.env.E2E_ADMIN_EMAIL || !process.env.E2E_ADMIN_PASSWORD,
    "Requires temporary administrator credentials for the validation copy.");

  const pageErrors = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  await loginLiveAdmin(page);

  await expect(page.locator("#view h1")).toHaveText("Tableau de bord");
  await expect(page.locator("#view")).toContainText("ADR dernier mois");
  await expect(page.locator("#view")).toContainText("RevPAR dernier mois");
  await expect(page.locator("#view")).toContainText("Chiffre d'affaires des services");
  await expect(page.locator("#view")).toContainText("Petit-déjeuner");
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "f11-dashboard-live.png"),
      fullPage: true
    });
  }
  expect(pageErrors).toEqual([]);
});

test("live admin creates, changes the role of and blocks an employee in the UI", async ({ page }) => {
  const email = process.env.E2E_QA_EMPLOYEE_EMAIL;
  const password = process.env.E2E_QA_EMPLOYEE_PASSWORD;
  test.skip(!process.env.E2E_ADMIN_EMAIL || !process.env.E2E_ADMIN_PASSWORD || !email || !password,
    "Requires temporary administrator and employee credentials for the validation copy.");

  await loginLiveAdmin(page);
  await page.locator('#tabs button[data-id="admin"]').click();

  const create = page.locator("#employee-create");
  await expect(create).toBeVisible();
  await create.locator('[name="email"]').fill(email);
  await create.locator('[name="mot_de_passe"]').fill(password);
  await create.locator('[name="nom"]').fill("Validation UI");
  await create.locator('[name="prenom"]').fill("Employe");
  await create.locator('[name="telephone"]').fill("+33000000999");
  const laundryRole = create.locator('[name="id_role"] option').filter({ hasText: "Blanchisserie" }).first();
  await create.locator('[name="id_role"]').selectOption(await laundryRole.getAttribute("value"));
  await create.locator('[name="date_embauche"]').fill(process.env.E2E_HIRE_DATE || "2026-12-20");
  await create.getByRole("button", { name: "Créer l'employé" }).click();
  await expect(page.locator("#employee-feedback")).toContainText("Employé créé.");

  const row = page.locator("#employee-management tr[data-employee]").filter({ hasText: email });
  await expect(row).toBeVisible();
  const housekeepingRole = row.locator('select[name="id_role"] option').filter({ hasText: "Housekeeping" }).first();
  const housekeepingValue = await housekeepingRole.getAttribute("value");
  await row.locator('select[name="id_role"]').selectOption(housekeepingValue);
  await row.locator('select[name="statut"]').selectOption("bloque");
  await row.locator("button[data-employee-save]").click();

  const updatedRow = page.locator("#employee-management tr[data-employee]").filter({ hasText: email });
  await expect(updatedRow.locator('select[name="statut"]')).toHaveValue("bloque");
  await expect(updatedRow.locator('select[name="id_role"]')).toHaveValue(housekeepingValue);
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "admin-employee-created-blocked.png"),
      fullPage: true
    });
  }
});

test("live admin creates a shift from the planning screen", async ({ page }) => {
  if (!process.env.E2E_ADMIN_EMAIL || !process.env.E2E_ADMIN_PASSWORD)
    throw new Error("Temporary validation administrator credentials are required.");
  await loginLiveAdmin(page);
  await page.locator('#tabs button[data-id="shifts"]').click();
  await expect(page.locator("#shift-form")).toBeVisible();
  const form = page.locator("#shift-form");
  await form.locator('[name="employee"]').selectOption({ index: 1 });
  const employeeId = await form.locator('[name="employee"]').inputValue();
  const token = await page.evaluate(() => JSON.parse(localStorage.getItem("aurel_session")).token);
  const shiftsResponse = await page.request.get("/api/shifts", {
    headers: { Authorization: `Bearer ${token}` }
  });
  expect(shiftsResponse.status()).toBe(200);
  const existingShifts = await shiftsResponse.json();
  const occupiedDates = new Set(existingShifts
    .filter(shift => String(shift.id_employe) === employeeId)
    .map(shift => String(shift.jour).slice(0, 10)));
  let day = new Date();
  day.setUTCHours(12, 0, 0, 0);
  let shiftDate;
  for (let offset = 50; offset < 415; offset++) {
    const candidate = new Date(day);
    candidate.setUTCDate(candidate.getUTCDate() + offset);
    const value = candidate.toISOString().slice(0, 10);
    if (!occupiedDates.has(value)) {
      shiftDate = value;
      break;
    }
  }
  expect(shiftDate, "an unused date for the selected employee").toBeTruthy();
  await form.locator('[name="jour"]').fill(shiftDate);
  await form.locator('[name="debut"]').fill("10:00");
  await form.locator('[name="fin"]').fill("11:00");
  const post = `Validation QA ${Date.now()}`;
  await form.locator('[name="poste"]').fill(post);
  const responsePromise = page.waitForResponse(response =>
    new URL(response.url()).pathname === "/api/shifts"
      && response.request().method() === "POST");
  await form.getByRole("button", { name: "Enregistrer le shift" }).click();
  const response = await responsePromise;
  expect(response.status()).toBe(200);
  await expect(page.locator("#view")).toContainText(post);
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "v6-admin-shift-created.png"),
      fullPage: true
    });
  }
});

test("live admin can create, edit and delete an unused reference with an audit entry", async ({ page }) => {
  if (!process.env.E2E_ADMIN_EMAIL || !process.env.E2E_ADMIN_PASSWORD)
    throw new Error("Temporary validation administrator credentials are required.");
  await loginLiveAdmin(page);
  await page.locator('#tabs button[data-id="admin"]').click();
  const table = page.locator("#tb");
  await table.selectOption("equipement");
  const name = `QA F12 ${Date.now()}`;
  const form = page.locator("#af");
  await form.locator('[name="libelle"]').fill(name);
  await form.locator('[name="type_equipement"]').fill("validation");
  await form.getByRole("button", { name: "Ajouter" }).click();
  const row = page.locator("#tbv tbody tr").filter({ hasText: name });
  await expect(row).toBeVisible();
  const id = await row.locator("td").first().textContent();
  await row.locator(`[data-edit="${id.trim()}"]`).click();
  await page.locator('#dlg [name="type_equipement"]').fill("validation révisee");
  await page.locator('#dlg button[type="submit"]').click();
  await expect(page.locator("#tbv tbody tr").filter({ hasText: "validation révisee" })).toBeVisible();

  const deleteResponse = page.waitForResponse(response =>
    new URL(response.url()).pathname === `/api/admin/equipement/${id.trim()}`
      && response.request().method() === "DELETE");
  page.once("dialog", dialog => dialog.accept());
  await page.locator(`#tbv [data-delete="${id.trim()}"]`).click();
  const response = await deleteResponse;
  expect(response.status()).toBe(200);
  await expect(page.locator("#tbv tbody tr").filter({ hasText: name })).toHaveCount(0);
  await page.locator('#tabs button[data-id="admin"]').click();
  await expect(page.locator("#audit-log")).toContainText("admin.delete");
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "v6-admin-reference-delete-audit.png"),
      fullPage: true
    });
  }
});

test("live staff navigation opens the laundry workflow", async ({ page }) => {
  test.skip(!process.env.E2E_ADMIN_EMAIL || !process.env.E2E_ADMIN_PASSWORD,
    "Requires temporary administrator credentials for the validation copy.");

  await loginLiveAdmin(page);
  const link = page.locator('#tabs a[href="blanchisserie.html"]');
  await expect(link).toBeVisible();
  await link.click();
  await page.waitForURL(/staff\.html#laundry$/);
  await expect(page.locator("#view h1")).toHaveText("Commandes de blanchisserie");
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "laundry-staff-live.png"),
      fullPage: true
    });
  }
});

test("live client navigation opens blanchisserie.html from the account menu", async ({ page }) => {
  const email = process.env.E2E_ACTIVE_CLIENT_EMAIL;
  const password = process.env.E2E_ACTIVE_CLIENT_PASSWORD;
  test.skip(!email || !password, "Requires a client with an active validation stay.");

  await loginWithCredentials(page, email, password);
  const link = page.locator('#nav a[href="blanchisserie.html"]');
  await expect(link).toBeVisible();
  await link.click();
  await page.waitForURL(/blanchisserie\.html$/);
  await expect(page.locator('#nav a[data-panel="services"]')).toHaveAttribute("aria-current", "page");
  await expect(page.locator("#laundry-form")).toBeVisible();
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "laundry-client-live.png"),
      fullPage: true
    });
  }
});

test("live client can open invoices, reviews and complaints screens", async ({ page }) => {
  const reviewEmail = process.env.E2E_REVIEW_CLIENT_EMAIL;
  const reviewPassword = process.env.E2E_REVIEW_CLIENT_PASSWORD;
  const complaintEmail = process.env.E2E_ACTIVE_CLIENT_EMAIL;
  const complaintPassword = process.env.E2E_ACTIVE_CLIENT_PASSWORD;
  test.skip(!reviewEmail || !reviewPassword || !complaintEmail || !complaintPassword,
    "Requires validation clients with a completed stay and a seeded complaint.");

  await loginWithCredentials(page, reviewEmail, reviewPassword);
  await page.goto("/releve.html");
  await expect(page.locator("#main h1")).toHaveText("Factures et paiements");
  await expect(page.locator("#main")).toContainText("Total TTC");
  await page.goto("/reservations.html");
  await expect(page.locator("#main")).toContainText("Avis sur vos séjours");
  await expect(page.locator("#main")).toContainText("Séjour de validation");

  await loginWithCredentials(page, complaintEmail, complaintPassword);
  await page.goto("/remarques.html");
  await expect(page.locator("#main")).toContainText("Réclamations et remarques");
  await expect(page.locator("#main")).toContainText("demande d'information sur le séjour");
});

test("live admin can open invoices, complaints, shifts and audit screens", async ({ page }) => {
  test.skip(!process.env.E2E_ADMIN_EMAIL || !process.env.E2E_ADMIN_PASSWORD,
    "Requires temporary administrator credentials for the validation copy.");

  await loginLiveAdmin(page);
  for (const [tab, heading] of [
    ["fac", "Factures & paiements"],
    ["rec", "Réclamations affectées"],
    ["shifts", "Planning des shifts"]
  ]) {
    await page.locator(`#tabs button[data-id="${tab}"]`).click();
    await expect(page.locator("#view h1")).toHaveText(heading);
  }
  await page.locator('#tabs button[data-id="admin"]').click();
  await expect(page.locator("#audit-log table")).toBeVisible();
  if (process.env.E2E_SCREENSHOT_DIR) {
    await page.screenshot({
      path: path.join(process.env.E2E_SCREENSHOT_DIR, "admin-workflow-modules-live.png"),
      fullPage: true
    });
  }
});
