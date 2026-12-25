import { api, session, me, loadRooms, eur2, esc, fmtDate } from "./api.js";

const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
const state = { rooms: [], availability: [], selected: null, createdReservation: null, card: null, offerCode: null, offer: null };

function status(step, message, error = false) {
  const box = $(`#booking-status-${step}`);
  box.textContent = message;
  box.className = `status booking-status on${error ? " err" : ""}`;
  box.hidden = false;
}

function goStep(step) {
  $$(".booking-step").forEach(section => { section.hidden = Number(section.dataset.step) !== step; });
  $$("[data-progress]").forEach(item => item.classList.toggle("active", Number(item.dataset.progress) === step));
  window.scrollTo({ top: 0, behavior: "smooth" });
}

function setDateLimits() {
  const today = new Date().toISOString().slice(0, 10);
  const arrival = $("#booking-step-1 [name=arrival]");
  const departure = $("#booking-step-1 [name=departure]");
  arrival.min = departure.min = today;
  const sanitize = () => {
    if (arrival.value && arrival.value < today) arrival.value = "";
    if (departure.value && departure.value < today) departure.value = "";
    if (arrival.value && departure.value && departure.value <= arrival.value) departure.value = "";
    departure.min = arrival.value || today;
  };
  sanitize();
  addEventListener("pageshow", sanitize);
  arrival.addEventListener("change", () => {
    departure.min = arrival.value || today;
    if (departure.value && departure.value <= arrival.value) departure.value = "";
  });
  return sanitize;
}

function queryState() {
  const params = new URLSearchParams(location.search);
  const form = $("#booking-step-1");
  for (const name of ["arrival", "departure", "adults", "children", "promo"]) {
    if (params.get(name)) form.elements[name].value = params.get(name);
  }
  if (params.get("room")) form.elements.room.value = params.get("room");
  const promo = params.get("promo") || params.get("code");
  if (promo) form.elements.promo.value = promo;
  state.offerCode = promo || null;
}

function validDates(form) {
  const arrival = form.elements.arrival.value;
  const departure = form.elements.departure.value;
  if (!arrival || !departure) throw new Error("Choisissez une date d'arrivée et une date de départ.");
  if (departure <= arrival) throw new Error("La date de départ doit être après la date d'arrivée.");
  if (arrival < new Date().toISOString().slice(0, 10)) throw new Error("La date d'arrivée ne peut pas être passée.");
  const stayNights = (Date.parse(`${departure}T00:00:00Z`) - Date.parse(`${arrival}T00:00:00Z`)) / 86400000;
  if (stayNights > 30) throw new Error("Un séjour ne peut pas dépasser 30 nuits.");
}

function roomByName(name) {
  return state.rooms.find(room => room.name === name);
}

async function eligibleOfferForBooking(category, arrival, departure) {
  const clientSession = session.get()?.role === "client";
  const catalog = await api(clientSession ? "/client/offres-actives" : "/offres",
    clientSession ? {} : { auth: false });
  const offer = catalog.find(item =>
    String(item.code_offre).toLowerCase() === state.offerCode.toLowerCase());
  if (!offer) throw new Error(`L’offre ${state.offerCode} n’est pas active actuellement.`);

  const nights = (Date.parse(`${departure}T00:00:00Z`) - Date.parse(`${arrival}T00:00:00Z`)) / 86400000;
  const minimumNights = Number(offer.nuits_minimum ?? 1);
  if (nights < minimumNights)
    throw new Error(`L’offre ${state.offerCode} exige au moins ${minimumNights} nuit${minimumNights > 1 ? "s" : ""}.`);
  const latestDeparture = new Date(`${String(offer.date_fin).slice(0, 10)}T00:00:00Z`);
  latestDeparture.setUTCDate(latestDeparture.getUTCDate() + 1);
  if (arrival < String(offer.date_debut).slice(0, 10)
      || Date.parse(`${departure}T00:00:00Z`) > latestDeparture.getTime())
    throw new Error(`Les dates choisies ne respectent pas la validité de l’offre ${state.offerCode}.`);

  const pointsRequired = Number(offer.points_requis || 0);
  const points = Number(offer.points_client);
  if (pointsRequired > 0 && !clientSession)
    throw new Error(`Connectez-vous pour vérifier les ${pointsRequired.toLocaleString("fr-FR")} points requis par cette offre.`);
  if (pointsRequired > 0 && Number.isFinite(points) && points < pointsRequired)
    throw new Error(`Cette offre exige ${pointsRequired.toLocaleString("fr-FR")} points; votre solde est de ${points.toLocaleString("fr-FR")}.`);

  const params = new URLSearchParams({
    categorie: String(category),
    arrivee,
    depart: departure
  });
  const eligible = await api(`/offres-eligibles?${params}`);
  const match = eligible.find(item =>
    String(item.code_offre).toLowerCase() === state.offerCode.toLowerCase());
  if (!match)
    throw new Error(`L’offre ${state.offerCode} n’est pas éligible pour cette catégorie, ces dates ou votre solde de points.`);
  return { ...offer, ...match };
}

function availabilityCards() {
  const grouped = new Map();
  for (const item of state.availability) {
    if (!grouped.has(item.categorie)) grouped.set(item.categorie, []);
    grouped.get(item.categorie).push(item);
  }
  const selectedRoom = $("#booking-step-1 [name=room]").value;
  const cards = [...grouped.entries()].filter(([name]) => !selectedRoom || `cat${roomByName(name)?.catId}` === selectedRoom)
    .map(([name, items]) => {
      const room = roomByName(name);
      if (!room) return "";
      return `<article class="availability-card">
        <img src="${esc(room.image)}" alt="${esc(room.name)}" loading="lazy">
        <div class="copy"><p class="eyebrow">${items.length} chambre${items.length > 1 ? "s" : ""} disponible${items.length > 1 ? "s" : ""}</p>
        <h2>${esc(room.name)}</h2><p>${esc(room.desc)}</p>
        <p class="meta">${room.size} m² · jusqu'à ${room.capacity} personnes</p>
        <span class="price">${eur2(items[0].prix_total)} pour le séjour</span>
        <button class="btn" type="button" data-select-room="${esc(room.id)}">Réserver</button></div>
      </article>`;
    }).join("");
  $("#booking-availability").innerHTML = cards || `<div class="availability-empty" role="alert">
    <h3>${selectedRoom ? "Cette catégorie n’est pas disponible pour ces dates." : "Aucune chambre disponible pour ces dates."}</h3>
    <p>${selectedRoom
      ? "Vous pouvez consulter les autres catégories disponibles ou modifier vos dates."
      : "Modifiez vos dates ou le nombre de voyageurs pour poursuivre votre recherche."}</p>
    ${selectedRoom ? `<button class="btn" type="button" data-show-all-rooms>Voir toutes les chambres disponibles</button>` : ""}
    <button class="btn ghost" type="button" data-change-dates>Modifier les dates</button>
  </div>`;
  const showAll = $("[data-show-all-rooms]");
  if (showAll) showAll.addEventListener("click", () => {
    $("#booking-step-1 [name=room]").value = "";
    availabilityCards();
  });
  const changeDates = $("[data-change-dates]");
  if (changeDates) changeDates.addEventListener("click", () => goStep(1));
  $$("[data-select-room]").forEach(button => button.addEventListener("click", () => {
    state.selected = roomByName([...grouped.keys()].find(name => `cat${roomByName(name)?.catId}` === button.dataset.selectRoom));
    if (!state.selected) {
      status(2, "La catégorie sélectionnée n’est plus disponible.", true);
      return;
    }
    const form = $("#booking-step-1");
    const select = async () => {
      state.offer = state.offerCode
        ? await eligibleOfferForBooking(state.selected.catId, form.elements.arrival.value, form.elements.departure.value)
        : null;
      renderRecap();
      goStep(3);
    };
    select().catch(error => status(2, error.message, true));
  }));
}

function renderRecap() {
  const form = $("#booking-step-1");
  const room = state.selected;
  const arrival = form.elements.arrival.value;
  const departure = form.elements.departure.value;
  const adults = Number(form.elements.adults.value);
  const children = Number(form.elements.children.value);
  const item = state.availability.find(value => value.categorie === room?.name);
  const before = Number(item?.prix_total);
  const rate = Number(state.offer?.taux_remise || 0);
  const discount = Number.isFinite(before) ? Math.round((before * rate + Number.EPSILON) * 100) / 100 : 0;
  const advantage = rate
    ? `−${eur2(discount)} (${rate} %)`
    : state.offer?.description || "Aucune";
  $("#booking-recap").innerHTML = `<dl><dt>Chambre</dt><dd>${esc(room?.name)}</dd>
    <dt>Dates</dt><dd>${esc(fmtDate(arrival))} → ${esc(fmtDate(departure))}</dd>
    <dt>Voyageurs</dt><dd>${adults} adulte(s), ${children} enfant(s)</dd>
    ${state.offer ? `<dt>Offre</dt><dd>${esc(state.offer.code_offre)}</dd><dt>Avantage</dt><dd>${esc(advantage)}</dd>` : ""}
    <dt>${state.offer && rate ? "Total après remise estimé" : "Total du séjour"}</dt>
    <dd><strong>${eur2(Number.isFinite(before) ? before - discount : before)}</strong></dd></dl>`;
}

async function loadAvailability() {
  const form = $("#booking-step-1");
  validDates(form);
  const adults = Number(form.elements.adults.value);
  const children = Number(form.elements.children.value);
  const persons = adults + children;
  if (persons < 1) throw new Error("Indiquez au moins un voyageur.");
  const selectedRoomId = form.elements.room.value;
  if (selectedRoomId) {
    const selectedRoom = state.rooms.find(room => room.id === selectedRoomId);
    if (!selectedRoom) throw new Error("La catégorie sélectionnée n'est plus disponible.");
    if (persons > selectedRoom.capacity)
      throw new Error(`Cette catégorie accueille ${selectedRoom.capacity} personne${selectedRoom.capacity > 1 ? "s" : ""} au maximum.`);
  }
  const params = new URLSearchParams({ arrivee: form.elements.arrival.value, depart: form.elements.departure.value, personnes: persons });
  state.availability = await api(`/disponibilites?${params}`, { auth: false });
  if (!Array.isArray(state.availability)) throw new Error("Réponse de disponibilité invalide.");
  availabilityCards();
  goStep(2);
}

function luhnOk(value) {
  const digits = String(value).replace(/\D/g, "");
  if (digits.length < 12) return false;
  let sum = 0, doubleDigit = false;
  for (let i = digits.length - 1; i >= 0; i--) {
    let digit = Number(digits[i]);
    if (doubleDigit) { digit *= 2; if (digit > 9) digit -= 9; }
    sum += digit;
    doubleDigit = !doubleDigit;
  }
  return sum % 10 === 0;
}

function validateTestPayment(form) {
  const card = form.elements.card.value;
  const cvv = form.elements.cvv.value;
  if (!luhnOk(card)) throw new Error("Utilisez un numéro de carte de test valide, par exemple 4242 4242 4242 4242.");
  if (!/^\d{3,4}$/.test(cvv)) throw new Error("Le CVV de test doit contenir 3 ou 4 chiffres.");
  if (!form.elements.expiry.value) throw new Error("Indiquez une date d'expiration de test.");
  state.card = { numero_carte: card, expiration: form.elements.expiry.value, cvv };
}

async function showAuthState() {
  const current = session.get()?.token ? await me().catch(() => null) : null;
  if (current?.role === "client") {
    $("#booking-auth").hidden = true;
    $("#booking-confirm").hidden = false;
    $("#booking-connected").textContent = `Compte connecté : ${current.email}`;
    const title = $("#booking-step-4 h2");
    if (title) title.textContent = "Confirmer la réservation";
  } else {
    $("#booking-auth").hidden = false;
    $("#booking-confirm").hidden = true;
    const title = $("#booking-step-4 h2");
    if (title) title.textContent = "Créer le compte et confirmer";
  }
}

function selectAuth(name) {
  $$(".auth-panel").forEach(panel => { panel.hidden = true; });
  $(`#booking-${name}`).hidden = false;
}

async function loginWith(email, password) {
  const result = await api("/auth/connexion", { method: "POST", auth: false, body: { email, mot_de_passe: password } });
  session.set({ token: result.token, role: result.role });
  await showAuthState();
}

async function createBooking() {
  const form = $("#booking-step-1");
  const guests = Number(form.elements.adults.value) + Number(form.elements.children.value);
  if (!state.selected || guests > state.selected.capacity)
    throw new Error(`Cette catégorie accueille ${state.selected?.capacity ?? 0} personne(s) au maximum.`);
  const payload = {
    id_categorie: state.selected.catId,
    date_arrivee: form.elements.arrival.value,
    date_depart: form.elements.departure.value,
    nb_adultes: Number(form.elements.adults.value),
    nb_enfants: Number(form.elements.children.value),
    nb_chambres: 1,
    remarques: $("#booking-step-3 [name=notes]").value.trim() || null
  };
  const availability = await api(`/disponibilites?arrivee=${payload.date_arrivee}&depart=${payload.date_depart}&personnes=${payload.nb_adultes + payload.nb_enfants}`, { auth: false });
  if (!availability.some(item => item.categorie === state.selected.name)) {
    goStep(2);
    status(2, "Cette chambre n'est plus disponible. Choisissez une autre chambre.", true);
    return;
  }
  if (state.offerCode) {
    const offer = await eligibleOfferForBooking(
      payload.id_categorie, payload.date_arrivee, payload.date_depart);
    payload.id_offre = offer.id_offre;
  }
  const reservation = await api("/reservations", { method: "POST", body: payload });
  state.createdReservation = Number(reservation.num_reservation);
  try {
    await api("/client/paiements", {
      method: "POST",
      body: { num_reservation: state.createdReservation, type_paiement: "acompte", ...state.card }
    });
    location.href = `reservations.html?created=${state.createdReservation}`;
  } catch (error) {
    status(4, `${error.message} La réservation n° ${state.createdReservation} est enregistrée. Vous pouvez réessayer le paiement.`, true);
    $("#booking-confirm-button").textContent = "Réessayer le paiement";
  }
}

async function retryPayment() {
  if (!state.createdReservation) return createBooking();
  try {
    await api("/client/paiements", {
      method: "POST",
      body: { num_reservation: state.createdReservation, type_paiement: "acompte", ...state.card }
    });
    location.href = `reservations.html?created=${state.createdReservation}`;
  } catch (error) { status(4, error.message, true); }
}

async function init() {
  const sanitizeDates = setDateLimits();
  state.rooms = await loadRooms();
  $("#booking-room").innerHTML = `<option value="">Toutes les chambres</option>` +
    state.rooms.map(room => `<option value="${esc(room.id)}">${esc(room.name)}</option>`).join("");
  queryState();
  sanitizeDates();

  $("#booking-step-1").addEventListener("submit", async event => {
    event.preventDefault();
    state.offerCode = event.currentTarget.elements.promo.value.trim() || null;
    state.offer = null;
    try {
      status(1, "Recherche des chambres disponibles…");
      await loadAvailability();
    } catch (error) { status(1, error.message, true); }
  });

  $$("[data-back]").forEach(button => button.addEventListener("click", () => goStep(Number(button.dataset.back))));
  $("#booking-step-3").addEventListener("submit", async event => {
    event.preventDefault();
    try {
      validateTestPayment(event.currentTarget);
      const form = event.currentTarget;
      const traveler = { first: form.elements.first.value.trim(), last: form.elements.last.value.trim(), email: form.elements.email.value.trim(), phone: form.elements.phone.value.trim() };
      if (!traveler.first || !traveler.last || !traveler.email || !traveler.phone) throw new Error("Renseignez vos informations de voyageur.");
      $("#booking-create [name=first]").value = traveler.first;
      $("#booking-create [name=last]").value = traveler.last;
      $("#booking-create [name=email]").value = traveler.email;
      $("#booking-create [name=phone]").value = traveler.phone;
      $("#booking-login [name=email]").value = traveler.email;
      await showAuthState();
      goStep(4);
    } catch (error) { status(3, error.message, true); }
  });

  $$("[data-auth]").forEach(button => button.addEventListener("click", () => selectAuth(button.dataset.auth)));
  $("#booking-create").addEventListener("submit", async event => {
    event.preventDefault();
    const form = event.currentTarget;
    const button = form.querySelector('button[type="submit"]');
    const email = form.elements.email.value.trim().toLowerCase();
    const password = form.elements.password.value;
    if (!email || !form.elements.first.value.trim() || !form.elements.last.value.trim()
      || !form.elements.phone.value.trim() || !form.elements.country.value.trim()) {
      status(4, "Renseignez votre prénom, votre nom, votre e-mail, votre téléphone et votre pays.", true);
      return;
    }
    if (password.length < 8 || !/\d/.test(password)) {
      status(4, "Mot de passe : 8 caractères minimum, avec au moins un chiffre.", true);
      return;
    }
    button.disabled = true;
    status(4, "Création du compte en cours…");
    try {
      const result = await api("/auth/inscription", {
        method: "POST", auth: false,
        body: { email, mot_de_passe: password,
          nom: form.elements.last.value.trim(), prenom: form.elements.first.value.trim(),
          telephone: form.elements.phone.value.trim(), pays: form.elements.country.value.trim() }
      });
      $("#booking-create").hidden = true;
      $("#booking-otp").hidden = false;
      status(4, result.message || "Un code de vérification a été envoyé.");
    } catch (error) {
      status(4, error.message || "Impossible de créer le compte pour le moment.", true);
    } finally {
      button.disabled = false;
    }
  });

  $("#booking-otp").addEventListener("submit", async event => {
    event.preventDefault();
    const email = $("#booking-create [name=email]").value.trim().toLowerCase();
    try {
      await api("/auth/verifier", { method: "POST", auth: false, body: { email, code: event.currentTarget.elements.code.value.trim() } });
      await loginWith(email, $("#booking-create [name=password]").value);
      status(4, "Compte vérifié et connecté.");
    } catch (error) { status(4, error.message, true); }
  });
  $("#booking-resend").addEventListener("click", async () => {
    const email = $("#booking-create [name=email]").value.trim().toLowerCase();
    try {
      const result = await api("/auth/renvoyer-code", { method: "POST", auth: false, body: { email } });
      status(4, result.message || "Une nouvelle demande de code a été traitée.");
    } catch (error) { status(4, error.message, true); }
  });
  $("#booking-login").addEventListener("submit", async event => {
    event.preventDefault();
    try {
      await loginWith(event.currentTarget.elements.email.value.trim().toLowerCase(), event.currentTarget.elements.password.value);
      status(4, "Vous êtes connecté.");
    } catch (error) { status(4, error.message, true); }
  });
  $("#booking-confirm-button").addEventListener("click", async () => {
    const button = $("#booking-confirm-button");
    button.disabled = true;
    try {
      const operation = state.createdReservation ? retryPayment() : createBooking();
      await operation;
    } catch (error) {
      status(4, error?.message || "Impossible de confirmer la réservation.", true);
    } finally {
      button.disabled = false;
    }
  });
  await showAuthState();
}

init().catch(error => status(1, error.message, true));
