import { api, session, me, esc } from "./api.js";

const modes = {
  restaurant: {
    place: "restaurant",
    title: "Réserver une table",
    intro: "Choisissez une date, une heure et le nombre de personnes.",
    preference: "Emplacement",
    options: ["Salle", "Terrasse"]
  },
  bar: {
    place: "bar",
    title: "Réserver au bar",
    intro: "Réservez un moment au comptoir ou dans le salon.",
    preference: "Emplacement",
    options: ["Comptoir", "Salon"]
  },
  patisserie: {
    place: "chambre",
    title: "Room Service",
    intro: "Demandez une livraison en chambre pour un séjour actif.",
    preference: "Livraison",
    options: ["Livraison en chambre"]
  }
};

const dialog = document.createElement("dialog");
dialog.id = "restaurant-reservation";
dialog.className = "restaurant-dialog";
dialog.innerHTML = `
  <button class="restaurant-dialog-close" type="button" aria-label="Fermer">Fermer ✕</button>
  <div class="restaurant-dialog-head">
    <p class="eyebrow">MAISON AUREL · TABLE &amp; BIEN-ÊTRE</p>
    <h2 id="restaurant-dialog-title">Réserver</h2>
    <p id="restaurant-dialog-intro"></p>
  </div>
  <ol class="restaurant-progress" aria-label="Progression">
    <li class="active">1 · Date</li><li>2 · Préférences</li><li>3 · Compte</li><li>4 · Confirmation</li>
  </ol>
  <form id="restaurant-step-1" class="restaurant-step">
    <label>Date<input type="date" name="date" required></label>
    <label>Heure<select name="heure" required><option value="">Choisissez une date</option></select></label>
    <label>Personnes<input type="number" name="personnes" min="1" max="12" value="2" required></label>
    <button class="btn" type="submit">Voir les créneaux</button>
  </form>
  <form id="restaurant-step-2" class="restaurant-step" hidden>
    <label id="restaurant-preference-label">Préférence<select name="preference"></select></label>
    <label id="restaurant-stay-label" hidden>Séjour actuel<select name="num_sejour"><option value="">Sélectionnez un séjour actif</option></select></label>
    <label>Allergies ou régime<input name="allergies" autocomplete="off"></label>
    <label id="restaurant-remarks-label">Message<textarea name="remarques"></textarea></label>
    <div class="restaurant-actions"><button class="btn ghost" type="button" data-back="1">Retour</button><button class="btn" type="submit">Continuer</button></div>
  </form>
  <div id="restaurant-step-3" class="restaurant-step" hidden>
    <div id="restaurant-auth-choice">
      <p>Connectez-vous ou créez votre compte pour enregistrer la demande.</p>
      <div class="restaurant-actions">
        <a class="btn ghost" id="restaurant-login" href="login.html">Se connecter</a>
        <a class="btn" id="restaurant-signup" href="signup.html">Créer un compte</a>
      </div>
    </div>
    <div id="restaurant-auth-connected" hidden>
      <p id="restaurant-user"></p>
      <button class="btn" id="restaurant-to-summary" type="button">Voir le récapitulatif</button>
    </div>
  </div>
  <div id="restaurant-step-4" class="restaurant-step" hidden>
    <div id="restaurant-summary"></div>
    <div class="restaurant-actions"><button class="btn ghost" type="button" data-back="2">Retour</button><button class="btn" id="restaurant-confirm" type="button">Confirmer la demande</button></div>
  </div>
  <p id="restaurant-status" class="status" role="status" aria-live="polite"></p>
`;
document.body.append(dialog);

const $ = selector => dialog.querySelector(selector);
const $$ = selector => [...dialog.querySelectorAll(selector)];
const state = { mode: "restaurant", form: {}, user: null, created: null };

function setStatus(message, error = false) {
  const status = $("#restaurant-status");
  status.textContent = message;
  status.className = `status on${error ? " err" : ""}`;
  status.hidden = !message;
}

function goStep(step) {
  $$(".restaurant-step").forEach((section, index) => { section.hidden = index + 1 !== step; });
  $$(".restaurant-progress li").forEach((item, index) => item.classList.toggle("active", index + 1 === step));
  dialog.scrollTop = 0;
}

function today() {
  const date = new Date();
  date.setMinutes(date.getMinutes() - date.getTimezoneOffset());
  return date.toISOString().slice(0, 10);
}

async function loadSlots() {
  const form = $("#restaurant-step-1");
  const date = form.elements.date.value;
  const persons = Number(form.elements.personnes.value);
  const select = form.elements.heure;
  if (!date || persons < 1) {
    select.innerHTML = `<option value="">Choisissez une date</option>`;
    return;
  }
  select.innerHTML = `<option value="">Chargement…</option>`;
  try {
    const place = modes[state.mode].place;
    const slots = await api(`/restaurant/reservations/slots?lieu=${place}&date=${date}&personnes=${persons}`, { auth: false });
    select.innerHTML = slots.length
      ? slots.map(time => `<option value="${esc(time)}">${esc(time)}</option>`).join("")
      : `<option value="">Aucun créneau disponible</option>`;
  } catch (error) {
    select.innerHTML = `<option value="">Indisponible</option>`;
    setStatus(error.message, true);
  }
}

function open(mode) {
  state.mode = mode;
  state.created = null;
  $("#restaurant-confirm").hidden = false;
  $("#restaurant-confirm").disabled = false;
  const config = modes[mode];
  $("#restaurant-dialog-title").textContent = config.title;
  $("#restaurant-dialog-intro").textContent = config.intro;
  $("#restaurant-preference-label").firstChild.textContent = config.preference;
  $("#restaurant-step-2 [name=preference]").innerHTML =
    config.options.map(option => `<option>${esc(option)}</option>`).join("");
  $("#restaurant-remarks-label").firstChild.textContent =
    mode === "patisserie" ? "Pâtisseries et quantités" : "Message";
  $("#restaurant-step-1 [name=date]").min = today();
  const next = encodeURIComponent("restaurant.html");
  $("#restaurant-login").href = `login.html?next=${next}`;
  $("#restaurant-signup").href = `signup.html?next=${next}`;
  goStep(1);
  setStatus("");
  dialog.showModal();
}

async function showAuth() {
  state.user = session.get()?.token ? await me().catch(() => null) : null;
  if (state.user?.role === "client") {
    $("#restaurant-auth-choice").hidden = true;
    $("#restaurant-auth-connected").hidden = false;
    $("#restaurant-user").textContent = `Compte connecté : ${state.user.email}`;
    await loadStays();
  } else {
    $("#restaurant-auth-choice").hidden = false;
    $("#restaurant-auth-connected").hidden = true;
  }
}

async function loadStays() {
  const label = $("#restaurant-stay-label");
  const select = $("#restaurant-step-2 [name=num_sejour]");
  if (modes[state.mode].place !== "chambre") {
    label.hidden = true;
    select.required = false;
    select.value = "";
    return;
  }
  try {
    const stays = await api("/sejours");
    const active = stays.filter(stay => !stay.date_checkout);
    select.innerHTML = `<option value="">Sélectionnez un séjour actif</option>`
      + active.map(stay => `<option value="${esc(String(stay.num_sejour))}">Séjour n° ${esc(String(stay.num_sejour))}${stay.num_chambre ? ` · Chambre ${esc(String(stay.num_chambre))}` : ""}</option>`).join("");
    label.hidden = active.length === 0;
    select.required = true;
    if (!active.length) setStatus("Aucun séjour actif n'est associé à votre compte.", true);
  } catch (error) {
    label.hidden = false;
    select.required = true;
    setStatus(error.message, true);
  }
}

function renderSummary() {
  const form1 = $("#restaurant-step-1"), form2 = $("#restaurant-step-2");
  const config = modes[state.mode];
  const placeLabel = state.mode === "restaurant" ? "Restaurant"
    : state.mode === "bar" ? "Bar" : "Pâtisserie";
  $("#restaurant-summary").innerHTML = `
    <p class="eyebrow">Récapitulatif</p>
    <h3>${esc(config.title)}</h3>
    <dl><dt>Lieu</dt><dd>${placeLabel}</dd>
    <dt>Date</dt><dd>${esc(form1.elements.date.value)}</dd>
    <dt>Heure</dt><dd>${esc(form1.elements.heure.value)}</dd>
    <dt>Personnes</dt><dd>${esc(form1.elements.personnes.value)}</dd>
    <dt>${esc(config.preference)}</dt><dd>${esc(form2.elements.preference.value)}</dd>
    ${form2.elements.allergies.value ? `<dt>Allergies</dt><dd>${esc(form2.elements.allergies.value)}</dd>` : ""}
    ${form2.elements.remarques.value ? `<dt>Message</dt><dd>${esc(form2.elements.remarques.value)}</dd>` : ""}</dl>`;
}

$("#restaurant-step-1").addEventListener("submit", event => {
  event.preventDefault();
  const form = event.currentTarget;
  if (!form.elements.heure.value) return setStatus("Choisissez un créneau disponible.", true);
  state.form.date = form.elements.date.value;
  state.form.heure = form.elements.heure.value;
  state.form.personnes = Number(form.elements.personnes.value);
  goStep(2);
});

$("#restaurant-step-1 [name=date]").addEventListener("change", loadSlots);
$("#restaurant-step-1 [name=personnes]").addEventListener("change", loadSlots);

$("#restaurant-step-2").addEventListener("submit", async event => {
  event.preventDefault();
  const form = event.currentTarget;
  await showAuth();
  if (modes[state.mode].place === "chambre" && !form.elements.num_sejour.value) {
    return setStatus("Sélectionnez un séjour actif pour une livraison en chambre.", true);
  }
  state.form.preference = form.elements.preference.value;
  state.form.allergies = form.elements.allergies.value.trim();
  state.form.remarques = form.elements.remarques.value.trim();
  state.form.num_sejour = form.elements.num_sejour.value ? Number(form.elements.num_sejour.value) : null;
  goStep(3);
});

$("#restaurant-to-summary").addEventListener("click", () => {
  renderSummary();
  goStep(4);
});

$("#restaurant-confirm").addEventListener("click", async () => {
  const button = $("#restaurant-confirm");
  if (button.disabled || state.created) return;
  button.disabled = true;
  try {
    const remarks = [
      state.form.preference,
      state.form.remarques
    ].filter(Boolean).join(" · ");
    const result = await api("/restaurant/reservations", {
      method: "POST",
      body: {
        lieu: modes[state.mode].place,
        date: state.form.date,
        heure: state.form.heure,
        nb_personnes: state.form.personnes,
        allergies: state.form.allergies || null,
        remarques: remarks || null,
        ...(state.form.num_sejour ? { num_sejour: state.form.num_sejour } : {})
      }
    });
    state.created = result.id_reservation_restaurant;
    $("#restaurant-summary").innerHTML = `
      <p class="eyebrow">Demande enregistrée</p>
      <h3>Votre code de réservation</h3>
      <p class="restaurant-code">MA-${String(state.created).padStart(5, "0")}</p>
      <p>Votre demande est confirmée et enregistrée dans votre espace client.</p>`;
    button.hidden = true;
    setStatus("Votre demande est confirmée et enregistrée dans votre espace client.");
  } catch (error) {
    setStatus(error.message, true);
  } finally {
    button.disabled = false;
  }
});

$$("[data-back]").forEach(button => button.addEventListener("click", () => goStep(Number(button.dataset.back))));
dialog.querySelector(".restaurant-dialog-close").addEventListener("click", () => dialog.close());
dialog.addEventListener("click", event => { if (event.target === dialog) dialog.close(); });

document.querySelectorAll("[data-reserve]").forEach(button =>
  button.addEventListener("click", () => open(button.dataset.reserve)));
