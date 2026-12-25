import { api, session, me, esc, eur2 } from "./api.js";

const $ = selector => document.querySelector(selector);
const status = (message, error = false) => {
  const box = $("#spa-booking-status");
  box.textContent = message;
  box.className = `status booking-status ${error ? "err" : "on"}`;
};

async function init() {
  if (!session.get()?.token) {
    location.replace("login.html?next=" + encodeURIComponent(location.pathname.split("/").pop() + location.search));
    return;
  }
  const user = await me();
  if (!user || user.role !== "client") {
    location.replace("account.html");
    return;
  }
  const serviceId = Number(new URLSearchParams(location.search).get("service"));
  if (!Number.isInteger(serviceId)) throw new Error("Soin spa introuvable.");
  const [services, stays] = await Promise.all([
    api("/spa/catalogue", { auth: false }), api("/sejours")
  ]);
  const service = services.find(item => Number(item.id_service) === serviceId);
  if (!service) throw new Error("Soin spa introuvable.");
  $("#spa-booking-service").textContent = service.prix_unitaire == null
    ? `${service.libelle} · tarif à confirmer`
    : `${service.libelle} · ${eur2(service.prix_unitaire)} par personne`;
  if (!service.reservable) {
    $("#spa-booking-form").hidden = true;
    status("La réservation en ligne est désactivée : les paramètres de cette prestation doivent d’abord être validés par l’hôtel.", true);
    return;
  }
  const active = stays.filter(item => item.date_checkout == null);
  const staySelect = $("#spa-booking-form [name=stay]");
  staySelect.innerHTML = active.length
    ? active.map(item => `<option value="${item.num_sejour}">Séjour n° ${item.num_sejour} · chambre ${item.num_chambre || "à attribuer"}</option>`).join("")
    : `<option value="">Aucun séjour en cours</option>`;
  staySelect.disabled = active.length === 0;
  $("#spa-booking-form button[type=submit]").disabled = active.length === 0;
  const today = new Date().toISOString().slice(0, 10);
  const dateInput = $("#spa-booking-form [name=date]");
  const personsInput = $("#spa-booking-form [name=persons]");
  const timeSelect = $("#spa-booking-form [name=heure]");
  dateInput.min = today;
  const loadSlots = async () => {
    timeSelect.disabled = true;
    if (!dateInput.value) {
      timeSelect.innerHTML = `<option value="">Choisissez d’abord une date</option>`;
      return;
    }
    timeSelect.innerHTML = `<option value="">Recherche des créneaux…</option>`;
    try {
      const slots = await api(`/spa/disponibilites?id_service=${serviceId}&date=${encodeURIComponent(dateInput.value)}&nb_personnes=${Number(personsInput.value)}`, { auth: false });
      timeSelect.innerHTML = slots.length
        ? `<option value="">Choisir un créneau</option>${slots.map(slot => `<option value="${esc(slot.heure)}">${esc(slot.heure)}</option>`).join("")}`
        : `<option value="">Aucun créneau disponible à cette date</option>`;
      timeSelect.disabled = slots.length === 0;
      status("");
    } catch (error) {
      timeSelect.innerHTML = `<option value="">${esc(error.message)}</option>`;
      status(error.message, true);
    }
  };
  dateInput.addEventListener("change", loadSlots);
  personsInput.addEventListener("change", loadSlots);
  $("#spa-booking-form").addEventListener("submit", async event => {
    event.preventDefault();
    const form = event.currentTarget;
    const button = form.querySelector("button[type=submit]");
    button.disabled = true;
    try {
      const result = await api("/spa/reservations", {
        method: "POST",
        body: {
          num_sejour: Number(form.elements.stay.value),
          id_service: serviceId,
          date: form.elements.date.value,
          heure: form.elements.heure.value,
          nb_personnes: Number(form.elements.persons.value)
        }
      });
      status(`Demande enregistrée pour le ${esc(form.elements.date.value)} à ${esc(form.elements.heure.value)}.`);
      setTimeout(() => { location.href = "spa.html#mon-espace"; }, 800);
    } catch (error) {
      status(error.message, true);
      button.disabled = false;
    }
  });
}

init().catch(error => status(error.message, true));
