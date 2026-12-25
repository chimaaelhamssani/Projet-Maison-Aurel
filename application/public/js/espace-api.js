// Espace client MAISON AUREL branché sur le backend Spring Boot / PostgreSQL.
// Pages : inscription, vérification OTP, connexion, mot de passe oublié, réinitialisation, espace client.
import { GUIDES, COUNTRIES } from "./data.js";
import { PAGE_OF, NAV, META, HELP_TOPICS } from "./espace-content.js";
import { api, session, me, logout, fullName, esc, eur2, fmtDate, homeOf, roomId } from "./api.js";
import { bindSelectSearch } from "./select-search.js";

const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const page = document.body.dataset.page;
const say = (el, msg, err) => { if (el) { el.textContent = msg; el.className = "status on" + (err ? " err" : ""); } };
const Q = new URLSearchParams(location.search);
function bookingOfferUrl(code, form = null) {
  const params = new URLSearchParams();
  for (const name of ["arrival", "departure", "adults", "children", "room", "categorie", "arrivee", "depart", "adultes", "enfants"])
    if (Q.has(name)) params.set(name, Q.get(name));
  if (form) {
    for (const name of ["arrival", "departure", "adults", "children"]) {
      const value = form.elements.namedItem(name)?.value;
      if (value) params.set(name, value);
    }
    const categoryId = form.elements.namedItem("category")?.value;
    const category = S.cats.find(item => String(item.id_categorie) === String(categoryId));
    if (category) params.set("room", roomId(category));
  }
  params.set("code", code);
  return `offre.html?${params}`;
}
const searchKey = value => String(value || "").normalize("NFD")
  .replace(/[\u0300-\u036f]/g, "").toLocaleLowerCase("fr");
addEventListener("error", e => { const t = e.target; if (t && t.tagName === "IMG" && !t.dataset.fb) { t.dataset.fb = "1"; t.src = "images/salon-maison.jpg"; } }, true);
const safeNext = () => { const n = Q.get("next") || ""; return /^[a-z0-9_.\-]+\.html(\?[a-z0-9_=&%.\-]*)?$/i.test(n) ? n : ""; };
const emailOk = v => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v);
const nights = (a, d) => Math.round((new Date(String(d).slice(0, 10)) - new Date(String(a).slice(0, 10))) / 864e5);
const luhnOk = value => {
  const number = value.replace(/[ -]/g, "");
  if (!/^\d{12,19}$/.test(number)) return false;
  let sum = 0, doubleDigit = false;
  for (let i = number.length - 1; i >= 0; i--) {
    let digit = Number(number[i]);
    if (doubleDigit) { digit *= 2; if (digit > 9) digit -= 9; }
    sum += digit;
    doubleDigit = !doubleDigit;
  }
  return sum % 10 === 0;
};

/* ───────────── pages d'authentification ───────────── */
function signup() {
  const f = $("#sf"), st = $("#status"), s1 = $("#s1"), s2 = $("#s2");
  f.country.innerHTML = `<option value="">Choisir…</option>` + COUNTRIES.map(c => `<option>${esc(c)}</option>`).join("");
  const step = n => { s1.hidden = n !== 1; s2.hidden = n !== 2; $$(".steps li").forEach((li, i) => i === n - 1 ? li.setAttribute("aria-current", "step") : li.removeAttribute("aria-current")); st.className = "status"; };
  $("#next").onclick = () => {
    if (!emailOk(f.email.value.trim())) return say(st, "Adresse e-mail invalide.", true);
    if (f.password.value.length < 8 || !/\d/.test(f.password.value)) return say(st, "Mot de passe : 8 caractères minimum, avec au moins un chiffre.", true);
    if (f.password.value !== f.password2.value) return say(st, "Les deux mots de passe ne sont pas identiques.", true);
    step(2);
  };
  $("#back").onclick = () => step(1);
  f.onsubmit = async e => {
    e.preventDefault();
    if (s2.hidden) return $("#next").click();
    if (!f.first.value.trim() || !f.last.value.trim() || !f.country.value || !f.phone.value.trim()) return say(st, "Merci de remplir prénom, nom, pays et téléphone.", true);
    if (!f.cgu.checked) return say(st, "Merci d'accepter les conditions générales.", true);
    const btn = $("#go"); btn.disabled = true;
    try {
      const email = f.email.value.trim().toLowerCase();
      await api("/auth/inscription", { method: "POST", auth: false, body: { email, mot_de_passe: f.password.value, nom: f.last.value.trim(), prenom: f.first.value.trim(), telephone: f.phone.value.trim(), pays: f.country.value } });
      const next = safeNext();
      location.href = "verify.html?email=" + encodeURIComponent(email)
        + (next ? "&next=" + encodeURIComponent(next) : "");
    } catch (err) { say(st, err.message, true); }
    finally { btn.disabled = false; }
  };
}

function verify() {
  const email = (Q.get("email") || "").toLowerCase(), f = $("#vf"), st = $("#status");
  $("#mail").textContent = email || "votre adresse";
  $("#delivery-note").textContent = "Un code est envoyé à cette adresse. Vérifiez aussi vos courriers indésirables.";
  if (!email) say(st, "Adresse manquante : recommencez l'inscription.", true);
  f.onsubmit = async e => {
    e.preventDefault();
    try {
      await api("/auth/verifier", { method: "POST", auth: false, body: { email, code: f.code.value.trim() } });
      say(st, "E-mail vérifié. Vous pouvez vous connecter.");
      const next = safeNext();
      setTimeout(() => {
        location.href = "login.html?email=" + encodeURIComponent(email)
          + (next ? "&next=" + encodeURIComponent(next) : "");
      }, 900);
    } catch (err) { say(st, err.message, true); }
  };
  $("#resend").onclick = async event => {
    const resendBtn = event.currentTarget;
    resendBtn.disabled = true;
    try {
      const result = await api("/auth/renvoyer-code", { method: "POST", auth: false, body: { email } });
      say(st, result.message || "La demande de code a été traitée.");
    } catch (err) { say(st, err.message, true); }
    finally { resendBtn.disabled = false; }
  };
}

function login() {
  const f = $("#lf"), st = $("#status");
  if (Q.get("email")) f.email.value = Q.get("email");
  f.onsubmit = async e => {
    e.preventDefault();
    const email = f.email.value.trim().toLowerCase();
    if (!emailOk(email) || !f.password.value) return say(st, "Indiquez votre e-mail et votre mot de passe.", true);
    try {
      const r = await api("/auth/connexion", { method: "POST", auth: false, body: { email, mot_de_passe: f.password.value } });
      session.set({ token: r.token, role: r.role });
      location.href = safeNext() || homeOf(r.role);
    } catch (err) {
      if (err.status === 403) { st.innerHTML = `${esc(err.message)} <a href="verify.html?email=${encodeURIComponent(email)}">Saisir mon code de vérification</a>`; st.className = "status on err"; }
      else say(st, err.message, true);
    }
  };
}

function forgot() {
  const f = $("#ff"), st = $("#status");
  const suggestedEmail = Q.get("email") || "";
  if (emailOk(suggestedEmail)) f.email.value = suggestedEmail;
  f.onsubmit = async e => {
    e.preventDefault();
    const email = f.email.value.trim().toLowerCase();
    if (!emailOk(email)) return say(st, "Adresse e-mail invalide.", true);
    try {
      await api("/auth/mot-de-passe-oublie", { method: "POST", auth: false, body: { email } });
      location.href = "reset.html?email=" + encodeURIComponent(email);
    } catch (err) { say(st, err.message, true); }
  };
}

function reset() {
  const email = (Q.get("email") || "").toLowerCase();
  const f = $("#reset-form");
  const st = $("#status");
  if (!f) { console.error("[reset] formulaire #reset-form introuvable"); return; }
  $("#reset-email").textContent = email || "votre adresse";
  $("#reset-delivery-note").textContent = "Si cette adresse est associée à un compte, un code est envoyé par e-mail. Vérifiez aussi vos courriers indésirables.";

  const stepVerify = $("#step-verify");
  const stepPassword = $("#step-password");
  const verifyBtn = $("#verify-code");
  const resendBtn = $("#resend-code");
  const submitBtn = $("#reset-submit");

  let resetToken = null;
  let otpVerified = false;

  verifyBtn.onclick = async () => {
    if (verifyBtn.disabled) return;
    verifyBtn.disabled = true;
    try {
      const codeEl = f.elements["code"];
      if (!codeEl) throw new Error("Champ code introuvable.");
      const code = codeEl.value.trim();
      if (!code) return say(st, "Veuillez saisir le code de verification.", true);
      const data = await api("/auth/verifier-reset", { method: "POST", auth: false, body: { email, code } });
      resetToken = data.token;
      otpVerified = true;
      stepVerify.hidden = true;
      stepPassword.hidden = false;
      say(st, "Code vérifié. Saisissez votre nouveau mot de passe.");
    } catch (err) { say(st, err.message, true); }
    finally { verifyBtn.disabled = false; }
  };

  resendBtn.onclick = async () => {
    resendBtn.disabled = true;
    try {
      const result = await api("/auth/mot-de-passe-oublie", { method: "POST", auth: false, body: { email } });
      say(st, result.message || "La demande de code a été traitée.");
    } catch (err) { say(st, err.message, true); }
    finally { resendBtn.disabled = false; }
  };

  submitBtn.onclick = async () => {
    if (submitBtn.disabled) return;
    if (!otpVerified) { say(st, "Veuillez d'abord vérifier le code de vérification.", true); return; }
    submitBtn.disabled = true;
    try {
      const passEl = f.elements["password"];
      const pass2El = f.elements["password2"];
      const codeEl = f.elements["code"];
      if (!passEl || !pass2El || !codeEl) throw new Error("Champs du formulaire introuvables.");
      const pass = passEl.value;
      const pass2 = pass2El.value;
      const code = codeEl.value.trim();
      if (pass.length < 8 || !/\d/.test(pass)) return say(st, "Mot de passe : 8 caractères minimum, avec au moins un chiffre.", true);
      if (pass !== pass2) return say(st, "Les deux mots de passe ne sont pas identiques.", true);
      await api("/auth/reinitialiser", { method: "POST", auth: false, body: { email, code, mot_de_passe: pass, reset_token: resetToken } });
      f.hidden = true;
      const success = $("#reset-success");
      if (success) success.hidden = false;
      say(st, "Mot de passe modifié. Vous pouvez vous connecter.");
    } catch (err) { say(st, err.message, true); }
    finally { submitBtn.disabled = false; }
  };
}

/* ───────────── espace client ───────────── */
const STATUT = { en_attente: "En attente", confirmee: "Confirmée", en_cours: "En cours", terminee: "Terminée", annulee: "Annulée" };
const COMPLAINT_CATEGORIES = [
  ["chambre", "Chambre et équipements"],
  ["proprete", "Propreté et housekeeping"],
  ["reception", "Réception et accueil"],
  ["restaurant", "Restaurant et restauration"],
  ["spa", "Spa et bien-être"],
  ["blanchisserie", "Blanchisserie"],
  ["facturation", "Facturation et paiement"],
  ["reservation", "Réservation"],
  ["maintenance", "Maintenance"],
  ["personnel", "Service du personnel"],
  ["autre", "Autre"]
];
const COMPLAINT_CATEGORY = Object.fromEntries(COMPLAINT_CATEGORIES);
const COMPLAINT_STATUS = { ouverte: "Reçue", en_cours: "En cours de traitement", resolue: "Résolue" };
const OFFER_EDITORIAL = {
  FIDELITE_500: {
    titre: "Une attention au bar",
    description: "Commencez la soirée par une pause au bar de la maison, avec une attention réservée à nos membres.",
    inclus: "Une attention offerte au bar."
  },
  FIDELITE_1200: {
    titre: "Parenthèse au spa",
    description: "Accordez-vous un moment de calme après une journée dans Paris, avec un avantage sur un soin.",
    inclus: "8 % sur un soin."
  },
  FIDELITE_2500: {
    titre: "Séjour prolongé",
    description: "Restez un peu plus et profitez du quartier à votre rythme.",
    inclus: "12 % sur votre prochain séjour."
  },
  FIDELITE_4000: {
    titre: "Privilège Suite",
    description: "Offrez-vous plus d'espace et de confort dans l'une de nos suites.",
    inclus: "15 % sur les suites."
  },
  LINGE5: {
    titre: "Blanchisserie express offerte",
    description: "Voyagez léger pendant les longs séjours, nous prenons soin de votre linge.",
    inclus: "Blanchisserie express de cinq pièces."
  },
  WEEKEND27: {
    titre: "Douceur de Week-end",
    description: "Deux nuits pour ralentir, flâner et redécouvrir Paris.",
    inclus: "8 % sur le tarif."
  },
  NOEL26: {
    titre: "Les marchés de Noël",
    description: "Après les lumières et les marchés d'hiver, retrouvez la chaleur de la maison.",
    inclus: "Chocolat chaud et départ tardif."
  },
  LONGSEJ27: {
    titre: "Long Séjour Aurel",
    description: "Installez-vous et vivez Paris sans vous presser.",
    inclus: "18 % sur le séjour."
  },
  BIENETRE27: {
    titre: "Pause Bien-Être",
    description: "Prenez le temps de souffler avec un séjour placé sous le signe du repos.",
    inclus: "10 % sur les nuitées."
  },
  SUITE27: {
    titre: "Privilège Suite",
    description: "Profitez pleinement de votre suite pendant plusieurs jours.",
    inclus: "15 % sur le séjour."
  },
  RENAISSANCE: {
    titre: "Rituel Renaissance",
    description: "Deux nuits ou plus pour vous ressourcer et retrouver votre énergie.",
    inclus: "15 % de remise."
  },
  GOURMAND27: {
    titre: "Saison Gourmande",
    description: "Un séjour qui laisse toute sa place au plaisir de la table.",
    inclus: "12 % de remise."
  }
};
const OFFER_TYPE_LABELS = {
  chambre: "Séjour",
  spa: "Spa",
  restaurant_bar: "Restaurant & bar",
  blanchisserie: "Blanchisserie"
};
const offerPresentation = offer => {
  const editorial = OFFER_EDITORIAL[String(offer.code_offre || "").toUpperCase()];
  const [description, included] = String(offer.description || "").split(/\s*\|\s*/, 2);
  return {
    ...offer,
    titre: editorial?.titre || offer.titre,
    description: editorial?.description || description.trim(),
    inclus: editorial?.inclus || included?.trim() || "",
    type_offre: offer.type_offre || "chambre"
  };
};
const S = { user: null, res: [], stays: [], inv: [], payments: [], fid: null, config: null, faq: [], cats: [], services: [], reviews: [], complaints: [], offers: [], loyaltyOffers: [], activeOffers: [], currentOffer: null, notifications: [], clientOptions: [], serviceRequests: [], spaReservations: [], restaurantReservations: [], laundryOrders: [], consumptions: [], feedbackErrors: {} };
const catOf = id => S.cats.find(c => c.id_categorie === id) || {};
const chip = r => `<span class="chip">${STATUT[r.statut] || esc(r.statut)}</span>`;
const hero = (id, ttl) => { const m = META[id]; return m ? `<header class="esp-hero"><img src="${m.image}" alt="" onerror="this.onerror=null;this.src='images/salon-maison.jpg'"><div><h1>${ttl || m.title}</h1><p>${esc(m.lead)}</p></div></header>` : ""; };
const emptyBox = (t, href, label) => `<div class="empty"><p>${t}</p>${href ? `<a class="obtn" href="${href}">${label}</a>` : ""}</div>`;
const tile = (img, title, href, badge) => `<article class="offer"><img src="${img}" alt="" loading="lazy">${badge ? `<span class="badge">${esc(badge)}</span>` : ""}<div class="offer-t"><h3>${esc(title)}</h3></div><a class="go" href="${href}" aria-label="${esc(title)}"><i class="sym" aria-hidden="true"></i></a></article>`;
function printInvoice(invoice) {
  const popup = window.open("", "_blank");
  if (!popup) throw new Error("Autorisez les fenêtres contextuelles pour imprimer la facture.");
  const stay = S.stays.find(item => String(item.num_sejour) === String(invoice.num_sejour));
  const hotel = [S.config?.nom, S.config?.adresse, S.config?.ville, S.config?.telephone, S.config?.email]
    .filter(Boolean).map(esc).join("<br>");
  popup.document.write(`<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Facture ${esc(invoice.num_facture)}</title>
<style>body{font:16px Arial,sans-serif;max-width:760px;margin:3rem auto;color:#222}header{border-bottom:1px solid #bbb;padding-bottom:1rem}table{width:100%;border-collapse:collapse;margin-top:2rem}th,td{padding:.75rem;border-bottom:1px solid #ddd;text-align:left}td:last-child,th:last-child{text-align:right}.total{font-size:1.2rem;font-weight:bold}@media print{body{margin:0}}</style></head>
<body><header><h1>${esc(S.config?.nom || "Facture")}</h1><p>${hotel || "Coordonnées de l'hôtel non renseignées."}</p></header>
<h2>Facture n° ${esc(invoice.num_facture)}</h2><p>Émise le ${esc(fmtDate(invoice.date_emission))}</p>
<p>Séjour n° ${esc(invoice.num_sejour)}${stay ? ` · réservation n° ${esc(stay.num_reservation)}` : ""}</p>
<table><thead><tr><th>Libellé</th><th>Montant</th></tr></thead><tbody>
<tr><td>Nuitées</td><td>${esc(eur2(invoice.montant_nuitees))}</td></tr>
<tr><td>Services</td><td>${esc(eur2(invoice.montant_services))}</td></tr>
<tr><td>TVA</td><td>${esc(eur2(invoice.montant_tva))}</td></tr>
<tr><td>Taxe de séjour</td><td>${esc(eur2(invoice.montant_taxe_sejour))}</td></tr>
<tr class="total"><td>Total TTC</td><td>${esc(eur2(invoice.total_ttc))}</td></tr>
</tbody></table><button type="button" onclick="window.print()">Imprimer / enregistrer en PDF</button></body></html>`);
  popup.document.close();
  popup.focus();
}
function printReservation(reservation) {
  const popup = window.open("", "_blank");
  if (!popup) throw new Error("Autorisez les fenêtres contextuelles pour imprimer la confirmation.");
  const category = catOf(reservation.id_categorie);
  const hotel = [S.config?.nom, S.config?.adresse, S.config?.ville, S.config?.telephone, S.config?.email]
    .filter(Boolean).map(esc).join("<br>");
  const title = reservation.statut === "confirmee" ? "Confirmation de réservation" : "Récapitulatif de réservation";
  popup.document.write(`<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>${title} n° ${esc(reservation.num_reservation)}</title>
<style>body{font:16px Arial,sans-serif;max-width:760px;margin:3rem auto;color:#222}header{border-bottom:1px solid #bbb;padding-bottom:1rem}dl{display:grid;grid-template-columns:1fr 2fr;gap:.6rem 1rem;margin:2rem 0}dt{font-weight:bold}dd{margin:0}button{padding:.7rem 1rem}@media print{body{margin:0}button{display:none}}</style></head>
<body><header><h1>${esc(S.config?.nom || "MAISON AUREL")}</h1><p>${hotel || "Coordonnées de l'hôtel non renseignées."}</p></header>
<h2>${title}</h2><p>Réservation n° ${esc(reservation.num_reservation)}</p>
<dl><dt>Statut</dt><dd>${esc(reservation.statut)}</dd><dt>Hébergement</dt><dd>${esc(category.libelle || "Catégorie non renseignée")}</dd>
<dt>Arrivée</dt><dd>${esc(fmtDate(reservation.date_arrivee))}</dd><dt>Départ</dt><dd>${esc(fmtDate(reservation.date_depart))}</dd>
<dt>Voyageurs</dt><dd>${esc(reservation.nb_adultes)} adulte(s), ${esc(reservation.nb_enfants)} enfant(s)</dd>
<dt>Montant prévu</dt><dd>${esc(eur2(reservation.montant_prevu))}</dd>
${reservation.remarques ? `<dt>Votre demande</dt><dd>${esc(reservation.remarques)}</dd>` : ""}</dl>
<button type="button" onclick="window.print()">Imprimer / enregistrer en PDF</button></body></html>`);
  popup.document.close();
  popup.focus();
}
function addReservationToCalendar(reservation) {
  const icsEscape = value => String(value ?? "").replace(/\\/g, "\\\\").replace(/;/g, "\\;")
    .replace(/,/g, "\\,").replace(/\r?\n/g, "\\n");
  const date = value => String(value || "").slice(0, 10).replace(/-/g, "");
  const location = [S.config?.adresse, S.config?.ville].filter(Boolean).join(", ");
  const contents = [
    "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//MAISON AUREL//Reservation//FR",
    "BEGIN:VEVENT", `UID:maison-aurel-${icsEscape(reservation.num_reservation)}@maison-aurel`,
    `DTSTAMP:${new Date().toISOString().replace(/[-:]/g, "").replace(/\.\d{3}/, "")}`,
    `DTSTART;VALUE=DATE:${date(reservation.date_arrivee)}`,
    `DTEND;VALUE=DATE:${date(reservation.date_depart)}`,
    `SUMMARY:${icsEscape(`Séjour MAISON AUREL · réservation n° ${reservation.num_reservation}`)}`,
    `DESCRIPTION:${icsEscape(`Arrivée : ${fmtDate(reservation.date_arrivee)}\\nDépart : ${fmtDate(reservation.date_depart)}`)}`,
    `LOCATION:${icsEscape(location)}`, "END:VEVENT", "END:VCALENDAR"
  ].join("\r\n");
  const url = URL.createObjectURL(new Blob([contents], { type: "text/calendar;charset=utf-8" }));
  const link = document.createElement("a");
  link.href = url;
  link.download = `maison-aurel-reservation-${reservation.num_reservation}.ics`;
  document.body.append(link);
  link.click();
  link.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

async function loadAll() {
  const result = (p, options) => api(p, options).then(data => ({ data, error: null }))
    .catch(error => ({ data: [], error: error.message }));
  const offerKey = document.body.dataset.panel === "offre" ? (Q.get("code") || Q.get("id") || "").trim() : "";
  const [res, stays, inv, payments, fid, cats, services, reviews, complaints, options, serviceRequests, spaReservations, restaurantReservations, laundryOrders, config, offers, loyaltyOffers, activeOffers, notifications, faq, offerDetail] = await Promise.all([
    result("/reservations"), result("/sejours"), result("/factures"), result("/paiements"),
    result("/stats/fidelite"), result("/categories", { auth: false }), result("/services", { auth: false }),
    result("/avis"), result("/reclamations"), result("/client/options"),
    result("/service-requests"), result("/spa/reservations"), result("/restaurant/reservations"), result("/laundry/orders"), result("/configuration", { auth: false }),
    result("/offres", { auth: false }), result("/client/offres-fidelite"), result("/client/offres-actives"), result("/notifications"),
    result("/faq", { auth: false }),
    offerKey ? result("/client/offres/" + encodeURIComponent(offerKey)) : Promise.resolve({ data: null, error: null })
  ]);
  Object.assign(S, {
    res: res.data, stays: stays.data, inv: inv.data, payments: payments.data, fid: fid.data?.[0] || null,
    config: config.data, offers: offers.data, loyaltyOffers: loyaltyOffers.data, activeOffers: activeOffers.data,
    cats: cats.data, services: services.data, reviews: reviews.data, complaints: complaints.data,
    clientOptions: options.data, serviceRequests: serviceRequests.data,
    spaReservations: spaReservations.data, restaurantReservations: restaurantReservations.data, laundryOrders: laundryOrders.data,
    notifications: notifications.data, faq: faq.data,
    currentOffer: offerKey && offerDetail.data && !Array.isArray(offerDetail.data) ? offerDetail.data : null,
    feedbackErrors: {
      reservations: res.error, stays: stays.error, invoices: inv.error, reviews: reviews.error,
      complaints: complaints.error, offers: offers.error, loyaltyOffers: loyaltyOffers.error, payments: payments.error,
      loyalty: fid.error, categories: cats.error, services: services.error, configuration: config.error,
      options: options.error, serviceRequests: serviceRequests.error, spaReservations: spaReservations.error,
      restaurantReservations: restaurantReservations.error, laundry: laundryOrders.error, activeOffers: activeOffers.error,
      notifications: notifications.error, faq: faq.error, offerDetail: offerDetail.error
    }
  });
  const consumptionStays = [...stays.data].sort((a, b) => String(b.date_checkin || "").localeCompare(String(a.date_checkin || ""))).slice(0, 5);
  const consumptions = await Promise.all(consumptionStays.map(async stay => {
    const charges = await result("/consommations/" + stay.num_sejour);
    return (charges.data || []).map(charge => ({ ...charge, num_sejour: stay.num_sejour }));
  }));
  S.consumptions = consumptions.flat().sort((a, b) => String(b.date_heure || b.reference || "").localeCompare(String(a.date_heure || a.reference || ""))).slice(0, 8);
}
const stayOf = r => S.stays.find(s => s.num_reservation === r.num_reservation);
const invoiceOf = r => { const s = stayOf(r); return s && S.inv.find(f => f.num_sejour === s.num_sejour); };
const current = () => S.res.find(r => r.statut === "en_cours");

const stayCard = r => { const c = catOf(r.id_categorie), img = c.image || "images/room1.jpg", n = nights(r.date_arrivee, r.date_depart);
  return `<article class="stay"><img src="${esc(img)}" alt="" loading="lazy"><div><h3>${esc(c.libelle || "Chambre")}</h3>${chip(r)}
<p class="meta">${fmtDate(r.date_arrivee)} → ${fmtDate(r.date_depart)} · ${n} nuit${n > 1 ? "s" : ""} · ${r.nb_adultes + r.nb_enfants} pers. · réservation n° ${r.num_reservation}</p><p class="meta">Montant prévu : ${eur2(r.montant_prevu)}${r.code_offre ? ` · Offre utilisée : ${esc(r.code_offre)}` : ""}</p></div>
<div class="stay-act"><button class="obtn" data-open="${r.num_reservation}" type="button">Ouvrir le dossier</button></div></article>`; };
const BOOKING_STATUT = { demandee: "Demandée", confirmee: "Confirmée", en_cours: "En cours", terminee: "Terminée", annulee: "Annulée" };
const bookingStatus = value => esc(BOOKING_STATUT[value] || value);
const bookingCode = (prefix, id) => `${prefix}-${String(id).padStart(5, "0")}`;
const splitBookingDateTime = value => {
  const [date, time = ""] = String(value || "").replace("T", " ").split(" ");
  return { date, time: time.slice(0, 5) };
};
const restaurantBookingsTable = () => S.restaurantReservations.length
  ? `<div class="tbl"><table><thead><tr><th>Code</th><th>Date</th><th>Heure</th><th>Lieu</th><th>Personnes</th><th>Statut</th></tr></thead><tbody>${S.restaurantReservations.map(item =>
      `<tr><td>${esc(bookingCode("MA", item.id_reservation_restaurant))}</td><td>${fmtDate(item.date_reservation)}</td><td>${esc(String(item.heure_reservation || "").slice(0, 5))}</td><td>${esc(item.lieu || "—")}</td><td>${esc(item.nb_personnes)}</td><td>${bookingStatus(item.statut)}</td></tr>`
    ).join("")}</tbody></table></div>`
  : S.feedbackErrors.restaurantReservations ? "" : `<p class="meta">Aucune réservation restaurant ou bar.</p>`;
const spaBookingsTable = () => S.spaReservations.length
  ? `<div class="tbl"><table><thead><tr><th>Code</th><th>Soin</th><th>Date</th><th>Heure</th><th>Personnes</th><th>Prix</th><th>Statut</th></tr></thead><tbody>${S.spaReservations.map(item => {
      const { date, time } = splitBookingDateTime(item.date_heure);
      const total = Number(item.montant_brut || 0) - Number(item.montant_remise || 0);
      return `<tr><td>${esc(bookingCode("SPA", item.id_reservation_spa))}</td><td>${esc(item.service)}</td><td>${fmtDate(date)}</td><td>${esc(time)}</td><td>${esc(item.nb_personnes)}</td><td>${eur2(total)}</td><td>${bookingStatus(item.statut)}</td></tr>`;
    }).join("")}</tbody></table></div>`
  : S.feedbackErrors.spaReservations ? "" : `<p class="meta">Aucune réservation spa.</p>`;
const serviceBookingsOverview = () => {
  const errors = [
    S.feedbackErrors.restaurantReservations && `Restaurant & bar : ${esc(S.feedbackErrors.restaurantReservations)}`,
    S.feedbackErrors.spaReservations && `Spa : ${esc(S.feedbackErrors.spaReservations)}`
  ].filter(Boolean);
  return `${errors.length ? `<p class="status error" role="alert">Réservations de service indisponibles — ${errors.join(" · ")}</p>` : ""}
    <div class="service-booking-group"><h3>Restaurant &amp; bar</h3>${restaurantBookingsTable()}</div>
    <div class="service-booking-group"><h3>Spa &amp; bien-être</h3>${spaBookingsTable()}</div>`;
};
const serviceOfferHistory = () => {
  const laundry = S.laundryOrders.map(item => ({
    date: item.date_commande, label: item.reference || "Commande",
    status: item.statut, code: item.code_offre, total: Number(item.montant || 0),
    discount: Number(item.montant_remise || 0), reference: String(item.id_commande),
    cancel: ["demandee", "recue"].includes(item.statut)
      ? `data-laundry-cancel="${esc(item.id_commande)}"` : ""
  }));
  const errors = [
    S.feedbackErrors.spaReservations && `Spa : ${esc(S.feedbackErrors.spaReservations)}`,
    S.feedbackErrors.restaurantReservations && `Restaurant & bar : ${esc(S.feedbackErrors.restaurantReservations)}`,
    S.feedbackErrors.laundry && `Blanchisserie : ${esc(S.feedbackErrors.laundry)}`
  ].filter(Boolean);
  return `${errors.map(error => `<p class="status error" role="alert">Historique indisponible — ${error}</p>`).join("")}
    <h2 class="h2s" style="margin-top:3rem">Réservations restaurant &amp; bar</h2>
    ${restaurantBookingsTable()}
    <h2 class="h2s" style="margin-top:3rem">Réservations spa</h2>
    ${spaBookingsTable()}
    <h2 class="h2s" style="margin-top:3rem">Commandes de blanchisserie</h2>
    ${laundry.length ? `<div class="stays">${laundry.map(item => `<article class="stay"><div><h3>${esc(item.label)}</h3><p class="meta">${fmtDate(item.date)} · ${esc(item.reference)} · ${esc(item.status || "En attente")}</p>${item.code ? `<p class="meta">Code utilisé : <strong>${esc(item.code)}</strong></p>` : ""}<p class="meta">Montant enregistré : ${eur2(item.total)}${item.discount ? ` · remise : ${eur2(item.discount)}` : ""}</p></div>${item.cancel ? `<div class="stay-act"><button class="obtn" type="button" ${item.cancel}>Annuler</button></div>` : ""}</article>`).join("")}</div>`
      : S.feedbackErrors.laundry ? "" : `<p class="meta">Aucune commande de blanchisserie.</p>`}`;
};

const PANELS = {
  apercu() {
    const reservationError = S.feedbackErrors.reservations ? `<p class="status error" role="alert">Impossible de charger vos réservations : ${esc(S.feedbackErrors.reservations)}</p>` : "";
    const upcoming = S.res.filter(r => ["en_attente", "confirmee"].includes(r.statut) && String(r.date_arrivee).slice(0, 10) >= new Date().toISOString().slice(0, 10))
      .sort((a, b) => String(a.date_arrivee).localeCompare(String(b.date_arrivee)));
    const next = upcoming[0] || null;
    const currentStay = S.res.find(r => r.statut === "en_cours") || null;
    const recent = [...S.res].sort((a, b) => String(b.date_arrivee).localeCompare(String(a.date_arrivee))).slice(0, 3);
    const latestInvoice = [...S.inv].sort((a, b) => String(b.date_emission).localeCompare(String(a.date_emission)))[0] || null;
    const nextPayments = next ? S.payments.filter(p => p.num_reservation === next.num_reservation) : [];
    const deposit = nextPayments.filter(p => /acompte|deposit/i.test(String(p.type_paiement || ""))).reduce((sum, p) => sum + Number(p.montant || 0), 0);
    const balance = latestInvoice
      ? (latestInvoice.reste_a_payer != null ? Number(latestInvoice.reste_a_payer) : null)
      : null;
    const accountName = [S.user?.prenom, S.user?.nom].filter(Boolean).join(" ");
    const nextCard = next ? `
      <article class="dashboard-feature dashboard-next">
        <p class="dashboard-kicker">Prochaine réservation</p>
        <h2>${esc(catOf(next.id_categorie).libelle || "Séjour à venir")}</h2>
        <p class="dashboard-dates">${fmtDate(next.date_arrivee)} — ${fmtDate(next.date_depart)}</p>
        <p class="meta">${next.nb_adultes} adulte(s), ${next.nb_enfants} enfant(s) · ${next.nb_chambres || 1} chambre(s)</p>
        <div class="dashboard-actions"><button class="obtn" type="button" data-open="${next.num_reservation}">Voir le dossier</button><a class="obtn" href="reservations.html">Toutes mes réservations</a></div>
      </article>` : `<article class="dashboard-feature dashboard-empty"><p class="dashboard-kicker">Prochaine réservation</p><h2>Aucun séjour à venir</h2><p class="meta">Vous pourrez réserver une chambre lorsque vos dates sont décidées.</p><a class="obtn" href="booking.html">Réserver un séjour</a></article>`;
    const stayCard = currentStay ? `
      <article class="dashboard-card">
        <p class="dashboard-kicker">Séjour en cours</p>
        <h3>${esc(catOf(currentStay.id_categorie).libelle || "Séjour")}</h3>
        <p class="meta">${fmtDate(currentStay.date_arrivee)} — ${fmtDate(currentStay.date_depart)}</p>
        ${currentStay.num_chambre ? `<p class="meta">Chambre attribuée : n° ${esc(currentStay.num_chambre)}</p>` : `<p class="meta">Chambre attribuée à l’arrivée.</p>`}
        <a class="dashboard-text-link" href="sejour.html">Ouvrir mon séjour</a>
      </article>` : `
      <article class="dashboard-card">
        <p class="dashboard-kicker">Séjour en cours</p><h3>Aucun séjour actif</h3>
        <p class="meta">Cette rubrique affichera votre séjour dès qu'il sera en cours.</p>
        <a class="dashboard-text-link" href="reservations.html">Voir mes réservations</a>
      </article>`;
    const paymentCard = `
      <article class="dashboard-card">
        <p class="dashboard-kicker">Paiements</p>
        <dl class="dashboard-facts"><div><dt>Acompte identifié</dt><dd>${deposit ? eur2(deposit) : "—"}</dd></div><div><dt>Solde de la dernière facture</dt><dd>${balance == null ? "—" : eur2(balance)}</dd></div></dl>
        ${S.feedbackErrors.payments ? `<p class="status error" role="alert">Paiements indisponibles.</p>` : ""}
        <a class="dashboard-text-link" href="releve.html">Consulter factures et paiements</a>
      </article>`;
    const consumptionRows = S.consumptions.length ? S.consumptions.slice(0, 5).map(c => `
      <li><span><strong>${esc(c.libelle || "Consommation")}</strong><small>${fmtDate(c.date_heure)} · séjour n° ${esc(c.num_sejour)}</small></span><b>${eur2((Number(c.quantite || 0) * Number(c.prix_applique || 0)))}</b></li>`).join("")
      : `<li class="dashboard-empty-row">Aucune consommation récente disponible.</li>`;
    const recentRows = recent.length ? recent.map(r => `
      <li><span><strong>${esc(catOf(r.id_categorie).libelle || "Réservation")}</strong><small>${fmtDate(r.date_arrivee)} · n° ${esc(r.num_reservation)}</small></span><span class="chip">${esc(STATUT[r.statut] || r.statut)}</span></li>`).join("")
      : `<li class="dashboard-empty-row">Aucune réservation enregistrée.</li>`;
    return `<section class="dashboard">
      <header class="dashboard-welcome"><p class="dashboard-kicker">Espace personnel</p><h1>Bienvenue${accountName ? " " + esc(accountName) : ""}</h1><p>${S.fid?.niveau ? "Statut " + esc(S.fid.niveau) + " · " : ""}${S.fid?.points != null ? Number(S.fid.points).toLocaleString("fr-FR") + " points Reward" : "Vos informations personnelles sont disponibles dans votre profil."}</p></header>
      ${reservationError}
      ${nextCard}
      <div class="dashboard-grid">${stayCard}${paymentCard}
        <article class="dashboard-card dashboard-notifications">
          <p class="dashboard-kicker">Notifications</p>
          ${S.notifications?.length
            ? `<h3>Dernières mises à jour</h3>${S.notifications.slice(0, 3).map(n => `<a class="dashboard-notification" href="${esc(n.lien || "account.html")}"><strong>${esc(n.titre)}</strong><small>${esc(n.message)}</small></a>`).join("")}`
            : `<h3>Aucune notification récente</h3><p class="meta">${S.feedbackErrors.notifications ? "Impossible de charger les notifications." : "Les réservations, paiements et demandes seront affichés ici."}</p>`}
          <a class="dashboard-text-link" href="notifications.html">Toutes les notifications</a>
        </article>
      </div>
      <div class="dashboard-columns">
        <section class="dashboard-section"><div class="dashboard-section-head"><h2>Réservations récentes</h2><a href="reservations.html">Voir tout</a></div><ul class="dashboard-list">${recentRows}</ul></section>
        <section class="dashboard-section"><div class="dashboard-section-head"><h2>Dernières consommations</h2><a href="sejour.html">Voir mon séjour</a></div><ul class="dashboard-list dashboard-consumptions">${consumptionRows}</ul></section>
      </div>
      <section class="dashboard-section dashboard-service-bookings">
        <div class="dashboard-section-head"><h2>Réservations restaurant &amp; spa</h2><a href="reservations.html">Voir mes réservations</a></div>
        ${serviceBookingsOverview()}
      </section>
      <section class="dashboard-quick"><h2>Accès rapides</h2><div>${[
        ["Réserver", "booking.html"], ["Chambres", "chambres-disponibles.html"], ["Restaurant & Bar", "restaurant.html"],
        ["Spa", "spa.html"], ["Blanchisserie", "blanchisserie.html"], ["Profil", "informations.html"]
      ].map(([label, href]) => `<a href="${href}">${esc(label)}<span aria-hidden="true">→</span></a>`).join("")}</div></section>
      <section class="dashboard-offers"><div class="dashboard-section-head"><h2>Les offres de la maison</h2><a href="fidelite.html">Voir toutes les offres</a></div>${S.feedbackErrors.offers ? `<p class="status error" role="alert">Impossible de charger les offres.</p>` : S.offers.length ? `<div class="offers row">${S.offers.slice(0, 3).map(o => tile(o.image || "images/salon-maison.jpg", o.titre, `offre.html?code=${encodeURIComponent(o.code_offre)}`, Number(o.taux_remise) ? `-${Number(o.taux_remise)} %` : "Offre active")).join("")}</div>` : `<p class="meta">Aucune offre active pour le moment.</p>`}</section>
    </section>`;
  },
  sejours() {
    if (S.feedbackErrors.reservations) return `<h1>Vos réservations</h1><p class="status error" role="alert">Impossible de charger vos réservations : ${esc(S.feedbackErrors.reservations)}</p>`;
    const createdId = Number(Q.get("created"));
    const creationNotice = Q.has("created") && Number.isSafeInteger(createdId)
      ? S.res.some(r => String(r.num_reservation) === String(createdId))
        ? `<p class="status on" role="status">Votre réservation n° ${createdId} a été enregistrée et apparaît dans votre compte.</p>`
        : `<p class="status error" role="alert">La réservation n° ${createdId} n'apparaît pas dans la liste rechargée. Vérifiez votre connexion ou contactez la réception avant de réessayer.</p>`
      : "";
    const completed = S.stays.filter(s => s.date_checkout);
    const reviewCards = completed.map(s => {
      const review = S.reviews.find(a => a.num_sejour === s.num_sejour);
      return `<article class="stay"><div><h3>Séjour n° ${s.num_reservation}</h3><p class="meta">Terminé le ${fmtDate(s.date_checkout)}</p>
${review ? `<p aria-label="Note : ${review.note} sur 5">${"★".repeat(review.note)}${"☆".repeat(5 - review.note)}</p><p>${esc(review.commentaire || "")}</p>` :
`<form class="stack wide-form" data-review="${s.num_sejour}"><label>Votre note<select name="note" required><option value="5">5 — Excellent</option><option value="4">4 — Très bien</option><option value="3">3 — Bien</option><option value="2">2 — À améliorer</option><option value="1">1 — Insatisfaisant</option></select></label><label>Votre commentaire<textarea name="commentaire" maxlength="1500"></textarea></label><button class="btn" type="submit">Publier mon avis</button><div class="status" id="review-status-${s.num_sejour}" role="status"></div></form>`}</div></article>`;
    }).join("");
    const reviewError = S.feedbackErrors.reviews ? `<p class="status error" role="alert">Impossible de charger vos avis : ${esc(S.feedbackErrors.reviews)}</p>` : "";
    return `<h1>Vos réservations</h1>${creationNotice}${S.res.length ? `<div class="stays">${S.res.map(stayCard).join("")}</div>` : emptyBox("Vous n'avez pas encore de réservation.", "booking.html", "Réserver un séjour")}${serviceOfferHistory()}
<h2 class="h2s" style="margin-top:3rem">Avis sur vos séjours</h2>${reviewError}${reviewCards || (!reviewError ? `<p class="meta">Après votre départ, vous pourrez laisser un avis sur votre séjour.</p>` : "")}`;
  },
  favoris() {
    const favorites = S.clientOptions.filter(o => o.code_option === "favori");
    const list = favorites.map(o => S.cats.find(c => c.id_categorie === o.id_categorie)).filter(Boolean)
      .map(c => ({ id: roomId(c), catId: c.id_categorie, name: c.libelle, image: c.image, size: c.superficie, capacity: c.capacite }));
    const pillow = S.clientOptions.find(o => o.code_option === "type_oreiller")?.valeur_texte || "Standard";
    const late = S.clientOptions.find(o => o.code_option === "depart_tardif")?.valeur_booleenne;
    const note = S.clientOptions.find(o => o.code_option === "autre")?.valeur_texte || "";
    const error = S.feedbackErrors.options || S.feedbackErrors.categories
      ? `<p class="status error" role="alert">Impossible de charger vos préférences ou les catégories : ${esc(S.feedbackErrors.options || S.feedbackErrors.categories)}</p>` : "";
    return `<h1>Favoris et préférences</h1>${error}${list.length ? `<div class="stays">${list.map(r => `<article class="stay">${r.image ? `<img src="${esc(r.image)}" alt="${esc(r.name)}">` : ""}<div><h3>${esc(r.name)}</h3><p class="meta">${r.size} m² · jusqu'à ${r.capacity} personnes · tarif calculé selon vos dates</p></div><div class="stay-act"><a class="obtn" href="chambres-disponibles.html?categorie=${r.catId}">Voir les disponibilités</a> <button class="obtn" type="button" data-unfav="${r.catId}">Retirer</button></div></article>`).join("")}</div>` : emptyBox("Aucun favori enregistré. Recherchez les chambres et ajoutez vos préférées depuis votre espace client.", "chambres-disponibles.html", "Voir les chambres")}
<h2 class="h2s" style="margin-top:3rem">Mes préférences</h2><form id="pf" class="stack wide-form"><label>Type d'oreiller<select name="oreiller"><option${pillow === "Standard" ? " selected" : ""}>Standard</option><option${pillow === "Ferme" ? " selected" : ""}>Ferme</option><option${pillow === "Mœlleux" ? " selected" : ""}>Mœlleux</option></select></label><label class="chk"><input type="checkbox" name="tard"${late ? " checked" : ""}> Départ tardif si possible</label><label>Autre demande<textarea name="note">${esc(note)}</textarea></label><button class="btn" type="submit">Enregistrer</button><div class="status" id="pst" role="status"></div></form><p class="meta">Préférences enregistrées dans votre compte MAISON AUREL.</p>`;
  },
  fidelite() {
    const L = S.fid;
    const activeOffers = [...new Map((S.activeOffers.length ? S.activeOffers : [...S.loyaltyOffers, ...S.offers])
      .map(item => {
        const offer = offerPresentation(item);
        return [String(offer.code_offre).toLowerCase(), offer];
      })).values()];
    const offerCards = offers => offers.length
      ? `<div class="offers">${offers.map(o => {
        const required = Number(o.points_requis || 0);
        const points = Number(o.points_client ?? L?.points ?? 0);
        const pointsCopy = required
          ? `${required.toLocaleString("fr-FR")} points requis${points < required ? ` · il vous en manque ${(required - points).toLocaleString("fr-FR")}` : ""}`
          : "";
        return `<article class="offer-card"><img src="${esc(o.image || o.image_url || "images/salon-maison.jpg")}" alt="${esc(o.titre)}" loading="lazy"><div class="offer-card-body"><span class="offer-badge">${Number(o.taux_remise) ? `-${Number(o.taux_remise)} %` : "Offre de la maison"}</span><p class="eyebrow">${esc(OFFER_TYPE_LABELS[o.type_offre] || "Offre")}</p><h3>${esc(o.titre)}</h3><p>${esc(o.description)}</p>${o.inclus ? `<p class="offer-included"><strong>Inclus :</strong> ${esc(o.inclus)}</p>` : ""}<p class="offer-code">Code <b>${esc(o.code_offre)}</b></p>${pointsCopy ? `<p class="meta">${esc(pointsCopy)}</p>` : ""}<p class="meta">${fmtDate(o.date_debut)} – ${fmtDate(o.date_fin)} · ${Number(o.nuits_minimum ?? 1)} nuit${Number(o.nuits_minimum ?? 1) > 1 ? "s minimum" : " minimum"}</p><button class="btn offer-action" type="button" data-offer-details="${esc(o.code_offre)}">Découvrir et réserver</button></div></article>`;
      }).join("")}</div>`
      : `<p class="meta">${S.feedbackErrors.activeOffers ? "Les offres n'ont pas pu être confirmées; réessayez plus tard." : "Aucune offre active pour le moment."}</p>`;
    const offersError = S.feedbackErrors.activeOffers;
    const offersSection = `<h2 class="h2s" style="margin-top:3rem">Offres actives</h2>${offersError ? `<p class="status error" role="alert">Certaines offres n'ont pas pu être chargées : ${esc(S.feedbackErrors.activeOffers)}</p>` : ""}${offerCards(activeOffers)}`;
    if (S.feedbackErrors.loyalty || !L) return `<h1>Votre compte de fidélité</h1><p class="status error" role="alert">Impossible d'afficher vos données de fidélité${S.feedbackErrors.loyalty ? ` : ${esc(S.feedbackErrors.loyalty)}` : "."}</p>${offersSection}`;
    const pointsPerEuro = Number(S.config?.points_par_euro);
    const silverThreshold = Number(S.config?.seuil_fidelite_argent);
    const goldThreshold = Number(S.config?.seuil_fidelite_or);
    if (S.feedbackErrors.configuration || !Number.isFinite(pointsPerEuro)
        || !Number.isFinite(silverThreshold) || !Number.isFinite(goldThreshold)
        || silverThreshold < 0 || goldThreshold <= silverThreshold)
      return `<h1>Votre compte de fidélité</h1><p class="status error" role="alert">Impossible de charger les règles de fidélité de l'hôtel${S.feedbackErrors.configuration ? ` : ${esc(S.feedbackErrors.configuration)}` : "."}</p>${offersSection}`;
    const pts = Number(L.points), tiers = [
      { name: "Classique", from: 0 },
      { name: "Argent", from: silverThreshold },
      { name: "Or", from: goldThreshold }
    ];
    const idx = tiers.reduce((i, tier, k) => pts >= tier.from ? k : i, 0), next = tiers[idx + 1];
    const pct = next ? Math.min(100, Math.round(100 * (pts - tiers[idx].from) / (next.from - tiers[idx].from))) : 100;
    return `<h1>Votre compte de fidélité</h1>${S.feedbackErrors.loyalty ? `<p class="status error" role="alert">Impossible de charger votre fidélité : ${esc(S.feedbackErrors.loyalty)}</p>` : ""}<div class="two"><div><h2 class="h2s">Statut ${esc(L.niveau)}</h2><div class="prog"><div class="prog-bar"><i style="width:${pct}%"></i></div>
<p class="meta">${next ? `${next.from - pts} points avant le statut ${next.name}` : "Statut maximum atteint."}</p></div><dl class="pts"><div><dt>Points Reward</dt><dd>${pts.toLocaleString("fr-FR")}</dd></div><div><dt>Séjours facturés</dt><dd>${L.sejours_factures}</dd></div><div><dt>Total dépensé</dt><dd>${eur2(L.total_depense)}</dd></div></dl></div>
<div><h2 class="h2s">Comment ça marche</h2><ul class="quick"><li>${pointsPerEuro.toLocaleString("fr-FR")} points par euro dépensé.</li><li>Argent dès ${silverThreshold.toLocaleString("fr-FR")} points, Or dès ${goldThreshold.toLocaleString("fr-FR")} points.</li><li>Seuls les séjours terminés et facturés comptent.</li></ul></div></div>${offersSection}`;
  },
  notifications() {
    const rows = S.notifications.length ? S.notifications.map(n => `
      <article class="notification-card">
        <div><p class="dashboard-kicker">${esc(n.type_notification)}</p><h3>${esc(n.titre)}</h3><p>${esc(n.message)}</p><p class="meta">${fmtDate(n.date_notification)}</p></div>
        ${n.lien ? `<a class="obtn" href="${esc(n.lien)}">Ouvrir</a>` : ""}
      </article>`).join("")
      : `<div class="empty"><p>Aucune notification pour le moment.</p></div>`;
    return `<h1>Notifications</h1>${S.feedbackErrors.notifications ? `<p class="status error" role="alert">Impossible de charger les notifications : ${esc(S.feedbackErrors.notifications)}</p>` : `<p class="meta">Les dernières confirmations liées à vos réservations, paiements, demandes et commandes.</p><div class="notifications-list">${rows}</div>`}`;
  },
  offre() {
    const code = (Q.get("code") || "").trim();
    const source = S.currentOffer || [...S.activeOffers, ...S.loyaltyOffers, ...S.offers].find(item =>
      String(item.code_offre).toLowerCase() === code.toLowerCase());
    const offer = source ? offerPresentation(source) : null;
    if (!code) return `<h1>Offre introuvable</h1><p class="status on err" role="alert">Choisissez une offre depuis votre compte fidélité.</p><p><a class="obtn" href="fidelite.html">Retour aux offres</a></p>`;
    if (!offer) return `<h1>Offre indisponible</h1><p class="status on err" role="alert">${S.feedbackErrors.offerDetail || S.feedbackErrors.offers || S.feedbackErrors.loyaltyOffers ? `Impossible de charger cette offre : ${esc(S.feedbackErrors.offerDetail || S.feedbackErrors.offers || S.feedbackErrors.loyaltyOffers)}` : "Cette offre n'est plus active ou n'est pas accessible à votre compte."}</p><p><a class="obtn" href="fidelite.html">Retour aux offres</a></p>`;
    const requiredPoints = Number(offer.points_requis || 0);
    const clientPoints = Number(offer.points_client ?? S.fid?.points ?? 0);
    const nightsMinimum = Number(offer.nuits_minimum ?? 1);
    const hasEnoughPoints = clientPoints >= requiredPoints;
    const discount = Number(offer.taux_remise || 0);
    const header = `<h1>Offre de la maison</h1><article class="offer-detail"><img src="${esc(offer.image || offer.image_url || "images/salon-maison.jpg")}" alt="${esc(offer.titre)}"><div class="offer-detail-copy"><p class="eyebrow">${esc(OFFER_TYPE_LABELS[offer.type_offre] || "OFFRE MAISON AUREL")}</p><span class="offer-badge">${discount ? `-${discount} %` : "Avantage fidélité"}</span><h2>${esc(offer.titre)}</h2><p class="offer-code">Code <b>${esc(offer.code_offre)}</b></p><h3>Description</h3><p>${esc(offer.description)}</p>${offer.inclus ? `<h3>Inclus</h3><p>${esc(offer.inclus)}</p>` : ""}<h3>Conditions</h3><ul><li>Valable du ${fmtDate(offer.date_debut)} au ${fmtDate(offer.date_fin)}.</li><li>${nightsMinimum} nuit${nightsMinimum > 1 ? "s minimum" : " minimum"}.</li>${requiredPoints ? `<li>${requiredPoints.toLocaleString("fr-FR")} points requis; votre solde : ${clientPoints.toLocaleString("fr-FR")} points.</li>` : ""}<li>La disponibilité, les dates et l’éligibilité sont revérifiées par le serveur.</li></ul>${!hasEnoughPoints ? `<p class="status on err" role="alert">Il vous manque ${(requiredPoints - clientPoints).toLocaleString("fr-FR")} points pour utiliser cette offre.</p>` : ""}<button class="btn offer-action" type="button" id="offer-scroll-button"${hasEnoughPoints ? "" : " disabled"}>Réserver cette offre</button><button class="obtn offer-action" type="button" id="offer-rooms-button">Voir les chambres disponibles</button></div></article>`;
    if (offer.type_offre === "chambre") return `${header}<section class="offer-reserve" id="offer-form-section"><h2>Choisir votre séjour</h2><p class="meta">Les disponibilités, les conditions de l’offre et les tarifs saisonniers seront vérifiés avant l’enregistrement.</p><form id="offer-reservation-form" class="stack wide-form" data-offer-code="${esc(offer.code_offre)}"><label>Arrivée<input type="date" name="arrival" required></label><label>Départ<input type="date" name="departure" required></label><label>Adultes<input type="number" name="adults" min="1" max="16" value="2" required></label><label>Enfants<input type="number" name="children" min="0" max="4" value="0" required></label><label>Informations complémentaires<textarea name="remarks" maxlength="1000" placeholder="Demandes particulières, heure d’arrivée…"></textarea></label><label>Catégorie disponible<select name="category" required disabled><option value="">Choisissez vos dates puis vérifiez les disponibilités</option></select></label><button class="btn" id="offer-quote-button" type="button"${hasEnoughPoints ? "" : " disabled"}>Vérifier disponibilité et tarifs</button><div id="offer-quote" class="offer-quote" aria-live="polite">Aucun tarif calculé pour le moment.</div><button class="btn" type="submit" disabled>Confirmer la réservation</button><div class="status" id="offer-status" role="status" aria-live="polite"></div></form><p><a class="obtn" href="fidelite.html">Retour aux offres</a></p></section>`;
    const activeStays = S.stays.filter(stay => !stay.date_checkout);
    const stayOptions = activeStays.map(stay =>
      `<option value="${esc(stay.num_sejour)}">Séjour n° ${esc(stay.num_reservation)} · ${fmtDate(stay.date_arrivee)} – ${fmtDate(stay.date_depart)}</option>`
    ).join("");
    const services = S.services.filter(service => service.type_service === offer.type_offre
      || offer.type_offre === "restaurant_bar" && service.type_service === "restaurant");
    const serviceOptions = services.map(service =>
      `<option value="${esc(service.id_service)}">${esc(service.libelle)} · ${eur2(service.prix_unitaire)}</option>`
    ).join("");
    const details = offer.type_offre === "spa"
      ? `<label>Soin<select name="service" required>${serviceOptions}</select></label><label>Date<input type="date" name="date" required></label><label>Créneau<select name="heure" required><option value="">Choisissez d’abord un soin et une date</option></select></label><label>Personnes<input type="number" name="persons" min="1" max="12" value="1" required></label><div class="meta" id="offer-service-price" aria-live="polite"></div>`
      : offer.type_offre === "restaurant_bar"
        ? `<label>Lieu<select name="place"><option value="restaurant">Restaurant</option><option value="bar">Bar</option><option value="chambre">Room service</option></select></label><label>Date<input type="date" name="date" required></label><label>Créneau<select name="heure" required><option value="">Choisissez d’abord un lieu et une date</option></select></label><label>Personnes<input type="number" name="persons" min="1" max="12" value="2" required></label><label>Article du menu<select name="service" required>${serviceOptions}</select></label><label>Quantité<input type="number" name="quantity" min="1" max="20" value="1" required></label><label>Allergies ou précisions<textarea name="notes" maxlength="1000"></textarea></label><div class="meta" id="offer-service-price" aria-live="polite"></div>`
        : `<label>Prestation<select name="service" required>${serviceOptions}</select></label><label>Article<input name="article" maxlength="120" required></label><label>Quantité<input type="number" name="quantity" min="1" max="50" value="1" required></label><label>Traitement<select name="treatment"><option>Lavage</option><option>Repassage</option><option>Lavage et repassage</option><option>Nettoyage à sec</option></select></label><label>Préférence de retour<select name="preference"><option>plié</option><option>sur cintre</option></select></label><label class="chk"><input name="express" type="checkbox"> Traitement express</label><label>Instructions<textarea name="notes" maxlength="1500"></textarea></label><div class="meta" id="offer-service-price" aria-live="polite"></div>`;
    return `${header}<section class="offer-reserve" id="offer-form-section"><h2>Utiliser cette offre</h2>${activeStays.length ? `<form id="service-offer-form" class="stack wide-form" data-offer-code="${esc(offer.code_offre)}" data-offer-type="${esc(offer.type_offre)}"><label>Séjour actif<select name="stay" required>${stayOptions}</select></label>${details}<button class="btn" type="submit"${hasEnoughPoints && services.length ? "" : " disabled"}>Confirmer la réservation</button><div class="status" id="offer-service-status" role="status" aria-live="polite"></div></form>` : `<p class="status on err" role="status">Un séjour en cours est nécessaire pour associer l’offre au client, à la chambre et à la facturation.</p>`}<p><a class="obtn" href="fidelite.html">Retour aux offres</a></p></section>`;
  },
  releve() {
    if (S.feedbackErrors.invoices) return `<h1>Factures, paiements et relevé</h1><p class="status error" role="alert">Impossible de charger vos factures : ${esc(S.feedbackErrors.invoices)}</p>`;
    const points = S.fid ? Number(S.fid.points).toLocaleString("fr-FR") : "—";
    const rows = S.inv.map(f => {
      const stay = S.stays.find(s => s.num_sejour === f.num_sejour), paid = Number(stay?.deja_paye || 0);
      return `<tr><td>${fmtDate(f.date_emission)}</td><td>Séjour n° ${f.num_sejour}</td><td>${eur2(f.total_ttc)}</td><td>${eur2(paid)}</td><td>${eur2(Math.max(0, Number(f.total_ttc) - paid))}</td><td><button type="button" data-print-invoice="${esc(f.num_facture)}">Imprimer / enregistrer en PDF</button></td></tr>`;
    }).join("");
    const payments = S.payments.map(p => `<tr><td>${fmtDate(p.date_paiement)}</td><td>Réservation n° ${p.num_reservation}</td><td>${esc(p.type_paiement)}</td><td>${esc(p.mode_paiement)}</td><td>${eur2(p.montant)}</td></tr>`).join("");
    return `<h1>Factures, paiements et relevé</h1>${S.feedbackErrors.payments ? `<p class="status error" role="alert">Impossible de charger les paiements : ${esc(S.feedbackErrors.payments)}</p>` : ""}${S.feedbackErrors.loyalty ? `<p class="status error" role="alert">Impossible de charger les points de fidélité : ${esc(S.feedbackErrors.loyalty)}</p>` : ""}<h2 class="h2s">Factures</h2>${rows ? `<div class="tbl"><table><thead><tr><th>Émise le</th><th>Séjour</th><th>Total TTC</th><th>Payé</th><th>Reste à payer</th><th>Document</th></tr></thead><tbody>${rows}</tbody></table></div><p class="meta">Points Reward cumulés : ${points}</p>` : `<p class="meta">Aucune facture émise pour le moment.</p>`}<h2 class="h2s" style="margin-top:3rem">Historique des paiements</h2>${S.feedbackErrors.payments ? "" : payments ? `<div class="tbl"><table><thead><tr><th>Date</th><th>Réservation</th><th>Type</th><th>Mode</th><th>Montant</th></tr></thead><tbody>${payments}</tbody></table></div>` : `<p class="meta">Aucun paiement enregistré.</p>`}`;
  },
  chambres() {
    const category = Number(Q.get("categorie"));
    return `<h1>Chambres disponibles</h1><form id="avf" class="stack wide-form"><label>Catégorie<select name="category"><option value="">Toutes les catégories</option>${S.cats.map(c => `<option value="${c.id_categorie}"${category === Number(c.id_categorie) ? " selected" : ""}>${esc(c.libelle)}</option>`).join("")}</select></label><label>Arrivée<input type="date" name="a" value="${esc(Q.get("arrivee") || "")}" required></label><label>Départ<input type="date" name="d" value="${esc(Q.get("depart") || "")}" required></label><label>Adultes<input type="number" name="adults" min="1" max="16" value="${esc(Q.get("adultes") || "2")}" required></label><label>Enfants<input type="number" name="children" min="0" max="4" value="${esc(Q.get("enfants") || "0")}" required></label><button class="btn" type="submit">Rechercher</button></form><div id="avr" style="margin-top:2rem"></div>`;
  },
  guides() { return `<h1>Guides et inspiration</h1><div class="offers">${GUIDES.map(g => `<article class="offer" id="guide-${g.id}"><img src="${g.image}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${g.fallback}'"><div class="offer-t"><h3>${esc(g.title)}</h3><p>${esc(g.text)}</p></div></article>`).join("")}</div>`; },
  remarques() {
    const categories = COMPLAINT_CATEGORIES.map(([value, label]) =>
      `<option value="${value}">${esc(label)}</option>`).join("");
    const rows = S.complaints.map(c => {
      const kind = c.type_interaction === "remarque" ? "Remarque" : "Réclamation";
      const category = COMPLAINT_CATEGORY[c.type_concerne] || c.type_concerne;
      const lastUpdate = c.derniere_maj || c.date_reclamation;
      const message = String(c.message || "");
      const subject = message.match(/^Objet\s*:\s*([^\r\n]+)/i)?.[1] || "Votre demande";
      const assigned = c.id_employe != null;
      return `<article class="complaint-card">
<div class="complaint-head"><span class="complaint-ref">Réf. #${esc(c.id_reclamation)} · ${kind}</span><span class="chip">${!assigned && c.statut === "ouverte" ? "En cours d'attribution" : COMPLAINT_STATUS[c.statut] || esc(c.statut)}</span></div>
<h3>${esc(subject)}</h3><p class="meta">${esc(category)} · Soumise le ${fmtDate(c.date_reclamation)}</p>
<p class="complaint-excerpt">${esc(message.replace(/^Objet\s*:\s*[^\r\n]+\s*/i, ""))}</p>
${c.derniere_reponse ? `<p class="complaint-reply"><strong>Dernière réponse de l'hôtel</strong><br>${esc(c.derniere_reponse)}</p>` : ""}
<div class="complaint-foot"><span class="meta">Mise à jour : ${fmtDate(lastUpdate)}</span><button class="obtn" type="button" data-complaint-detail="${esc(c.id_reclamation)}">Consulter les détails</button></div></article>`;
    }).join("");
    const error = S.feedbackErrors.complaints ? `<p class="status error" role="alert">Impossible de charger vos réclamations : ${esc(S.feedbackErrors.complaints)}</p>` : "";
    return `<p class="support-intro">Votre satisfaction est importante. Choisissez le type de message qui correspond à votre demande; son historique reste accessible depuis votre compte.</p>${error}
<div class="request-choice" role="group" aria-label="Type de demande"><button type="button" class="request-choice-btn active" data-complaint-kind="reclamation" aria-pressed="true">Déposer une réclamation</button><button type="button" class="request-choice-btn" data-complaint-kind="remarque" aria-pressed="false">Envoyer une remarque ou suggestion</button></div>
<section class="request-panel" id="complaint-panel"><h2 class="h2s">Déposer une réclamation</h2><p class="meta">Décrivez le problème rencontré avant, pendant ou après un séjour.</p><form id="complaint-form" class="stack wide-form"><label>Catégorie<select name="category" required>${categories}</select></label><label>Objet<input name="subject" maxlength="120" required></label><label>Description détaillée<textarea name="message" maxlength="1350" required></textarea></label><button class="btn" type="submit">Envoyer la réclamation</button><div class="status" id="complaint-status" role="status"></div></form></section>
<section class="request-panel" id="remark-panel" hidden><h2 class="h2s">Remarque ou suggestion</h2><p class="meta">Partagez une appréciation, un commentaire ou une idée d'amélioration.</p><form id="remark-form" class="stack wide-form"><label>Catégorie<select name="category" required>${categories}</select></label><label>Objet<input name="subject" maxlength="120" required></label><label>Commentaire<textarea name="message" maxlength="1350" required></textarea></label><button class="btn" type="submit">Envoyer la remarque</button><div class="status" id="remark-status" role="status"></div></form></section>
<section class="request-history"><h2 class="h2s">Mes réclamations et remarques</h2><p class="meta">Retrouvez ici les références, statuts et réponses associées à votre compte.</p>${rows ? `<div class="complaint-list">${rows}</div>` : `<p class="empty">Aucune demande enregistrée pour le moment.</p>`}</section>`;
  },
  infos() {
    const u = S.user || {};
    const options = S.clientOptions || [];
    const option = code => options.find(item => item.code_option === code);
    const pillow = option("type_oreiller")?.valeur_texte || "Standard";
    const lateCheckout = Boolean(option("depart_tardif")?.valeur_booleenne);
    const note = option("autre")?.valeur_texte || "";
    const fullName = [u.prenom, u.nom].filter(Boolean).join(" ").trim();
    const initials = (fullName || u.email || "MA").split(/\s+/).slice(0, 2)
      .map(part => part[0] || "").join("").toLocaleUpperCase("fr");
    const activeTab = INFO_TAB;
    const dateOfBirth = String(u.date_naissance || "").slice(0, 10);
    const profile = `<section id="settings-panel-personal" class="settings-panel" role="tabpanel" aria-labelledby="settings-tab-personal"${activeTab !== "personal" ? " hidden" : ""}>
      <h2>Informations personnelles</h2>
      <p class="settings-lead">Les informations ci-dessous sont celles enregistrées sur votre compte.</p>
      <form id="profile-form" class="settings-grid">
        <label>Civilité<select name="civilite" required><option value="M."${u.civilite === "M." ? " selected" : ""}>M.</option><option value="Mme"${u.civilite === "Mme" ? " selected" : ""}>Mme</option></select></label>
        <label>Prénom<input name="prenom" maxlength="60" value="${esc(u.prenom || "")}" autocomplete="given-name" required></label>
        <label>Nom<input name="nom" maxlength="60" value="${esc(u.nom || "")}" autocomplete="family-name" required></label>
        <label>Date de naissance<input type="date" name="date_naissance" value="${esc(dateOfBirth)}" autocomplete="bday"></label>
        <label>E-mail<input type="email" value="${esc(u.email || "")}" autocomplete="email" readonly aria-describedby="settings-email-note"><small id="settings-email-note">Adresse non modifiable depuis cette page.</small></label>
        <label>Téléphone<input name="telephone" maxlength="20" value="${esc(u.telephone || "")}" autocomplete="tel" required></label>
        <label>Pays<input name="pays" maxlength="60" value="${esc(u.pays || "")}" autocomplete="country-name" required></label>
        <label>Adresse<input name="adresse" maxlength="200" value="${esc(u.adresse || "")}" autocomplete="street-address"></label>
        <div class="settings-form-actions"><button class="btn" type="submit">Enregistrer</button><div class="status" id="profile-status" role="status" aria-live="polite"></div></div>
      </form>
    </section>`;
    const security = `<section id="settings-panel-security" class="settings-panel" role="tabpanel" aria-labelledby="settings-tab-security"${activeTab !== "security" ? " hidden" : ""}>
      <h2>Sécurité</h2>
      <p>Le changement de mot de passe est protégé par un code de vérification envoyé à l'adresse associée à votre compte.</p>
      <a class="obtn" href="forgot.html?email=${encodeURIComponent(u.email || "")}">Recevoir un code pour changer mon mot de passe</a>
    </section>`;
    const preferences = `<section id="settings-panel-preferences" class="settings-panel" role="tabpanel" aria-labelledby="settings-tab-preferences"${activeTab !== "preferences" ? " hidden" : ""}>
      <h2>Préférences</h2>
      ${S.feedbackErrors.options ? `<p class="status on err" role="alert">Impossible de charger vos préférences : ${esc(S.feedbackErrors.options)}</p>` : ""}
      <p class="settings-lead">Seules les préférences actuellement enregistrées par Maison Aurel sont proposées ici.</p>
      <form id="settings-options-form" class="settings-grid">
        <label>Type d'oreiller<select name="oreiller"><option${pillow === "Standard" ? " selected" : ""}>Standard</option><option${pillow === "Ferme" ? " selected" : ""}>Ferme</option><option${pillow === "Mœlleux" ? " selected" : ""}>Mœlleux</option></select></label>
        <label class="settings-check"><input type="checkbox" name="tard"${lateCheckout ? " checked" : ""}> Départ tardif, selon disponibilité</label>
        <label class="settings-note">Autre demande<textarea name="note" maxlength="500">${esc(note)}</textarea></label>
        <div class="settings-form-actions"><button class="btn" type="submit">Enregistrer les préférences</button><div class="status" id="settings-options-status" role="status" aria-live="polite"></div></div>
      </form>
      <p class="settings-limitation">La base ne prévoit pas de préférence de langue ni de réglage des notifications : aucun changement non enregistré n'est affiché.</p>
    </section>`;
    const account = `<section id="settings-panel-account" class="settings-panel" role="tabpanel" aria-labelledby="settings-tab-account"${activeTab !== "account" ? " hidden" : ""}>
      <h2>Mon compte</h2>
      <div class="settings-account-action"><div><h3>Se déconnecter</h3><p>Fermer votre session sur cet appareil.</p></div><button class="obtn" type="button" id="out2">Se déconnecter</button></div>
      <div class="settings-account-action settings-danger"><div><h3>Supprimer mon compte</h3><p>Vos factures et réservations passées seront conservées.</p></div><button class="obtn" type="button" id="delete-account">Supprimer mon compte</button></div>
      <div class="status" id="delete-status" role="status" aria-live="polite"></div>
    </section>`;
    return `<div class="settings-page">
      <header class="settings-identity"><div class="settings-avatar" aria-hidden="true">${esc(initials)}</div><div><h1>Paramètres</h1><p>${esc(fullName || "Client Maison Aurel")}</p><p class="settings-email">${esc(u.email || "")}</p></div></header>
      <div class="settings-tabs" role="tablist" aria-label="Paramètres du compte">
        ${[["personal", "Informations personnelles"], ["security", "Sécurité"], ["preferences", "Préférences"], ["account", "Mon compte"]].map(([id, label]) => `<button type="button" id="settings-tab-${id}" role="tab" aria-controls="settings-panel-${id}" aria-selected="${activeTab === id}" tabindex="${activeTab === id ? "0" : "-1"}" data-settings-tab="${id}">${label}</button>`).join("")}
      </div>
      ${profile}${security}${preferences}${account}
    </div>`;
  },
  aide() {
    const configError = S.feedbackErrors.configuration ? `<p class="status error" role="alert">Impossible de charger les conditions de l'hôtel : ${esc(S.feedbackErrors.configuration)}</p>` : "";
    const faqError = S.feedbackErrors.faq ? `<p class="status error" role="alert">Impossible de charger les réponses : ${esc(S.feedbackErrors.faq)}</p>` : "";
    const faqGroups = ["Réservations", "Paiements et factures", "Spa et restaurant", "Blanchisserie", "Mon compte"];
    const faqCategory = item => {
      const text = searchKey(`${item.categorie || ""} ${item.question || ""}`);
      if (/paiement|facture|acompte|taxe|remboursement/.test(text)) return "Paiements et factures";
      if (/spa|restaurant|bar|diner|dejeuner|cocktail|repas/.test(text)) return "Spa et restaurant";
      if (/blanchisserie|linge|lavage|repassage|express/.test(text)) return "Blanchisserie";
      if (/compte|profil|fidelite|points|mot de passe|contact|transfert|conciergerie/.test(text)) return "Mon compte";
      return "Réservations";
    };
    const faqContent = faqGroups.map(group => {
      const items = S.faq.filter(item => faqCategory(item) === group);
      if (!items.length) return "";
      return `<details class="faq-group" data-faq-group="${esc(group)}"><summary>${esc(group)} <span>${items.length}</span></summary><div>${items.map(item => `<details class="faq-item" data-faq-search="${esc(searchKey(`${item.categorie || ""} ${item.question || ""} ${item.reponse || ""}`))}"><summary>${esc(item.question)}</summary><p>${esc(item.reponse)}</p></details>`).join("")}</div></details>`;
    }).join("");
    const config = S.config || {};
    const address = [config.adresse, config.ville].filter(Boolean).map(esc).join(", ");
    const phone = String(config.telephone || "").trim();
    const email = String(config.email || "").trim();
    const hours = config.horaires == null ? "" : typeof config.horaires === "string"
      ? config.horaires : JSON.stringify(config.horaires);
    const reservations = S.res.map(item =>
      `<option value="${esc(item.num_reservation)}">${esc(catOf(item.id_categorie).libelle || "Séjour")} · ${fmtDate(item.date_arrivee)} – ${fmtDate(item.date_depart)} · n° ${esc(item.num_reservation)}</option>`
    ).join("");
    const contactForm = S.user?.email
      ? `<form id="help-contact-form" class="stack wide-form"><label>Sujet<input name="subject" maxlength="120" required></label><label>Réservation concernée <span class="meta">(facultatif)</span><select name="reservation"><option value="">Aucune réservation concernée</option>${reservations}</select></label><label>Message<textarea name="message" maxlength="1400" required></textarea></label><button class="btn" type="submit">Envoyer mon message</button><div class="status" id="help-contact-status" role="status" aria-live="polite"></div></form>`
      : `<p class="meta">Connectez-vous à votre espace client pour envoyer un message et suivre la réponse de la réception.</p><a class="btn" href="login.html?next=aide.html">Se connecter</a>`;
    const complaintRows = S.complaints.map(item => {
      const subject = String(item.message || "").match(/^Objet\s*:\s*([^\r\n]+)/i)?.[1] || "Votre demande";
      const status = COMPLAINT_STATUS[item.statut] || item.statut;
      return `<article class="complaint-card"><div class="complaint-head"><span class="complaint-ref">Réf. #${esc(item.id_reclamation)}</span><span class="chip">${esc(status)}</span></div><h3>${esc(subject)}</h3><p class="complaint-excerpt">${esc(String(item.message || "").replace(/^Objet\s*:\s*[^\r\n]+\s*/i, ""))}</p>${item.derniere_reponse ? `<p class="complaint-reply"><strong>Réponse de la réception</strong><br>${esc(item.derniere_reponse)}</p>` : `<p class="meta">Aucune réponse de la réception pour le moment.</p>`}<button class="obtn" type="button" data-complaint-detail="${esc(item.id_reclamation)}">Voir l’historique des messages</button></article>`;
    }).join("");
    const complaintError = S.feedbackErrors.complaints ? `<p class="status error" role="alert">Impossible de charger vos messages : ${esc(S.feedbackErrors.complaints)}</p>` : "";
    return `<header class="help-heading"><h1>Comment pouvons-nous vous aider ?</h1><p class="support-intro">Recherchez une réponse ou écrivez à notre équipe.</p><label class="faq-search">Rechercher dans l’aide<input id="faq-search" type="search" placeholder="Ex. réservation, arrivée, facture" autocomplete="off"></label></header>
${configError}<section class="help-faq"><h2 class="h2s">Questions fréquentes</h2>${faqError}<div id="faq-list">${faqContent || (!faqError ? `<p class="meta">Aucune réponse fréquente n'est publiée.</p>` : "")}</div><p id="faq-empty" class="meta" hidden>Aucune réponse ne correspond à votre recherche.</p></section>
<section class="help-contact"><h2 class="h2s">Contacter la réception</h2><p class="support-intro">Décrivez votre demande; vous retrouverez son statut et la réponse de l’équipe ici.</p>${contactForm}</section>
<section class="request-history"><h2 class="h2s">Mes messages</h2>${complaintError}${complaintRows ? `<div class="complaint-list">${complaintRows}</div>` : complaintError ? "" : `<p class="meta">Vous n’avez pas encore envoyé de message à la réception.</p>`}</section>
<footer class="help-contact-info"><h2 class="h2s">Coordonnées et horaires</h2><div>${phone ? `<p><strong>Téléphone</strong><br><a href="tel:${encodeURIComponent(phone)}">${esc(phone)}</a></p>` : ""}${email ? `<p><strong>E-mail</strong><br><a href="mailto:${encodeURIComponent(email)}">${esc(email)}</a></p>` : ""}${address ? `<p><strong>Adresse</strong><br>${address}</p>` : ""}${hours ? `<p><strong>Horaires</strong><br>${esc(hours).replace(/\r?\n/g, "<br>")}</p>` : ""}</div></footer>`;
  },
  sejour() {
    if (S.feedbackErrors.reservations || S.feedbackErrors.stays) return `<h1>Séjour en cours · Ma note</h1><p class="status error" role="alert">Impossible de charger votre séjour : ${esc(S.feedbackErrors.reservations || S.feedbackErrors.stays)}</p>`;
    const r = current(); if (!r) return `<h1>Séjour en cours · Ma note</h1>${emptyBox("Aucun séjour en cours. Votre note apparaît ici à partir de l'arrivée.", "reservations.html", "Vos réservations")}`;
    const s = stayOf(r); if (!s) return `<h1>Séjour en cours · Ma note</h1>${emptyBox("Votre séjour est en cours de préparation.")}`;
    const minDeparture = new Date(String(r.date_depart).slice(0, 10) + "T12:00:00");
    minDeparture.setDate(minDeparture.getDate() + 1);
    const minDate = minDeparture.toISOString().slice(0, 10);
    return `<h1>Séjour en cours · Ma note</h1><div id="note">Chargement…</div><h2 class="h2s" style="margin-top:2rem">Prolonger mon séjour</h2><form id="extend-form" class="stack wide-form"><label>Nouvelle date de départ<input type="date" name="date_depart" min="${minDate}" value="${minDate}" required></label><button class="btn" type="submit">Vérifier et prolonger</button><div class="status" id="extend-status" role="status"></div><p class="meta">La prolongation dépend de la disponibilité de votre chambre. Le montant sera recalculé par l'hôtel.</p></form><p><a class="obtn" href="remarques.html">Signaler un problème ou envoyer une remarque</a></p>${serviceForm("tous")}`;
  },
  services() {
    if (S.feedbackErrors.reservations || S.feedbackErrors.stays) return `<h1>Réservations de services</h1><p class="status error" role="alert">Impossible de vérifier votre séjour : ${esc(S.feedbackErrors.reservations || S.feedbackErrors.stays)}</p>`;
    const r = current(), stay = r && stayOf(r);
    if (!stay) return `<h1>Réservations de services</h1>${emptyBox("Les services se commandent pendant un séjour en cours.", "reservations.html", "Vos réservations")}`;
    const status = { demandee: "Demandée", confirmee: "Confirmée", refusee: "Refusée", en_cours: "En cours", realisee: "Réalisée", annulee: "Annulée" };
    const requests = S.serviceRequests.filter(x => x.num_sejour === stay.num_sejour);
    const spa = S.spaReservations.filter(x => x.num_sejour === stay.num_sejour);
    const restaurant = S.restaurantReservations;
    const orders = S.laundryOrders.filter(x => x.num_sejour === stay.num_sejour);
    const laundryError = S.feedbackErrors.laundry ? `<p class="status error" role="alert">Impossible de charger les commandes de blanchisserie : ${esc(S.feedbackErrors.laundry)}</p>` : "";
    const requestError = S.feedbackErrors.serviceRequests ? `<p class="status error" role="alert">Impossible de charger les demandes : ${esc(S.feedbackErrors.serviceRequests)}</p>` : "";
    const spaError = S.feedbackErrors.spaReservations ? `<p class="status error" role="alert">Impossible de charger les réservations spa : ${esc(S.feedbackErrors.spaReservations)}</p>` : "";
    const restaurantError = S.feedbackErrors.restaurantReservations ? `<p class="status error" role="alert">Impossible de charger les réservations restaurant : ${esc(S.feedbackErrors.restaurantReservations)}</p>` : "";
    return `<h1>Réservations de services</h1>${S.feedbackErrors.services ? `<p class="status error" role="alert">Impossible de charger les services : ${esc(S.feedbackErrors.services)}</p>` : ""}${serviceForm("tous")}${laundryForm()}<h2 class="h2s" style="margin-top:3rem">Suivi des demandes de service</h2>${requestError}${requests.length ? `<div class="tbl"><table><thead><tr><th>Date</th><th>Service</th><th>Quantité</th><th>Statut</th></tr></thead><tbody>${requests.map(x => `<tr><td>${fmtDate(x.date_heure)}</td><td>${esc(x.libelle)}</td><td>${x.quantite}</td><td>${status[x.statut] || esc(x.statut)}</td></tr>`).join("")}</tbody></table></div>` : `<p class="meta">Aucune demande en cours.</p>`}<h2 class="h2s" style="margin-top:3rem">Réservations restaurant &amp; bar</h2>${restaurantError}${restaurant.length ? `<div class="tbl"><table><thead><tr><th>Date</th><th>Lieu</th><th>Personnes</th><th>Statut</th><th>Action</th></tr></thead><tbody>${restaurant.map(x => `<tr><td>${esc(String(x.date_reservation))} · ${esc(String(x.heure_reservation).slice(0,5))}</td><td>${esc(x.lieu)}</td><td>${x.nb_personnes}</td><td>${esc(x.statut)}</td><td>${x.statut === "demandee" ? `<button type="button" data-restaurant-edit="${x.id_reservation_restaurant}">Modifier</button> <button type="button" data-restaurant-cancel="${x.id_reservation_restaurant}">Annuler</button>` : "—"}</td></tr>`).join("")}</tbody></table></div>` : `<p class="meta">Aucune réservation restaurant ou bar.</p>`}<h2 class="h2s" style="margin-top:3rem">Réservations spa</h2>${spaError}${spa.length ? `<div class="tbl"><table><thead><tr><th>Date</th><th>Soin</th><th>Personnes</th><th>Statut</th><th>Action</th></tr></thead><tbody>${spa.map(x => `<tr><td>${esc(String(x.date_heure).replace("T"," ").slice(0,16))}</td><td>${esc(x.service)}</td><td>${x.nb_personnes}</td><td>${esc(x.statut)}</td><td>${x.statut === "demandee" ? `<button type="button" data-spa-edit="${x.id_reservation_spa}">Modifier</button> <button type="button" data-spa-cancel="${x.id_reservation_spa}">Annuler</button>` : "—"}</td></tr>`).join("")}</tbody></table></div>` : `<p class="meta">Aucune réservation spa.</p>`}<h2 class="h2s" style="margin-top:3rem">Suivi de la blanchisserie</h2>${laundryError}${orders.length ? `<div class="tbl"><table><thead><tr><th>Commande</th><th>Passée le</th><th>Express</th><th>Montant</th><th>Statut</th></tr></thead><tbody>${orders.map(x => `<tr><td>${esc(x.id_commande)}</td><td>${fmtDate(x.date_commande)}</td><td>${x.express ? "Oui" : "Non"}</td><td>${eur2(x.montant)}</td><td>${esc(x.statut)}</td></tr>`).join("")}</tbody></table></div>` : `<p class="meta">Aucune commande de blanchisserie.</p>`}`;
  },
};
const serviceForm = type => { const list = S.services.filter(s => type === "tous" || s.type_service === type);
  const billable = list.filter(s => s.type_service !== "blanchisserie");
  return `<h2 class="h2s" style="margin-top:2rem">Demander un service</h2><form id="sf2" class="stack wide-form"><label>Rechercher un service<input name="service-search" type="search" autocomplete="off"></label><label>Service<select name="svc">${billable.map(s => `<option value="${s.id_service}">${esc(s.libelle)} – ${eur2(s.prix_unitaire)}</option>`).join("")}</select></label><label>Quantité<input type="number" name="q" min="1" max="20" value="1" required></label><button class="btn" type="submit"${billable.length ? "" : " disabled"}>Envoyer la demande</button><div class="status" id="sst"></div></form>`; };
const laundryForm = () => {
  const items = S.services.filter(s => s.type_service === "blanchisserie");
  return `<h2 class="h2s" style="margin-top:2rem">Commander la blanchisserie</h2><form id="laundry-form" class="stack wide-form"><label>Rechercher une prestation<input name="laundry-search" type="search" autocomplete="off"></label><label>Prestation<select name="service">${items.map(s => `<option value="${s.id_service}">${esc(s.libelle)} – ${eur2(s.prix_unitaire)}</option>`).join("")}</select></label><label>Article<input name="article" maxlength="120" required></label><label>Quantité<input name="quantity" type="number" min="1" max="50" value="1" required></label><label class="chk"><input name="express" type="checkbox"> Traitement express</label><button class="btn" type="submit"${items.length ? "" : " disabled"}>Créer la commande</button><div class="status" id="laundry-status" role="status"></div></form>`;
};

async function drawNote() {
  const box = $("#note"), r = current(), s = r && stayOf(r); if (!box || !s) return;
  try {
    const [note] = await api("/sejours").then(l => l.filter(x => x.num_sejour === s.num_sejour)), cons = await api("/consommations/" + s.num_sejour);
    const n = Number(note.montant_nuitees), sv = Number(note.montant_services), tx = Number(note.taxe_sejour), pay = Number(note.deja_paye);
    box.innerHTML = `<dl class="facts"><dt>Chambre</dt><dd>n° ${note.num_chambre ?? "—"}</dd><dt>Nuitées</dt><dd>${eur2(n)}</dd><dt>Services</dt><dd>${eur2(sv)}</dd><dt>Taxe de séjour</dt><dd>${eur2(tx)}</dd><dt>Déjà payé</dt><dd>${eur2(pay)}</dd></dl>
${cons.length ? `<div class="tbl"><table><thead><tr><th>Date</th><th>Service</th><th>Qté</th><th>Montant</th><th>Statut</th></tr></thead><tbody>${cons.map(c => `<tr><td>${esc(String(c.date_heure).replace("T", " ").slice(0, 16))}</td><td>${esc(c.libelle)}</td><td>${c.quantite}</td><td>${eur2(c.quantite * c.prix_applique)}</td><td>${esc(c.statut)}</td></tr>`).join("")}</tbody></table></div>` : "<p class=\"meta\">Aucune consommation pour le moment.</p>"}
<p class="meta">La facture finale (avec TVA) est établie au départ.</p>`;
  } catch (e) { box.textContent = e.message; }
}

function bind(id) {
  const offerScroll = $("#offer-scroll-button");
  if (offerScroll) offerScroll.onclick = () => {
    const section = $("#offer-form-section");
    if (section) {
      section.scrollIntoView({ behavior: "smooth", block: "start" });
      section.querySelector("input,select,textarea,button")?.focus({ preventScroll: true });
    }
  };
  const offerRooms = $("#offer-rooms-button");
  if (offerRooms) offerRooms.onclick = () => {
    const form = $("#offer-reservation-form", main);
    const params = new URLSearchParams();
    const value = name => form?.elements.namedItem(name)?.value || Q.get(name) || "";
    if (value("arrival") || value("arrivee")) params.set("arrivee", value("arrival") || value("arrivee"));
    if (value("departure") || value("depart")) params.set("depart", value("departure") || value("depart"));
    params.set("adultes", value("adults") || value("adultes") || "2");
    params.set("enfants", value("children") || value("enfants") || "0");
    const category = form?.elements.namedItem("category")?.value;
    if (category) params.set("categorie", category);
    location.href = "chambres-disponibles.html?" + params;
  };
  const serviceFormElement = $("#sf2");
  if (serviceFormElement) bindSelectSearch(
    serviceFormElement.elements.namedItem("service-search"),
    serviceFormElement.elements.namedItem("svc"),
    S.services.filter(s => s.type_service !== "blanchisserie"),
    { valueOf: s => s.id_service, labelOf: s => `${s.libelle} – ${eur2(s.prix_unitaire)}`, placeholder: "Choisir un service" }
  );
  const laundryFormElement = $("#laundry-form");
  if (laundryFormElement) bindSelectSearch(
    laundryFormElement.elements.namedItem("laundry-search"),
    laundryFormElement.elements.namedItem("service"),
    S.services.filter(s => s.type_service === "blanchisserie"),
    { valueOf: s => s.id_service, labelOf: s => `${s.libelle} – ${eur2(s.prix_unitaire)}`, placeholder: "Choisir une prestation" }
  );
  const main = $("#main");
  $$("[data-settings-tab]", main).forEach(button => button.addEventListener("click", () => {
    const tab = button.dataset.settingsTab;
    if (!["personal", "security", "preferences", "account"].includes(tab)) return;
    INFO_TAB = tab;
    show();
    $(`#settings-tab-${tab}`)?.focus();
  }));
  const serviceOfferForm = $("#service-offer-form", main);
  if (serviceOfferForm) {
    const offer = [...S.activeOffers, ...S.loyaltyOffers, ...S.offers].find(item =>
      String(item.code_offre).toLowerCase() === serviceOfferForm.dataset.offerCode.toLowerCase());
    const status = $("#offer-service-status", serviceOfferForm);
    const staySelect = serviceOfferForm.elements.namedItem("stay");
    const serviceSelect = serviceOfferForm.elements.namedItem("service");
    const dateInput = serviceOfferForm.elements.namedItem("date");
    const slotSelect = serviceOfferForm.elements.namedItem("heure");
    const priceBox = $("#offer-service-price", serviceOfferForm);
    const type = serviceOfferForm.dataset.offerType;
    let spaCatalog = [];
    const stayDates = () => S.stays.find(stay => String(stay.num_sejour) === staySelect.value);
    const constrainDate = () => {
      if (!dateInput || !stayDates()) return;
      const stay = stayDates();
      const lastDate = new Date(String(stay.date_depart).slice(0, 10) + "T12:00:00");
      lastDate.setDate(lastDate.getDate() - 1);
      dateInput.min = String(stay.date_arrivee).slice(0, 10);
      dateInput.max = lastDate.toISOString().slice(0, 10);
    };
    const refreshSlots = async () => {
      if (!slotSelect || !dateInput || !dateInput.value) return;
      const params = type === "spa"
        ? new URLSearchParams({
            id_service: serviceSelect.value, date: dateInput.value,
            nb_personnes: serviceOfferForm.elements.namedItem("persons").value || "1"
          })
        : new URLSearchParams({
            lieu: serviceOfferForm.elements.namedItem("place").value,
            date: dateInput.value,
            personnes: serviceOfferForm.elements.namedItem("persons").value || "2"
          });
      slotSelect.disabled = true;
      slotSelect.innerHTML = `<option value="">Chargement des disponibilités…</option>`;
      try {
        const slots = type === "spa"
          ? await api(`/spa/disponibilites?${params}`, { auth: false })
          : await api(`/restaurant/reservations/slots?${params}`, { auth: false });
        const times = slots.map(slot => typeof slot === "string" ? slot : slot.heure);
        slotSelect.innerHTML = times.length
          ? `<option value="">Choisir un créneau</option>${times.map(time => `<option value="${esc(time)}">${esc(time)}</option>`).join("")}`
          : `<option value="">Aucun créneau disponible</option>`;
      } catch (error) {
        slotSelect.innerHTML = `<option value="">Disponibilités indisponibles</option>`;
        say(status, error.message, true);
      } finally {
        slotSelect.disabled = false;
      }
    };
    const showServicePrice = () => {
      if (!priceBox || !serviceSelect) return;
      const selected = type === "spa"
        ? spaCatalog.find(item => String(item.id_service) === serviceSelect.value)
        : S.services.find(item => String(item.id_service) === serviceSelect.value);
      if (!selected) {
        priceBox.textContent = "Aucun tarif publié pour cette prestation.";
        return;
      }
      const quantity = type === "spa"
        ? Number(serviceOfferForm.elements.namedItem("persons").value || 1)
        : Number(serviceOfferForm.elements.namedItem("quantity").value || 1);
      const rate = Number(offer?.taux_remise || 0);
      const gross = Number(selected.prix_unitaire || 0) * quantity;
      const net = Math.round(gross * (1 - rate / 100) * 100) / 100;
      priceBox.textContent = `${selected.duree_minutes ? `${selected.duree_minutes} min · ` : ""}${eur2(gross)}${rate ? ` avant offre · ${eur2(net)} après ${rate} %` : ""}`;
    };
    constrainDate();
    if (type === "spa" && serviceSelect) {
      serviceSelect.innerHTML = `<option value="">Chargement du catalogue spa…</option>`;
      api("/spa/catalogue", { auth: false }).then(catalog => {
        spaCatalog = catalog.filter(item => item.reservable && item.prix_unitaire != null);
        serviceSelect.innerHTML = spaCatalog.length
          ? spaCatalog.map(item => `<option value="${esc(item.id_service)}">${esc(item.libelle)} · ${item.duree_minutes} min · ${eur2(item.prix_unitaire)}</option>`).join("")
          : `<option value="">Aucun soin réservable n’est publié</option>`;
        serviceSelect.disabled = !spaCatalog.length;
        showServicePrice();
      }).catch(error => {
        serviceSelect.innerHTML = `<option value="">Catalogue spa indisponible</option>`;
        serviceSelect.disabled = true;
        say(status, `Impossible de charger le catalogue spa : ${error.message}`, true);
      });
    }
    if (dateInput) dateInput.addEventListener("change", refreshSlots);
    if (slotSelect) slotSelect.addEventListener("focus", refreshSlots);
    if (staySelect) staySelect.addEventListener("change", () => {
      constrainDate();
      if (dateInput?.value) refreshSlots();
    });
    if (type === "restaurant_bar") {
      serviceOfferForm.elements.namedItem("place").addEventListener("change", refreshSlots);
    }
    serviceSelect?.addEventListener("change", () => {
      showServicePrice();
      if (type === "spa" && dateInput?.value) refreshSlots();
    });
    serviceOfferForm.elements.namedItem("persons")?.addEventListener("change", () => {
      showServicePrice();
      if (dateInput?.value) refreshSlots();
    });
    serviceOfferForm.elements.namedItem("quantity")?.addEventListener("input", showServicePrice);
    serviceOfferForm.elements.namedItem("express")?.addEventListener("change", showServicePrice);
    serviceOfferForm.onsubmit = async event => {
      event.preventDefault();
      const button = serviceOfferForm.querySelector('button[type="submit"]');
      button.disabled = true;
      try {
        let created;
        if (type === "spa") {
          created = await api("/spa/reservations", {
            method: "POST",
            body: {
              num_sejour: Number(staySelect.value), id_service: Number(serviceSelect.value),
              nb_personnes: Number(serviceOfferForm.elements.namedItem("persons").value),
              date: dateInput.value, heure: slotSelect.value, code_offre: serviceOfferForm.dataset.offerCode
            }
          });
        } else if (type === "restaurant_bar") {
          created = await api("/restaurant/reservations", {
            method: "POST",
            body: {
              num_sejour: Number(staySelect.value),
              lieu: serviceOfferForm.elements.namedItem("place").value,
              date: dateInput.value, heure: slotSelect.value,
              nb_personnes: Number(serviceOfferForm.elements.namedItem("persons").value),
              id_service_precommande: Number(serviceSelect.value),
              quantite_precommande: Number(serviceOfferForm.elements.namedItem("quantity").value),
              remarques: serviceOfferForm.elements.namedItem("notes").value.trim(),
              code_offre: serviceOfferForm.dataset.offerCode
            }
          });
        } else {
          created = await api("/laundry/orders", {
            method: "POST",
            body: {
              num_sejour: Number(staySelect.value),
              express: serviceOfferForm.elements.namedItem("express").checked,
              preference_retour: serviceOfferForm.elements.namedItem("preference").value,
              instructions: serviceOfferForm.elements.namedItem("notes").value.trim(),
              code_offre: serviceOfferForm.dataset.offerCode,
              articles: [{
                id_service: Number(serviceSelect.value),
                article: serviceOfferForm.elements.namedItem("article").value.trim(),
                traitement: serviceOfferForm.elements.namedItem("treatment").value,
                quantite: Number(serviceOfferForm.elements.namedItem("quantity").value)
              }]
            }
          });
        }
        await loadAll();
        show();
        const output = $("#offer-service-status", $("#main"));
        const reference = created.id_reservation_spa
          ? `Demande spa n° ${created.id_reservation_spa}`
          : created.id_reservation_restaurant
            ? `Réservation restaurant n° ${created.id_reservation_restaurant}`
            : `Commande de blanchisserie ${created.reference || created.id_commande}`;
        say(output, `${reference} enregistrée avec le code ${serviceOfferForm.dataset.offerCode}. Retrouvez-la dans « Vos réservations ».`);
      } catch (error) {
        say(status, error.message, true);
      } finally {
        if (serviceOfferForm.isConnected) button.disabled = false;
      }
    };
  }
  if (id === "aide") {
    const search = $("#faq-search", main);
    if (search) search.oninput = () => {
      const query = searchKey(search.value.trim());
      const items = $$(".faq-item", main);
      let visible = 0;
      items.forEach(item => {
        const matches = !query || item.dataset.faqSearch.includes(query);
        item.hidden = !matches;
        if (matches) visible++;
      });
      $$(".faq-group", main).forEach(group => {
        const hasMatch = Boolean($(".faq-item:not([hidden])", group));
        group.hidden = !hasMatch;
        group.open = Boolean(query && hasMatch);
      });
      const empty = $("#faq-empty", main);
      if (empty) empty.hidden = visible > 0 || !query;
    };
    const form = $("#help-contact-form", main);
    if (form) form.onsubmit = async event => {
      event.preventDefault();
      const subject = form.elements.namedItem("subject").value.trim();
      const message = form.elements.namedItem("message").value.trim();
      const reservation = form.elements.namedItem("reservation").value;
      if (!subject || !message)
        return say($("#help-contact-status", main), "Saisissez un sujet et un message.", true);
      const submit = form.querySelector('button[type="submit"]');
      submit.disabled = true;
      try {
        const created = await api("/reclamations", {
          method: "POST",
          body: {
            type_concerne: reservation ? "reservation" : "autre",
            num_reservation: reservation ? Number(reservation) : null,
            objet: subject,
            message
          }
        });
        await loadAll();
        show();
        say($("#help-contact-status"), `Message envoyé sous la référence n° ${created.id_reclamation}. Il apparaît dans votre historique.`);
      } catch (error) {
        say($("#help-contact-status", main), error.message, true);
      } finally {
        if (submit.isConnected) submit.disabled = false;
      }
    };
  }
  if (id === "remarques" || id === "aide") {
    $$("[data-complaint-kind]", main).forEach(button => button.onclick = () => {
      const complaint = button.dataset.complaintKind === "reclamation";
      $("#complaint-panel", main).hidden = !complaint;
      $("#remark-panel", main).hidden = complaint;
      $$("[data-complaint-kind]", main).forEach(item => {
        const active = item === button;
        item.classList.toggle("active", active);
        item.setAttribute("aria-pressed", String(active));
      });
    });
    const bindRequestForm = (form, interaction, statusSelector) => {
      if (!form) return;
      form.onsubmit = async event => {
        event.preventDefault();
        const subject = form.elements.namedItem("subject").value.trim();
        const message = form.elements.namedItem("message").value.trim();
        if (!subject || !message) return say($(statusSelector, main), "Complétez l'objet et la description.", true);
        if (!confirm(`Envoyer ${interaction === "remarque" ? "cette remarque" : "cette réclamation"} à l'hôtel ?`)) return;
        const submit = form.querySelector('button[type="submit"]');
        submit.disabled = true;
        try {
          const created = await api("/reclamations", { method: "POST", body: {
            type_interaction: interaction,
            type_concerne: form.elements.namedItem("category").value,
            objet: subject,
            message
          } });
          await loadAll();
          show();
          const status = interaction === "remarque" ? "#remark-status" : "#complaint-status";
          say($(status), `Demande enregistrée sous la référence n° ${created.id_reclamation}.`);
        } catch (error) {
          say($(statusSelector, main), error.message, true);
        } finally {
          submit.disabled = false;
        }
      };
    };
    bindRequestForm($("#complaint-form", main), "reclamation", "#complaint-status");
    bindRequestForm($("#remark-form", main), "remarque", "#remark-status");
    const openDetails = async complaint => {
      dbody().innerHTML = `<h2>Demande n° ${esc(complaint.id_reclamation)}</h2><p>Chargement de l'historique…</p>`;
      if (!dlg().open) dlg().showModal();
      try {
        const history = await api(`/reclamations/${complaint.id_reclamation}/historique`);
        const historyRows = history.map(entry => {
          const status = entry.nouveau_statut
            ? ` · ${COMPLAINT_STATUS[entry.nouveau_statut] || esc(entry.nouveau_statut)}` : "";
          return `<li><time>${fmtDate(entry.date_action)}</time><strong>${esc(entry.libelle || "Mise à jour")}${status}</strong>${entry.message ? `<p>${esc(entry.message)}</p>` : ""}</li>`;
        }).join("");
        const message = String(complaint.message || "");
        const subject = message.match(/^Objet\\s*:\\s*([^\\r\\n]+)/i)?.[1] || "Votre demande";
        const description = message.replace(/^Objet\\s*:\\s*[^\\r\\n]+\\s*/i, "");
        const canReply = complaint.statut !== "resolue";
        dbody().innerHTML = `<h2>${esc(subject)}</h2><p class="meta">Réf. #${esc(complaint.id_reclamation)} · ${esc(COMPLAINT_CATEGORY[complaint.type_concerne] || complaint.type_concerne)} · ${COMPLAINT_STATUS[complaint.statut] || esc(complaint.statut)}</p><p>${esc(description)}</p><h3>Historique</h3>${historyRows ? `<ol class="complaint-timeline">${historyRows}</ol>` : `<p class="meta">Aucun événement de suivi supplémentaire.</p>`}${canReply ? `<form id="complaint-reply" class="stack"><label>Ajouter un complément<textarea name="message" maxlength="1500" required></textarea></label><button class="btn" type="submit">Envoyer le complément</button><div class="status" id="complaint-reply-status" role="status"></div></form>` : ""}`;
        const reply = $("#complaint-reply", dbody());
        if (reply) reply.onsubmit = async event => {
          event.preventDefault();
          const text = reply.elements.namedItem("message").value.trim();
          if (!text) return say($("#complaint-reply-status", dbody()), "Saisissez un complément.", true);
          if (!confirm("Envoyer ce complément à l'hôtel ?")) return;
          const submit = reply.querySelector('button[type="submit"]');
          submit.disabled = true;
          try {
            await api(`/reclamations/${complaint.id_reclamation}/messages`, {
              method: "POST", body: { message: text, visibilite: "client" }
            });
            await loadAll();
            show();
            const refreshed = S.complaints.find(item => String(item.id_reclamation) === String(complaint.id_reclamation));
            if (refreshed) await openDetails(refreshed);
          } catch (error) {
            say($("#complaint-reply-status", dbody()), error.message, true);
          } finally {
            submit.disabled = false;
          }
        };
      } catch (error) {
        dbody().innerHTML = `<h2>Demande n° ${esc(complaint.id_reclamation)}</h2><p class="status on err" role="alert">Impossible de charger l'historique : ${esc(error.message)}</p>`;
      }
    };
    $$("[data-complaint-detail]", main).forEach(button => button.onclick = async () => {
      const complaint = S.complaints.find(item =>
        String(item.id_reclamation) === button.dataset.complaintDetail);
      if (complaint) await openDetails(complaint);
    });
  }
  $$("[data-open]", main).forEach(b => b.onclick = () => openDossier(+b.dataset.open));
  $$("[data-print-invoice]", main).forEach(button => button.onclick = () => {
    const invoice = S.inv.find(item => String(item.num_facture) === button.dataset.printInvoice);
    if (!invoice) return say(main, "Facture introuvable dans les données chargées.", true);
    try { printInvoice(invoice); } catch (error) { say(main, error.message, true); }
  });
  $$("[data-unfav]", main).forEach(b => b.onclick = async () => {
    try { await api(`/client/favoris/${b.dataset.unfav}`, { method: "DELETE" }); await loadAll(); show(); }
    catch (err) { say($("#pst") || main, err.message, true); }
  });
  main.onclick = async event => {
    const offerButton = event.target.closest("[data-offer-details]");
    if (offerButton && main.contains(offerButton)) {
      const offer = [...S.activeOffers, ...S.loyaltyOffers, ...S.offers].find(item =>
        String(item.code_offre).toLowerCase() === offerButton.dataset.offerDetails.toLowerCase());
      if (!offer) return say(main, "Cette offre n'est plus disponible. Actualisez la page et réessayez.", true);
      location.href = bookingOfferUrl(offer.code_offre);
      return;
    }
    const button = event.target.closest("[data-fav-toggle]");
    if (!button || !main.contains(button)) return;
    const category = button.dataset.favToggle;
    const active = S.clientOptions.some(option =>
      option.code_option === "favori" && String(option.id_categorie) === String(category));
    button.disabled = true;
    try {
      await api(`/client/favoris/${category}`, { method: active ? "DELETE" : "POST" });
      S.clientOptions = await api("/client/options");
      button.textContent = active ? "Ajouter aux favoris" : "Retirer des favoris";
    } catch (error) {
      say($("#avr") || main, error.message, true);
    } finally {
      button.disabled = false;
    }
  };
  $$("[data-spa-cancel]", main).forEach(button => button.onclick = async () => {
    if (!confirm("Annuler cette demande spa ?")) return;
    try {
      await api(`/spa/reservations/${button.dataset.spaCancel}`, { method: "DELETE" });
      await loadAll(); show();
    } catch (error) { say(main, error.message, true); }
  });
  $$("[data-restaurant-cancel]", main).forEach(button => button.onclick = async () => {
    if (!confirm("Annuler cette réservation restaurant ?")) return;
    try {
      await api(`/restaurant/reservations/${button.dataset.restaurantCancel}`, { method: "DELETE" });
      await loadAll(); show();
    } catch (error) { say(main, error.message, true); }
  });
  $$("[data-laundry-cancel]", main).forEach(button => button.onclick = async () => {
    if (!confirm("Annuler cette commande de blanchisserie ?")) return;
    try {
      await api(`/laundry/orders/${encodeURIComponent(button.dataset.laundryCancel)}`, { method: "DELETE" });
      await loadAll(); show();
    } catch (error) { say(main, error.message, true); }
  });
  $$("[data-restaurant-edit]", main).forEach(button => button.onclick = () => {
    const reservation = S.restaurantReservations.find(item =>
      String(item.id_reservation_restaurant) === button.dataset.restaurantEdit);
    if (!reservation) return say(main, "Réservation restaurant introuvable.", true);
    dbody().innerHTML = `<h2>Modifier la réservation</h2>
      <form id="restaurant-edit-form" class="stack">
      <label>Lieu<select name="lieu"><option value="restaurant"${reservation.lieu === "restaurant" ? " selected" : ""}>Restaurant</option><option value="bar"${reservation.lieu === "bar" ? " selected" : ""}>Bar</option><option value="chambre"${reservation.lieu === "chambre" ? " selected" : ""}>Pâtisserie / chambre</option></select></label>
      <label>Date<input type="date" name="date" value="${esc(String(reservation.date_reservation).slice(0,10))}" required></label>
      <label>Heure<input type="time" name="heure" value="${esc(String(reservation.heure_reservation).slice(0,5))}" required></label>
      <label>Personnes<input type="number" name="persons" min="1" max="12" value="${reservation.nb_personnes}" required></label>
      <label>Allergies<input name="allergies" value="${esc(reservation.allergies || "")}"></label>
      <label>Message<textarea name="remarques">${esc(reservation.remarques || "")}</textarea></label>
      <button class="btn" type="submit">Enregistrer</button><div class="status" id="restaurant-edit-status" role="status"></div></form>`;
    if (!dlg().open) dlg().showModal();
    $("#restaurant-edit-form", dbody()).onsubmit = async event => {
      event.preventDefault();
      const form = event.currentTarget;
      try {
        await api(`/restaurant/reservations/${reservation.id_reservation_restaurant}`, {
          method: "PUT",
          body: {
            lieu: form.elements.lieu.value,
            date: form.elements.date.value,
            heure: form.elements.heure.value,
            nb_personnes: Number(form.elements.persons.value),
            allergies: form.elements.allergies.value.trim() || null,
            remarques: form.elements.remarques.value.trim() || null
          }
        });
        await loadAll(); show(); dlg().close();
      } catch (error) { say($("#restaurant-edit-status", dbody()), error.message, true); }
    };
  });
  $$("[data-spa-edit]", main).forEach(button => button.onclick = () => {
    const reservation = S.spaReservations.find(item =>
      String(item.id_reservation_spa) === button.dataset.spaEdit);
    if (!reservation) return say(main, "Demande spa introuvable.", true);
    const date = String(reservation.date_heure).slice(0, 10);
    const time = String(reservation.date_heure).slice(11, 16);
    dbody().innerHTML = `<h2>Modifier la demande spa</h2>
      <form id="spa-edit-form" class="stack"><label>Date<input type="date" name="date" value="${date}" required></label>
      <label>Heure<input type="time" name="heure" value="${time}" required></label>
      <label>Personnes<input type="number" name="persons" min="1" max="12" value="${reservation.nb_personnes}" required></label>
      <button class="btn" type="submit">Enregistrer</button><div class="status" id="spa-edit-status" role="status"></div></form>`;
    if (!dlg().open) dlg().showModal();
    $("#spa-edit-form", dbody()).onsubmit = async event => {
      event.preventDefault();
      const form = event.currentTarget;
      try {
        await api(`/spa/reservations/${reservation.id_reservation_spa}`, {
          method: "PUT",
          body: { date: form.elements.date.value, heure: form.elements.heure.value,
            nb_personnes: Number(form.elements.persons.value) }
        });
        await loadAll(); show(); dlg().close();
      } catch (error) { say($("#spa-edit-status", dbody()), error.message, true); }
    };
  });
  $("#out2")?.addEventListener("click", () => { logout(); location.href = "index.html"; });
  $("#delete-account")?.addEventListener("click", async () => {
    if (!confirm("Désactiver votre compte ? Vos factures et réservations passées seront conservées.")) return;
    const button = $("#delete-account");
    button.disabled = true;
    try {
      await api("/client/supprimer-compte", { method: "POST" });
      logout();
      location.href = "index.html";
    } catch (err) {
      say($("#delete-status"), err.message, true);
      button.disabled = false;
    }
  });
  const profileForm = $("#profile-form");
  if (profileForm) profileForm.onsubmit = async e => {
    e.preventDefault();
    const form = e.currentTarget;
    try {
      S.user = await api("/moi", { method: "PUT", body: {
        civilite: form.civilite.value, prenom: form.prenom.value.trim(), nom: form.nom.value.trim(),
        telephone: form.telephone.value.trim(), pays: form.pays.value.trim(),
        date_naissance: form.date_naissance.value, adresse: form.adresse.value.trim()
      } });
      show();
      say($("#profile-status"), "Votre profil a été mis à jour.");
    } catch (err) { say($("#profile-status"), err.message, true); }
  };
  const settingsOptionsForm = $("#settings-options-form");
  if (settingsOptionsForm) settingsOptionsForm.onsubmit = async e => {
    e.preventDefault();
    const form = e.currentTarget;
    const button = form.querySelector('button[type="submit"]');
    button.disabled = true;
    try {
      await api("/client/options", { method: "PUT", body: {
        type_oreiller: form.oreiller.value,
        depart_tardif: form.tard.checked,
        autre: form.note.value.trim()
      } });
      await loadAll();
      show();
      say($("#settings-options-status"), "Vos préférences ont été enregistrées.");
    } catch (err) {
      say($("#settings-options-status"), err.message, true);
      button.disabled = false;
    }
  };
  if (id === "sejour") drawNote();
  const sf = $("#sf2"); if (sf) sf.onsubmit = async e => { e.preventDefault(); const r = current(), s = r && stayOf(r);
    try {
      await api("/service-requests", { method: "POST", body: { num_sejour: s.num_sejour, id_service: +sf.svc.value, quantite: +sf.q.value } });
      await loadAll(); show(); say($("#sst"), "Votre demande a été transmise au département concerné.");
    }
    catch (err) { say($("#sst"), err.message, true); } };
  const laundry = $("#laundry-form"); if (laundry) laundry.onsubmit = async e => {
    e.preventDefault();
    const r = current(), s = r && stayOf(r);
    if (!s) return say($("#laundry-status"), "Séjour introuvable.", true);
    try {
      await api("/laundry/orders", { method: "POST", body: {
        num_sejour: s.num_sejour, express: laundry.express.checked,
        articles: [{ id_service: +laundry.service.value, article: laundry.article.value.trim(), quantite: +laundry.quantity.value }]
      } });
      await loadAll(); show(); say($("#laundry-status"), "Commande enregistrée et transmise à la blanchisserie.");
    } catch (err) { say($("#laundry-status"), err.message, true); }
  };
  const extension = $("#extend-form");
  if (extension) extension.onsubmit = async e => {
    e.preventDefault();
    const r = current(), s = r && stayOf(r);
    if (!s) return say($("#extend-status"), "Séjour introuvable.", true);
    try {
      await api(`/sejours/${s.num_sejour}/prolonger`, { method: "POST", body: { date_depart: extension.date_depart.value } });
      await loadAll(); show(); say($("#extend-status"), "Votre séjour a été prolongé; le montant a été recalculé.");
    } catch (err) { say($("#extend-status"), err.message, true); }
  };
  const pf = $("#pf"); if (pf) pf.onsubmit = async e => {
    e.preventDefault();
    try {
      await api("/client/options", { method: "PUT", body: { type_oreiller: pf.oreiller.value, depart_tardif: pf.tard.checked, autre: pf.note.value.trim() } });
      await loadAll(); show(); say($("#pst"), "Préférences enregistrées dans votre compte.");
    } catch (err) { say($("#pst"), err.message, true); }
  };
  const rf = $("#rf"); if (rf) rf.onsubmit = async e => { e.preventDefault();
    try { await api("/reclamations", { method: "POST", body: { type_concerne: rf.svc.value, message: rf.msg.value } }); await loadAll(); show(); say($("#rst"), "Votre réclamation est enregistrée."); }
    catch (err) { say($("#rst"), err.message, true); } };
  $$("[data-review]", main).forEach(f => f.onsubmit = async e => {
    e.preventDefault();
    const id = Number(f.dataset.review), st = $("#review-status-" + id);
    try {
      await api("/avis", { method: "POST", body: { num_sejour: id, note: Number(f.note.value), commentaire: f.commentaire.value.trim() } });
      await loadAll(); show(); say($("#review-status-" + id), "Merci, votre avis est enregistré.");
    } catch (err) { say(st, err.message, true); }
  });
  const av = $("#avf"); if (av) { av.a.min = av.d.min = new Date().toISOString().slice(0, 10); av.onsubmit = async e => { e.preventDefault(); const out = $("#avr"); out.textContent = "Recherche…";
    const adults = Number(av.elements.namedItem("adults").value);
    const children = Number(av.elements.namedItem("children").value);
    if (adults < 1 || children < 0) { out.textContent = "Indiquez un nombre d'adultes et d'enfants valide."; return; }
    const arrival = av.a.value, departure = av.d.value;
    if (!arrival || !departure || departure <= arrival) { out.textContent = "Choisissez des dates valides : le départ doit suivre l'arrivée."; return; }
    if (arrival < new Date().toISOString().slice(0, 10)) { out.textContent = "La date d'arrivée ne peut pas être passée."; return; }
    if (nights(arrival, departure) > 30) { out.textContent = "Un séjour ne peut pas dépasser 30 nuits."; return; }
    const selectedCategoryId = av.elements.namedItem("category").value;
    const selectedCategory = S.cats.find(c => String(c.id_categorie) === selectedCategoryId);
    if (selectedCategory && adults + children > Number(selectedCategory.capacite)) {
      out.textContent = `Cette catégorie accueille ${selectedCategory.capacite} personne(s) au maximum.`;
      return;
    }
    try { const l = await api(`/disponibilites?arrivee=${av.a.value}&depart=${av.d.value}&personnes=${adults + children}`, { auth: false }); const g = {}; l.forEach(x => (g[x.categorie] ||= { n: 0, p: x.prix_total }).n++);
      const selectedCategory = av.elements.namedItem("category").value;
      const ks = Object.keys(g); out.innerHTML = ks.length ? `<div class="stays">${ks.map(k => {
        const c = S.cats.find(x => x.libelle === k);
        if (selectedCategory && String(c?.id_categorie) !== selectedCategory) return "";
        const params = new URLSearchParams({ arrival: av.a.value, departure: av.d.value, adults, children });
        if (c) params.set("room", roomId(c));
        const favorite = c && S.clientOptions.some(option => option.code_option === "favori" && String(option.id_categorie) === String(c.id_categorie));
        return `<article class="stay">${c?.image ? `<img src="${esc(c.image)}" alt="${esc(k)}">` : ""}<div><h3>${esc(k)}</h3><p class="meta">${g[k].n} chambre${g[k].n > 1 ? "s" : ""} libre${g[k].n > 1 ? "s" : ""} · ${eur2(g[k].p)} le séjour</p></div><div class="stay-act"><button class="obtn" type="button" data-fav-toggle="${c?.id_categorie}"${c ? "" : " disabled"}>${favorite ? "Retirer des favoris" : "Ajouter aux favoris"}</button><a class="obtn" href="booking.html?${params}">Réserver</a></div></article>`;
      }).join("")}</div>` : "<p>Aucune chambre libre sur ces dates.</p>";
      if (selectedCategory && !out.querySelector(".stay")) out.innerHTML = "<p>Aucune chambre de cette catégorie n'est libre sur ces dates.</p>";
    } catch (err) { out.textContent = err.message; } };
    if (av.a.value && av.d.value) av.requestSubmit ? av.requestSubmit() : av.dispatchEvent(new Event("submit", { cancelable: true, bubbles: true }));
  }
  const offerForm = $("#offer-reservation-form", main);
  if (offerForm) {
    const offer = [...S.activeOffers, ...S.loyaltyOffers, ...S.offers].find(item =>
      String(item.code_offre).toLowerCase() === offerForm.dataset.offerCode.toLowerCase());
    const categorySelect = offerForm.elements.namedItem("category");
    const quoteBox = $("#offer-quote", offerForm);
    const reserveButton = offerForm.querySelector('button[type="submit"]');
    let quotes = [];
    const showSelectedQuote = () => {
      const depositRate = Number(S.config?.taux_acompte);
      if (!Number.isFinite(depositRate) || depositRate < 0 || depositRate > 100) {
        quoteBox.innerHTML = `<p class="status on err" role="alert">Impossible de calculer l'acompte : le taux officiel de l'hôtel est indisponible.</p>`;
        reserveButton.disabled = true;
        return;
      }
      const selected = quotes.find(item => String(item.category.id_categorie) === categorySelect.value);
      if (!selected) {
        quoteBox.textContent = "Choisissez une catégorie disponible pour voir le tarif.";
        reserveButton.disabled = true;
        return;
      }
      const rate = Number(offer.taux_remise || 0);
      const discount = Math.round(selected.before * rate) / 100;
      const after = Math.round((selected.before - discount) * 100) / 100;
      const deposit = Math.round(after * depositRate) / 100;
      quoteBox.innerHTML = `<p>${selected.count} chambre${selected.count > 1 ? "s" : ""} disponible${selected.count > 1 ? "s" : ""} · ${esc(selected.category.libelle)}</p><dl class="facts"><dt>Prix avant remise</dt><dd>${eur2(selected.before)}</dd><dt>Avantage de l'offre</dt><dd>${rate ? `−${eur2(discount)} (${rate} %)` : esc(offer.description)}</dd><dt>Prix estimé après remise</dt><dd><strong>${eur2(after)}</strong></dd><dt>Acompte estimé (${depositRate} %)</dt><dd>${eur2(deposit)}</dd></dl>`;
      reserveButton.disabled = false;
    };
    const invalidateQuote = () => {
      quotes = [];
      categorySelect.disabled = true;
      categorySelect.innerHTML = `<option value="">Vérifiez les disponibilités après modification des dates ou voyageurs</option>`;
      reserveButton.disabled = true;
      quoteBox.textContent = "Relancez la recherche pour recalculer les tarifs.";
    };
    offerForm.querySelector("#offer-quote-button").onclick = async () => {
      const status = $("#offer-status", offerForm);
      const arrival = offerForm.elements.namedItem("arrival").value;
      const departure = offerForm.elements.namedItem("departure").value;
      const adults = Number(offerForm.elements.namedItem("adults").value);
      const children = Number(offerForm.elements.namedItem("children").value);
      if (!arrival || !departure || departure <= arrival || arrival < new Date().toISOString().slice(0, 10)) {
        say(status, "Choisissez des dates futures valides.", true);
        return;
      }
      const stayNights = nights(arrival, departure);
      if (stayNights > 30) {
        say(status, "Un séjour ne peut pas dépasser 30 nuits.", true);
        return;
      }
      if (stayNights < Number(offer.nuits_minimum ?? 1)) {
        say(status, `Cette offre exige au moins ${Number(offer.nuits_minimum ?? 1)} nuit${Number(offer.nuits_minimum ?? 1) > 1 ? "s" : ""}.`, true);
        return;
      }
      const lastNight = new Date(String(offer.date_fin).slice(0, 10) + "T12:00:00");
      lastNight.setDate(lastNight.getDate() + 1);
      if (arrival < String(offer.date_debut).slice(0, 10)
          || departure > lastNight.toISOString().slice(0, 10)) {
        say(status, `Les dates doivent respecter la validité de l'offre : ${fmtDate(offer.date_debut)} au ${fmtDate(offer.date_fin)}.`, true);
        return;
      }
      if (adults < 1 || children < 0) {
        say(status, "Indiquez un nombre de voyageurs valide.", true);
        return;
      }
      const checkButton = $("#offer-quote-button", offerForm);
      checkButton.disabled = true;
      say(status, "Vérification des disponibilités et de l'offre…");
      try {
        const params = new URLSearchParams({
          arrivee: arrival, depart: departure, personnes: String(adults + children)
        });
        const available = await api(`/disponibilites?${params}`, { auth: false });
        const grouped = new Map();
        available.forEach(item => {
          if (!grouped.has(item.categorie)) grouped.set(item.categorie, []);
          grouped.get(item.categorie).push(item);
        });
        const candidates = [...grouped.entries()].map(([name, rows]) => ({
          category: S.cats.find(item => item.libelle === name), rows
        })).filter(item => item.category);
        const checked = await Promise.all(candidates.map(async candidate => {
          const eligibleParams = new URLSearchParams({
            categorie: String(candidate.category.id_categorie), arrivee: arrival, depart: departure
          });
          const eligibleOffers = await api(`/offres-eligibles?${eligibleParams}`);
          const eligible = eligibleOffers.some(item =>
            String(item.code_offre).toLowerCase() === String(offer.code_offre).toLowerCase());
          const before = Number(candidate.rows[0].prix_total);
          if (eligible && (!Number.isFinite(before) || before < 0))
            throw new Error("Le tarif saisonnier retourné par le serveur est invalide.");
          return eligible ? {
            category: candidate.category, count: candidate.rows.length,
            before
          } : null;
        }));
        quotes = checked.filter(Boolean);
        categorySelect.innerHTML = quotes.length
          ? `<option value="">Choisir une catégorie</option>${quotes.map(item => `<option value="${item.category.id_categorie}">${esc(item.category.libelle)} · ${item.count} libre${item.count > 1 ? "s" : ""}</option>`).join("")}`
          : `<option value="">Aucune catégorie éligible sur ces dates</option>`;
        categorySelect.disabled = !quotes.length;
        categorySelect.value = "";
        showSelectedQuote();
        say(status, quotes.length
          ? "Disponibilités, conditions et tarifs confirmés par le serveur."
          : "Aucune chambre disponible pour cette offre, cette période ou votre solde de points.");
        if (quotes.length) status.className = "status on";
      } catch (error) {
        quotes = [];
        invalidateQuote();
        say(status, error.message, true);
      } finally {
        checkButton.disabled = false;
      }
    };
    categorySelect.addEventListener("change", showSelectedQuote);
    ["arrival", "departure", "adults", "children"].forEach(name =>
      offerForm.elements.namedItem(name).addEventListener("change", invalidateQuote));
    offerForm.onsubmit = async event => {
      event.preventDefault();
      const selected = quotes.find(item => String(item.category.id_categorie) === categorySelect.value);
      if (!selected) return say($("#offer-status", offerForm), "Vérifiez d'abord les disponibilités.", true);
      const guests = Number(offerForm.elements.namedItem("adults").value)
        + Number(offerForm.elements.namedItem("children").value);
      if (guests > Number(selected.category.capacite))
        return say($("#offer-status", offerForm),
          `Cette catégorie accueille ${selected.category.capacite} personne(s) au maximum.`, true);
      reserveButton.disabled = true;
      try {
        const reservation = await api("/reservations", { method: "POST", body: {
          id_categorie: selected.category.id_categorie,
          code_offre: offer.code_offre,
          date_arrivee: offerForm.elements.namedItem("arrival").value,
          date_depart: offerForm.elements.namedItem("departure").value,
          nb_adultes: Number(offerForm.elements.namedItem("adults").value),
          nb_enfants: Number(offerForm.elements.namedItem("children").value),
          nb_chambres: 1,
          remarques: offerForm.elements.namedItem("remarks")?.value?.trim() || null
        } });
        const id = Number(reservation.num_reservation);
        if (!Number.isSafeInteger(id) || id < 1) throw new Error("Le serveur n'a pas retourné la référence de réservation.");
        location.href = `reservations.html?created=${id}`;
      } catch (error) {
        say($("#offer-status", offerForm), error.message, true);
        reserveButton.disabled = false;
      }
    };
  }
}

/* dossier d'une réservation : détail, facture, modification, annulation */
const dlg = () => $("#dlg"), dbody = () => $("#dlg-body");
function dossier(r) {
  const c = catOf(r.id_categorie), f = invoiceOf(r), editable = ["en_attente", "confirmee"].includes(r.statut);
  const stay = stayOf(r);
  const balance = Number(stay?.reste_a_payer);
  const depositRate = Number(S.config?.taux_acompte);
  const deposit = Math.round(Number(r.montant_prevu) * depositRate) / 100;
  const paymentType = r.statut === "en_attente" && Number.isFinite(deposit) && deposit > 0
    ? "acompte"
    : stay && Number.isFinite(balance) && balance > 0 ? "solde" : null;
  const paymentAmount = paymentType === "acompte" ? deposit : balance;
  const paymentHistory = S.payments.filter(p => p.num_reservation === r.num_reservation).map(p =>
    `<li>${esc(p.type_paiement)} · ${eur2(p.montant)} · ${esc(p.mode_paiement)}${p.reference_transaction ? ` · Réf. ${esc(p.reference_transaction)}` : ""}${p.marque_carte ? ` · ${esc(p.marque_carte)} **** ${esc(p.quatre_derniers)}` : ""}</li>`
  ).join("");
  const paymentForm = paymentType ? `<section class="payment-simulation" aria-labelledby="payment-simulation-title">
<h3 id="payment-simulation-title">Paiement par carte — Simulation</h3>
<p>Montant calculé par le serveur : <strong>${eur2(paymentAmount)}</strong>. Cette simulation ne débite aucune carte et n'est pas un encaissement réel. N'utilisez pas votre carte bancaire réelle.</p>
<p class="meta">Carte de test acceptée : 4242 4242 4242 4242 · carte de test refusée : 4000 0000 0000 0002.</p>
<form id="simulated-payment" class="stack" data-type="${paymentType}">
<label>Numéro de carte de test<input name="numero_carte" type="text" inputmode="numeric" autocomplete="cc-number" maxlength="23" pattern="[0-9 -]{12,23}" required></label>
<label>Expiration<input name="expiration" type="month" autocomplete="cc-exp" required></label>
<label>Cryptogramme de test<input name="cvv" type="password" inputmode="numeric" autocomplete="cc-csc" minlength="3" maxlength="4" pattern="[0-9]{3,4}" required></label>
<button class="btn" type="submit">Simuler le paiement de ${eur2(paymentAmount)}</button>
<div class="status" id="pay-simulation-status" role="status" aria-live="polite"></div></form></section>` : "";
  return `<h2>${esc(c.libelle || "Réservation")} · n° ${r.num_reservation}</h2><p>${chip(r)}</p>
<dl class="facts"><dt>Arrivée</dt><dd>${fmtDate(r.date_arrivee)}</dd><dt>Départ</dt><dd>${fmtDate(r.date_depart)}</dd><dt>Personnes</dt><dd>${r.nb_adultes} adulte(s), ${r.nb_enfants} enfant(s)</dd><dt>Chambre attribuée</dt><dd>${r.num_chambre ? "n° " + r.num_chambre : "à l'arrivée"}</dd><dt>Montant prévu</dt><dd>${eur2(r.montant_prevu)}</dd>${r.remarques ? `<dt>Remarques</dt><dd>${esc(r.remarques)}</dd>` : ""}</dl>
${f ? `<h3>Facture n° ${f.num_facture}</h3><dl class="facts"><dt>Nuitées</dt><dd>${eur2(f.montant_nuitees)}</dd><dt>Services</dt><dd>${eur2(f.montant_services)}</dd><dt>TVA</dt><dd>${eur2(f.montant_tva)}</dd><dt>Taxe de séjour</dt><dd>${eur2(f.montant_taxe_sejour)}</dd><dt>Total TTC</dt><dd><b>${eur2(f.total_ttc)}</b></dd></dl>` : ""}
${paymentHistory ? `<h3>Paiements enregistrés</h3><ul>${paymentHistory}</ul>` : ""}${paymentForm}
<div class="bar2"><button class="btn ghost" type="button" id="prn">Imprimer / enregistrer la confirmation en PDF</button><button class="btn ghost" type="button" id="calendar-download">Ajouter à mon calendrier</button>${editable ? `<button class="btn ghost" type="button" data-edit>Modifier</button><button class="btn" type="button" data-cancel>Annuler la réservation</button>` : ""}</div><div class="status" id="dst" role="status"></div>`;
}
function openDossier(id) {
  const r = S.res.find(x => x.num_reservation === id); dbody().innerHTML = dossier(r); if (!dlg().open) dlg().showModal();
  const st = $("#dst", dbody());
  $("#prn", dbody()).onclick = () => {
    try { printReservation(r); } catch (error) { say(st, error.message, true); }
  };
  $("#calendar-download", dbody()).onclick = () => addReservationToCalendar(r);
  const paymentForm = $("#simulated-payment", dbody());
  if (paymentForm) paymentForm.onsubmit = async e => {
    e.preventDefault();
    const form = e.currentTarget;
    const status = $("#pay-simulation-status", dbody());
    if (!luhnOk(form.elements.namedItem("numero_carte").value)) {
      say(status, "Numéro de carte de test invalide.", true);
      return;
    }
    const button = form.querySelector('button[type="submit"]');
    button.disabled = true;
    try {
      const result = await api("/client/paiements", { method: "POST", body: {
        num_reservation: id,
        type_paiement: form.dataset.type,
        numero_carte: form.elements.namedItem("numero_carte").value,
        expiration: form.elements.namedItem("expiration").value,
        cvv: form.elements.namedItem("cvv").value
      } });
      await loadAll();
      show();
      openDossier(id);
      say($("#dst", dbody()),
        `Simulation réussie : ${eur2(result.montant)}. Aucun montant n'a été encaissé. Référence ${result.reference_transaction}.`);
    } catch (err) {
      say(status, err.message, true);
      form.reset();
    } finally {
      button.disabled = false;
    }
  };
  $("[data-cancel]", dbody())?.addEventListener("click", async () => {
    if (!confirm("Annuler cette réservation ?")) return;
    try { await api(`/reservations/${id}/annuler`, { method: "POST" }); await loadAll(); show(); openDossier(id); } catch (e) { say(st, e.message, true); }
  });
  $("[data-edit]", dbody())?.addEventListener("click", () => {
    const categoryOptions = S.cats.map(c => `<option value="${c.id_categorie}"${c.id_categorie === r.id_categorie ? " selected" : ""}>${esc(c.libelle)}</option>`).join("");
    dbody().innerHTML = `<h2>Modifier la réservation n° ${id}</h2><form id="ef" class="stack"><label>Catégorie<select name="category" required>${categoryOptions}</select></label><label>Arrivée<input type="date" name="a" value="${String(r.date_arrivee).slice(0, 10)}" required></label><label>Départ<input type="date" name="d" value="${String(r.date_depart).slice(0, 10)}" required></label><label>Chambres<input type="number" name="rooms" min="1" max="4" value="${r.nb_chambres || 1}" required></label><label>Adultes<input type="number" name="adults" min="1" max="16" value="${r.nb_adultes}" required></label><label>Enfants<input type="number" name="children" min="0" max="4" value="${r.nb_enfants}" required></label><button class="btn" type="submit">Enregistrer</button><div class="status" id="dst" role="status"></div></form>`;
    const f = $("#ef", dbody());
    f.onsubmit = async e => { e.preventDefault(); try { await api("/reservations/" + id, { method: "PUT", body: { id_categorie: +f.elements.namedItem("category").value, date_arrivee: f.elements.namedItem("a").value, date_depart: f.elements.namedItem("d").value, nb_chambres: +f.elements.namedItem("rooms").value, nb_adultes: +f.elements.namedItem("adults").value, nb_enfants: +f.elements.namedItem("children").value } }); await loadAll(); show(); openDossier(id); } catch (err) { say($("#dst", dbody()), err.message, true); } };
  });
}

let PANEL = "apercu";
let INFO_TAB = "personal";
const show = () => {
  $$("#nav a").forEach(a => a.dataset.panel === PANEL ? a.setAttribute("aria-current", "page") : a.removeAttribute("aria-current"));
  const main = $("#main"); main.dataset.panel = PANEL;
  const heroHtml = PANEL === "apercu" || PANEL === "aide" || PANEL === "infos" ? "" : hero(PANEL);
  const panelHtml = PANELS[PANEL]();
  main.innerHTML = heroHtml + (PANEL === "infos" ? panelHtml : panelHtml.replace(/^\s*<h1>[\s\S]*?<\/h1>/, ""));
  bind(PANEL);
  if (location.hash) $(location.hash)?.scrollIntoView?.();
};

async function account() {
  PANEL = document.body.dataset.panel || "apercu";
  const user = await me();
  if (user && user.role !== "client") {
    const target = location.pathname.toLowerCase().endsWith("/blanchisserie.html")
      ? "staff.html#laundry"
      : "staff.html";
    return location.replace(target);
  }
  S.user = user || {};
  $("#nav").innerHTML = NAV.map(([id, label]) => `<a href="${PAGE_OF[id]}" data-panel="${id}">${label}</a>`).join("") + `<button type="button" id="out" class="out">Se déconnecter</button>`;
  $("#out").onclick = () => { logout(); location.href = user ? "login.html" : "index.html"; };
  if (!user) {
    if (!["guides", "aide"].includes(PANEL)) {
      const returnTo = (location.pathname.split("/").pop() || "account.html") + location.search;
      return location.replace("login.html?next=" + encodeURIComponent(returnTo));
    }
    if (PANEL === "aide") {
      const [config, faq] = await Promise.allSettled([
        api("/configuration", { auth: false }), api("/faq", { auth: false })
      ]);
      if (config.status === "fulfilled") S.config = config.value;
      else S.feedbackErrors.configuration = config.reason.message;
      if (faq.status === "fulfilled") S.faq = faq.value;
      else S.feedbackErrors.faq = faq.reason.message;
    }
    $("#mname").textContent = "Bienvenue";
    const main = $("#main"); main.dataset.panel = PANEL;
    main.innerHTML = (PANEL === "aide" ? "" : hero(PANEL))
      + PANELS[PANEL]().replace(/^\s*<h1>[\s\S]*?<\/h1>/, "");
    bind(PANEL);
    return;
  }
  await loadAll();
  $("#mname").textContent = "Bonjour " + (user.prenom || "");
  $("#mtier").textContent = S.fid?.niveau || (S.feedbackErrors.loyalty ? "Indisponible" : "—");
  $("#p-reward").textContent = S.fid ? Number(S.fid.points).toLocaleString("fr-FR") : "—";
  const dts = $$(".pts dt"); if (dts[1]) { dts[1].textContent = "Séjours facturés"; $("#p-status").textContent = S.fid?.sejours_factures ?? "—"; } if (dts[2]) { dts[2].textContent = "Dépensé (€)"; $("#p-nights").textContent = S.fid ? Math.round(S.fid.total_depense) : "—"; }
  const close = () => dlg().open && dlg().close(); $("#dlg-x").onclick = close; dlg().addEventListener("click", e => { if (e.target === dlg()) close(); });
  show();
}

const run = { signup, verify, login, forgot, reset, account }[page];
if (run) Promise.resolve().then(run).catch(err => { console.error(err); say($("#status"), err.message || "Erreur inattendue. Actualisez la page.", true); });
