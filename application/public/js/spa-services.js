import { api, session, esc } from "./api.js";

const target = document.getElementById("spa-api-services");
const modal = document.getElementById("spa-service-modal");
const closeButton = document.getElementById("spa-modal-close");
const dateInput = document.getElementById("spa-modal-date");
const personsInput = document.getElementById("spa-modal-persons");
const timeSelect = document.getElementById("spa-modal-time");
const summaryEl = document.getElementById("spa-modal-summary");
const reserveButton = document.getElementById("spa-modal-reserve");
const authPrompt = document.getElementById("spa-modal-auth");
const statusEl = document.getElementById("spa-modal-status");
const listSection = document.getElementById("mon-espace");
const listTarget = document.getElementById("spa-my-reservations");
let current = null;
let created = false;
let servicesById = new Map();
let availabilityRequest = 0;

const euro = value => new Intl.NumberFormat("fr-FR", { style: "currency", currency: "EUR" }).format(Number(value));
const statusLabels = { demandee: "En attente", confirmee: "Confirmée", en_cours: "En cours", terminee: "Terminée", annulee: "Annulée" };

function today() {
  const value = new Date();
  value.setMinutes(value.getMinutes() - value.getTimezoneOffset());
  return value.toISOString().slice(0, 10);
}

function updateSummary() {
  if (!current || !dateInput.value || !timeSelect.value) {
    summaryEl.innerHTML = "";
    return;
  }
  const persons = Math.max(1, Math.min(12, Number(personsInput.value) || 1));
  const total = Number(current.prix_unitaire || 0) * persons;
  summaryEl.innerHTML = `<strong>Récapitulatif</strong><br>
    Soin : ${esc(current.libelle || "")}<br>
    Date : ${esc(dateInput.value)} à ${esc(timeSelect.value)}<br>
    Personnes : ${persons}<br>
    Total : ${esc(euro(total))}`;
}

function showAuthPrompt() {
  authPrompt.hidden = false;
  reserveButton.hidden = true;
  statusEl.textContent = "";
}

function hideAuthPrompt() {
  authPrompt.hidden = true;
  reserveButton.hidden = false;
}

async function refreshTimes(preferred = "") {
  const requestId = ++availabilityRequest;
  timeSelect.innerHTML = '<option value="">Recherche des créneaux…</option>';
  summaryEl.innerHTML = "";
  if (!current || !dateInput.value) {
    timeSelect.innerHTML = '<option value="">Choisir un créneau</option>';
    return;
  }
  const persons = Math.max(1, Math.min(12, Number(personsInput.value) || 1));
  try {
    const slots = await api(`/spa/disponibilites?id_service=${Number(current.id_service)}&date=${encodeURIComponent(dateInput.value)}&nb_personnes=${persons}`, { auth: false });
    if (requestId !== availabilityRequest) return;
    const times = (Array.isArray(slots) ? slots : []).map(slot => typeof slot === "string" ? slot : slot.heure).filter(Boolean);
    timeSelect.innerHTML = times.length
      ? '<option value="">Choisir un créneau</option>' + times.map(time => `<option value="${esc(time)}">${esc(time)}</option>`).join("")
      : '<option value="">Aucun créneau disponible à cette date</option>';
    if (preferred && times.includes(preferred)) timeSelect.value = preferred;
    updateSummary();
  } catch (error) {
    if (requestId !== availabilityRequest) return;
    timeSelect.innerHTML = `<option value="">${esc(error.message || "Créneaux indisponibles")}</option>`;
    statusEl.textContent = error.message || "Impossible de charger les créneaux.";
  }
}

function openService(service) {
  current = service;
  created = false;
  hideAuthPrompt();
  reserveButton.disabled = false;
  reserveButton.textContent = "Réserver";
  document.getElementById("spa-modal-image").src = service.image_url || "";
  document.getElementById("spa-modal-image").alt = service.libelle || "Service spa";
  document.getElementById("spa-modal-name").textContent = service.libelle || "";
  document.getElementById("spa-modal-description").textContent = service.description || "Découvrez ce soin proposé par Maison Aurel.";
  const duration = service.duree_minutes ? `${service.duree_minutes} min` : "Durée à confirmer";
  document.getElementById("spa-modal-facts").textContent = `${duration} · ${euro(service.prix_unitaire)} par personne`;
  dateInput.min = today();
  dateInput.value = "";
  personsInput.value = "1";
  timeSelect.innerHTML = '<option value="">Choisir un créneau</option>';
  summaryEl.innerHTML = "";
  statusEl.textContent = "";
  if (!session.get()?.token) showAuthPrompt();
  if (!modal.open) modal.showModal();
}

function closeModal() {
  if (modal.open) modal.close();
}

dateInput.addEventListener("change", () => refreshTimes());
personsInput.addEventListener("change", () => refreshTimes(timeSelect.value));
timeSelect.addEventListener("change", updateSummary);
closeButton.addEventListener("click", closeModal);
modal.addEventListener("click", event => { if (event.target === modal) closeModal(); });

reserveButton.addEventListener("click", async () => {
  if (!current || reserveButton.disabled || created) return;
  if (!session.get()?.token) {
    showAuthPrompt();
    return;
  }
  if (!dateInput.value || !timeSelect.value) {
    statusEl.textContent = "Choisissez une date et un créneau.";
    return;
  }
  updateSummary();
  reserveButton.disabled = true;
  reserveButton.textContent = "Envoi en cours…";
  statusEl.textContent = "Envoi en cours…";
  try {
    const result = await api("/spa/reservations", {
      method: "POST",
      body: {
        id_service: Number(current.id_service),
        date: dateInput.value,
        heure: timeSelect.value,
        nb_personnes: Math.max(1, Math.min(12, Number(personsInput.value) || 1))
      }
    });
    if (!result || result.id_reservation_spa == null) throw new Error("La réservation n'a pas été enregistrée.");
    created = true;
    statusEl.textContent = "Demande confirmée";
    reserveButton.textContent = "Demande confirmée";
    await loadMyReservations();
  } catch (error) {
    statusEl.textContent = error?.message || "Impossible d'enregistrer votre réservation spa.";
    reserveButton.disabled = false;
    reserveButton.textContent = "Réserver";
  }
});

async function loadMyReservations() {
  if (!listTarget || !listSection) return;
  if (!session.get()?.token) {
    listSection.hidden = true;
    return;
  }
  listSection.hidden = false;
  try {
    const rows = await api("/spa/reservations");
    if (!rows.length) {
      listTarget.innerHTML = '<p class="meta">Aucune réservation spa pour le moment.</p>';
      return;
    }
    listTarget.innerHTML = `<div class="tbl"><table><thead><tr><th>Date</th><th>Soin</th><th>Personnes</th><th>Total</th><th>Statut</th></tr></thead><tbody>${rows.map(row => {
      const date = String(row.date_heure || "").replace("T", " ").slice(0, 16);
      const total = Number(row.montant_brut || 0) - Number(row.montant_remise || 0);
      return `<tr><td>${esc(date)}</td><td>${esc(row.service || row.libelle || "")}</td><td>${Number(row.nb_personnes) || 0}</td><td>${esc(euro(total))}</td><td>${esc(statusLabels[row.statut] || row.statut)}</td></tr>`;
    }).join("")}</tbody></table></div>`;
  } catch (error) {
    listTarget.innerHTML = `<p class="status error" role="alert">Impossible de charger vos réservations spa : ${esc(error.message)}</p>`;
  }
}

async function load() {
  try {
    const rows = await api("/spa/catalogue", { auth: false });
    if (!Array.isArray(rows) || !rows.length) {
      target.textContent = "Aucun service spa publié.";
      return;
    }
    target.className = "";
    servicesById = new Map(rows.map(row => [String(row.id_service), row]));
    const order = [13, 3, 19, 4, 12, 16, 17, 18];
    const labels = { 13: "Soin du visage", 3: "Soin du corps", 19: "Rituels en duo", 4: "Accès spa", 12: "Accès spa illimité", 16: "Hammam et sauna", 17: "Piscine", 18: "Sports Club" };
    const services = order.map(id => servicesById.get(String(id))).filter(Boolean);
    const shown = services.length ? services : rows;
    target.innerHTML = `<div class="spa-api-grid">${shown.map(service => {
      const id = Number(service.id_service);
      const category = service.categorie || "Autres prestations";
      const duration = service.duree_minutes ? `${service.duree_minutes} min` : "Durée à confirmer";
      const price = service.prix_unitaire == null ? "Tarif à confirmer" : euro(service.prix_unitaire);
      return `<article class="spa-api-card" role="button" tabindex="0" data-service="${service.id_service}">
        <img src="${esc(service.image_url)}" alt="${esc(labels[id] || service.libelle)}" loading="lazy">
        <div class="spa-api-copy"><span class="spa-api-category">${esc(category)}</span><h3>${esc(labels[id] || service.libelle)}</h3><p>${esc(service.description || "Découvrez ce soin proposé par Maison Aurel.")}</p><p>${esc(duration)} · ${esc(price)}</p></div>
      </article>`;
    }).join("")}</div>`;
    target.querySelectorAll("[data-service]").forEach(card => {
      const open = () => openService(servicesById.get(card.dataset.service));
      card.addEventListener("click", open);
      card.addEventListener("keydown", event => { if (event.key === "Enter" || event.key === " ") { event.preventDefault(); open(); } });
    });
    await loadMyReservations();
  } catch (error) {
    target.className = "spa-api-status";
    target.textContent = "Impossible de charger la carte des soins.";
    console.error(error);
  }
}

load();
