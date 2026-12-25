// Application principale : données via l'API Spring Boot / PostgreSQL (plus de Firebase).
document.head.insertAdjacentHTML("beforeend", '<link rel="stylesheet" href="luxury.css">');
if (document.body.dataset.page === "home") {
  document.head.insertAdjacentHTML("beforeend", '<link rel="stylesheet" href="brach.css">');
}
import { SITE, BEYOND, GUIDES } from "./data.js";
import { initClientMenu } from "./clientmenu.js";
import { api, session, me, fullName, loadRooms, quote, eur, eur2, esc as escH } from "./api.js";
import { bindSelectSearch } from "./select-search.js";
let hotel = {};
let hotelConfigError = null;
try { hotel = await api("/configuration", { auth: false }); }
catch (err) { hotelConfigError = err; console.error("[configuration hôtel]", err); }
const hotelName = hotel.nom || SITE.name;
const hotelAddress = [hotel.adresse, hotel.ville].filter(Boolean).join(", ");
const hotelPhone = String(hotel.telephone || "").trim();
const hotelEmail = String(hotel.email || "").trim();
const hotelHours = String(hotel.horaires || "").trim();
const hotelArrival = String(hotel.heure_arrivee || "").slice(0, 5).replace(":", " h ");
const hotelDeparture = String(hotel.heure_depart || "").slice(0, 5).replace(":", " h ");
const unverifiedContact = "Coordonnées officielles non confirmées.";
const whoami = async () => { const u = await me(); return u && { email: u.email, displayName: fullName(u), phone: u.telephone, role: u.role }; };
const $ = (s, r = document) => r.querySelector(s);
const page = document.body.dataset.page;
const offerBookingUrl = code => {
  const current = new URLSearchParams(location.search);
  const params = new URLSearchParams();
  for (const name of ["arrival", "departure", "adults", "children", "room"])
    if (current.has(name)) params.set(name, current.get(name));
  params.set("promo", code);
  return `booking.html?${params}`;
};
if (page === "home") {
  const hotelImages = $("#home-hotel-images");
  const roomImages = $("#home-room-images");
  try {
    const rooms = await loadRooms();
    if (hotelImages) hotelImages.innerHTML = `<img src="images/v4/home-salon.jpg" alt="Salon lumineux de la maison" loading="lazy">`;
    if (roomImages) {
      const seen = new Set();
      const distinct = rooms.filter(room => room.image && !seen.has(room.image) && seen.add(room.image)).slice(0, 2);
      roomImages.innerHTML = distinct.length
        ? distinct.map(room => `<img src="${escH(room.image)}" alt="${escH(room.name)}" loading="lazy">`).join("")
        : `<p class="meta">Les chambres sont momentanément indisponibles.</p>`;
    }
    const roomSelect = $("#hb-room");
    if (roomSelect) roomSelect.innerHTML = `<option value="">Toutes les chambres</option>`
      + rooms.map(room => `<option value="${escH(room.id)}">${escH(room.name)}</option>`).join("");
  } catch (err) {
    for (const target of [hotelImages, roomImages]) {
      if (target) target.innerHTML = `<p class="status on err" role="alert">Impossible de présenter les chambres : ${escH(err.message)}</p>`;
    }
  }
  void renderFaq($("#home-faq .home-faq-list"), item => {
    const question = String(item.question || "");
    return !/code|promo/i.test(question) && /arriv|départ|annul|réserv/i.test(question);
  }, 3);
}

if (page === "home") {
  document.getElementById("site-footer")?.remove();
  document.getElementById("guides")?.remove();
}
const here = location.pathname.split("/").pop() || "index.html";
const isLegalPage = /^(mentions-legales|cgv|confidentialite)\.html$/.test(here);
const publicAddress = isLegalPage
  ? `<span class="muted">${unverifiedContact}</span>`
  : (hotelAddress ? escH(hotelAddress) : `<span class="muted">${unverifiedContact}</span>`);
const publicPhone = isLegalPage
  ? `<span class="muted">${unverifiedContact}</span>`
  : hotelPhone ? `<a href="tel:${encodeURIComponent(hotelPhone)}">${escH(hotelPhone)}</a>` : `<span class="muted">${unverifiedContact}</span>`;
const publicEmail = isLegalPage
  ? `<span class="muted">${unverifiedContact}</span>`
  : hotelEmail ? `<a href="mailto:${encodeURIComponent(hotelEmail)}">${escH(hotelEmail)}</a>` : `<span class="muted">${unverifiedContact}</span>`;
const configNotice = hotelConfigError
  ? `<p class="status on err" role="alert">Coordonnées indisponibles : ${escH(hotelConfigError.message)}</p>`
  : "";
if (page === "home") {
  const place = hotelAddress || String(hotel.ville || "").trim();
  const mapPlace = [String(hotel.ville || "").trim() || place, "France"].filter(Boolean).join(", ");
  document.title = [hotelName, place].filter(Boolean).join(" | ");
  const description = document.querySelector('meta[name="description"]');
  if (description) description.content = [hotelName, place].filter(Boolean).join(" — ");
  const heroTitle = $(".home-hero h1");
  if (heroTitle) heroTitle.textContent = hotelName;
  const heroLead = $(".home-hero .hero-in > p:not(.brach-kicker)");
  if (heroLead) heroLead.textContent = "Une maison ouverte sur Paris";
  const serviceFigure = $("#hotel-figures li:nth-child(3)");
  if (serviceFigure) serviceFigure.innerHTML = `<b id="service-count">—</b><span>prestations disponibles</span>`;
  $(".hero-ideas .ideas-btn")?.remove();
  const unsupportedPromises = $("#cta .sec-head p");
  if (unsupportedPromises) unsupportedPromises.textContent = "Pour toute demande, contactez la réception ou consultez votre espace client.";
  const facts = $("#infos .facts");
  if (facts) facts.innerHTML = `
    <dt>Adresse</dt><dd data-hotel-address></dd>
    <dt>Téléphone</dt><dd data-hotel-phone></dd>
    <dt>Courriel</dt><dd data-hotel-email></dd>
    <dt>Arrivée</dt><dd data-hotel-arrival></dd>
    <dt>Départ</dt><dd data-hotel-departure></dd>
    <dt>Horaires</dt><dd data-hotel-hours></dd>`;
  const missingDetails = [];
  const fillLocationText = (selector, value, example, label) => {
    const target = $(selector);
    if (!target) return;
    if (value) target.textContent = value;
    else {
      target.textContent = `Exemple à remplacer : ${example}`;
      missingDetails.push(label);
    }
  };
  const fillLocationLink = (selector, value, protocol, example, label) => {
    const target = $(selector);
    if (!target) return;
    if (value) {
      const link = document.createElement("a");
      link.href = protocol + encodeURIComponent(value);
      link.textContent = value;
      target.replaceChildren(link);
    } else {
      target.textContent = `Exemple à remplacer : ${example}`;
      missingDetails.push(label);
    }
  };
  fillLocationText("#home-hotel-name", hotel.nom, "Nom de l’hôtel", "Nom");
  fillLocationText("#home-hotel-address", hotel.adresse ? hotelAddress : "", "Adresse postale", "Adresse");
  if (!hotel.adresse) missingDetails.push("Adresse postale");
  fillLocationLink("#home-hotel-phone", hotelPhone, "tel:", "+33 1 00 00 00 00", "Téléphone");
  fillLocationLink("#home-hotel-email", hotelEmail, "mailto:", "contact@example.com", "E-mail");
  const map = $("#home-map");
  const mapLink = $("#home-map-link");
  if (mapPlace && map && mapLink) {
    const embed = new URL("https://www.google.com/maps");
    embed.searchParams.set("q", mapPlace);
    embed.searchParams.set("output", "embed");
    map.src = embed.href;
    const link = new URL("https://www.google.com/maps/search/");
    link.searchParams.set("api", "1");
    link.searchParams.set("query", mapPlace);
    mapLink.href = link.href;
    mapLink.hidden = false;
  } else if (map) {
    map.parentElement.hidden = true;
    missingDetails.push("localisation");
  }
  const locationNote = $("#home-location-note");
  if (locationNote && missingDetails.length) {
    locationNote.textContent = `Informations manquantes dans la base : ${[...new Set(missingDetails)].join(", ")}. Les champs marqués « Exemple à remplacer » sont des valeurs fictives; la carte n’est affichée que si une localisation est disponible.`;
    locationNote.classList.add("on");
  }
}
// Les formulaires enregistrent une demande; aucun abonnement n'est activé ici.
async function saveContactRequest(data) {
  await api("/contact", {
    method: "POST", auth: false,
    body: {
      nom: data.name, email: data.email, message: data.message,
      type: data.type || "contact",
      ...(data.eventId ? { event_id: data.eventId } : {}),
      ...(data.consentement === true ? { consentement: true } : {})
    }
  });
}
function status(el, msg, err) { el.textContent = msg; el.className = "status on" + (err ? " err" : ""); }
const dateLabel = value => new Date(String(value).slice(0, 10) + "T12:00:00")
  .toLocaleDateString("fr-FR", { day: "numeric", month: "long", year: "numeric" });
async function renderEvents(target, limit = Infinity) {
  if (!target) return;
  try {
    const events = (await api("/evenements", { auth: false }))
      .filter(event => !/fictif|démonstration/i.test(String(event.description || "")));
    target.innerHTML = events.length
      ? events.slice(0, limit).map(event => `<article class="ed">
          <div class="ed-img"${event.image_url ? "" : " hidden"}>${event.image_url ? `<img src="${escH(event.image_url)}" alt="${escH(event.image_alt || event.titre)}" loading="lazy" onerror="this.closest('.ed-img').hidden=true">` : ""}</div>
          <div class="ed-txt"><p class="eyebrow">${escH(dateLabel(event.date_evenement))}</p><h3>${escH(event.titre)}</h3>
          <p>${escH(event.description)}</p><a class="obtn" href="contact.html?event=${encodeURIComponent(event.id_evenement)}&title=${encodeURIComponent(event.titre)}">S'inscrire</a></div>
        </article>`).join("")
      : `<p class="meta">Aucun rendez-vous à venir n’est publié pour le moment.</p>`;
  } catch (err) {
    target.innerHTML = `<p class="status err" role="alert">Impossible de charger les événements : ${escH(err.message)}</p>`;
  }
}
async function renderFaq(target, include = () => true, limit = 4) {
  if (!target) return;
  try {
    const questions = (await api("/faq", { auth: false })).filter(include).slice(0, limit);
    target.innerHTML = questions.length
      ? `<div class="home-faq-list">${questions.map(item => `<details><summary>${escH(item.question)}</summary><p class="muted">${escH(item.reponse)}</p></details>`).join("")}</div>`
      : `<p class="meta">Nous vous renseignons volontiers depuis la page <a href="contact.html">Contact</a>.</p>`;
  } catch (err) {
    target.innerHTML = `<p class="status err" role="alert">Impossible de charger les réponses : ${escH(err.message)}</p>`;
  }
}

// En-tête et pied de page communs
const links = [["index.html#hotel", "Hôtel"], ["rooms.html", "Chambres & Suites"], ["restaurant.html", "Restaurant & Bars"], ["spa.html", "Spa & Bien-être"], ["blanchisserie-maison.html", "Blanchisserie"], ["guides.html", "Paris & Guides"], ["contact.html", "Contact"]];
const currentHref = here === "index.html" ? "index.html" : here;
const globe = `<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4" aria-hidden="true"><circle cx="12" cy="12" r="9.5"/><path d="M2.5 12h19M12 2.5c3 3 3 16 0 19M12 2.5c-3 3-3 16 0 19"/></svg>`;
document.body.insertAdjacentHTML("afterbegin", `<header class="top${page === "home" ? " home" : ""}"><div class="hbar">
<button type="button" class="burger" aria-expanded="false" aria-controls="menu" aria-label="Ouvrir le menu"><span></span><span></span><span></span></button>
<a class="logo" href="index.html">${escH(hotelName)}<small>${escH(hotel.ville || "")}</small></a>
<div class="hright"><span class="lang">${globe} Français</span><div id="acc-host" class="acc-host"></div><a class="rbtn" href="booking.html">Réserver</a></div></div>
<nav class="main" aria-label="Navigation principale">${links.map(([h, t]) => `<a href="${h}"${h === "spa.html" ? ' class="menu-separator" data-menu-separator="spa"' : h === "blanchisserie-maison.html" ? ' class="menu-separator" data-menu-separator="blanchisserie"' : ""}${h.split("#")[0] === currentHref ? ' aria-current="page"' : ""}>${t}</a>`).join("")}</nav></header>
<div class="menu" id="menu" role="dialog" aria-modal="true" aria-label="Menu"><div class="drawer">
<button class="menu-close" type="button">✕&nbsp; Fermer</button>
<div class="d-main">
<details><summary>${escH(hotelName)}</summary><a href="index.html">Accueil</a><a href="index.html#hotel">L'hôtel</a><a href="rooms.html">Chambres &amp; Suites</a></details>
<details><summary>Table &amp; bien-être</summary><a href="restaurant.html">Restaurant &amp; Bars</a><a class="menu-separator" href="spa.html">Spa &amp; Bien-être</a><a class="menu-separator" href="blanchisserie-maison.html">Blanchisserie</a></details>
<details><summary>À vivre</summary><a href="guides.html">Paris &amp; Guides</a></details>
</div>
<div class="d-sub"><a href="contact.html">Contact</a><a href="contact.html">Accès &amp; quartier</a><a href="booking.html">Réserver un séjour</a><a href="account.html">Mon espace</a><a href="login.html">Connexion</a><a href="signup.html">Créer un compte</a><a href="index.html#home-faq">Questions fréquentes</a><a href="mentions-legales.html">Mentions légales</a><a href="cgv.html">Conditions de vente</a><a href="confidentialite.html">Confidentialité</a></div>
<div class="d-col"><a href="index.html">›&nbsp;&nbsp; ${escH(hotelName)}</a></div>
<p class="d-lang">${globe} Français <span aria-hidden="true">⌃</span></p></div></div>`);
const ico = {
  ig: `<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.3" cy="6.7" r="1" fill="currentColor"/></svg>`,
  fb: `<svg width="22" height="22" viewBox="0 0 24 24" fill="currentColor"><path d="M13.5 21v-8h2.7l.4-3.2h-3.1V7.8c0-.9.3-1.5 1.600-1.500h1.700V3.400c-.3 0-1.300-.1-2.400-.1-2.400 0-4 1.400-4 4.100v2.400H7.700V13h2.700v8z"/></svg>`,
  in: `<svg width="22" height="22" viewBox="0 0 24 24" fill="currentColor"><path d="M4.500 8.800h3.300V20H4.500zM6.100 3.600a1.900 1.900 0 1 1 0 3.800 1.900 1.900 0 0 1 0-3.800zM9.800 8.800H13v1.500c.5-.9 1.600-1.800 3.300-1.800 3.400 0 4 2.200 4 5.100V20H17v-5.600c0-1.300 0-3-1.900-3s-2.100 1.400-2.100 2.900V20H9.800z"/></svg>`
};
const socialLink = (key, label, icon) => {
  const raw = String(hotel[key] || "").trim();
  if (!raw) return "";
  try {
    const url = new URL(raw);
    if (url.protocol !== "https:" && url.protocol !== "http:") return "";
    return `<a href="${escH(url.href)}" target="_blank" rel="noopener noreferrer" aria-label="${label}">${icon}</a>`;
  } catch { return ""; }
};
const socialLinks = [
  socialLink("instagram_url", "Instagram", ico.ig),
  socialLink("facebook_url", "Facebook", ico.fb),
  socialLink("linkedin_url", "LinkedIn", ico.in)
].filter(Boolean).join("");
if (!document.getElementById("site-footer")) { document.body.insertAdjacentHTML("beforeend", `<footer class="ft"><div class="wide">
<div class="ft-tiles">
<a href="restaurant.html"><img src="images/v3/rest-kitchen.jpg" alt="Cuisine ouverte" loading="lazy"><span>Restaurant &amp; Bars</span></a>
<a href="spa.html"><img src="images/v3/spa-pool.jpg" alt="Spa" loading="lazy"><span>Spa &amp; Bien-être</span></a>
${page === "laundry-public" ? "" : '<a href="blanchisserie-maison.html"><img src="images/v4/home-laundry.jpg" alt="Blanchisserie" loading="lazy"><span>Blanchisserie</span></a>'}
</div>
<div class="ft-cols">
<div><h4>${escH(hotelName)}</h4><p>${publicAddress}<br>${publicPhone}<br>${publicEmail}</p>${configNotice}</div>
<div><h4>Découvrir</h4><p><a href="rooms.html">Chambres &amp; Suites</a><br><a href="restaurant.html">Restaurant &amp; Bars</a><br><a href="spa.html">Spa &amp; Bien-être</a><br><br><a href="contact.html">Contact</a><br><a href="credits-photos.html">Crédits photos</a><br><a href="mentions-legales.html">Mentions légales</a></p></div>
<div><h4>Newsletter</h4><p class="up">Demandez à recevoir les actualités de la maison.</p>
<form id="news" class="news" novalidate><div class="news-row"><input type="email" name="email" placeholder="Votre adresse e-mail" aria-label="Votre adresse e-mail" required><button type="submit">Envoyer</button></div>
<label class="chk"><input type="checkbox" name="ok" required> J’accepte que ma demande d’inscription soit enregistrée.</label><p class="status" id="news-status" role="status"></p></form></div>
</div><p class="ft-copy">© ${new Date().getFullYear()} ${escH(hotelName)}.</p></div></footer>`); }

for (const [selector, value, fallback] of [
  ["[data-hotel-address]", hotelAddress, unverifiedContact],
  ["[data-hotel-phone]", hotelPhone, unverifiedContact],
  ["[data-hotel-email]", hotelEmail, unverifiedContact],
  ["[data-hotel-hours]", hotelHours, "Horaires à confirmer"],
  ["[data-hotel-arrival]", hotelArrival ? `Dès ${hotelArrival}` : "", "Horaire d'arrivée à confirmer"],
  ["[data-hotel-departure]", hotelDeparture ? `Avant ${hotelDeparture}` : "", "Horaire de départ à confirmer"]
]) {
  document.querySelectorAll(selector).forEach(el => { el.textContent = value || fallback; });
}
document.querySelectorAll("[data-hotel-config-error]").forEach(el => {
  if (!hotelConfigError) return;
  el.textContent = `Coordonnées indisponibles : ${hotelConfigError.message}`;
  el.classList.add("status", "on", "err");
  el.setAttribute("role", "alert");
});

initClientMenu($("#acc-host"));
const burger = $(".burger"), menu = $("#menu");
const setMenu = o => { menu.classList.toggle("open", o); burger.setAttribute("aria-expanded", o); document.documentElement.style.overflow = o ? "hidden" : ""; };
burger.onclick = () => setMenu(!menu.classList.contains("open"));
$(".menu-close").onclick = () => setMenu(false);
menu.addEventListener("click", e => { if (e.target === menu) setMenu(false); });
menu.addEventListener("click", e => { if (e.target.closest("a")) setMenu(false); });
document.addEventListener("keydown", e => { if (e.key === "Escape") setMenu(false); });
const hdr = $("header.top"), onScroll = () => hdr.classList.toggle("scrolled", scrollY > 40);
onScroll(); addEventListener("scroll", onScroll, { passive: true });

// Barre de réservation de l'accueil : adultes + enfants => nombre de personnes (max 4)
const hb = $("#hb");
if (hb) {
  const today = new Date().toISOString().slice(0, 10);
  const statusBox = $("#hb-status");
  const setStatus = (message, error = false) => {
    if (!statusBox) return;
    statusBox.textContent = message;
    statusBox.style.color = error ? "#b00020" : "";
  };
  hb.arrival.min = hb.departure.min = today;
  hb.arrival.addEventListener("change", () => { hb.departure.min = hb.arrival.value || today; });
  let roomsReady = false;
  loadRooms().then(list => {
    hb.room.innerHTML = `<option value="">Toutes les chambres</option>` + list.map(r => `<option value="${r.id}">${escH(r.name)}</option>`).join("");
    const roomSearch = $("#hb-room-search");
    if (roomSearch) bindSelectSearch(roomSearch, hb.room, list, {
      valueOf: r => r.id, labelOf: r => r.name, placeholder: "Toutes les chambres"
    });
    roomsReady = true;
  }).catch(err => {
    hb.room.innerHTML = `<option value="">Indisponible : ${escH(err.message)}</option>`;
    hb.room.disabled = true;
    setStatus("Les chambres ne peuvent pas être chargées pour le moment.", true);
  });
  hb.addEventListener("submit", e => {
    e.preventDefault();
    if (!roomsReady) {
      setStatus("Les chambres sont encore en cours de chargement. Réessayez dans un instant.", true);
      return;
    }
    if (!hb.arrival.value || !hb.departure.value) {
      setStatus("Choisissez une date d'arrivée et une date de départ.", true);
      return;
    }
    if (hb.departure.value <= hb.arrival.value) {
      setStatus("La date de départ doit être après la date d'arrivée.", true);
      return;
    }
    const params = new URLSearchParams({
      arrival: hb.arrival.value,
      departure: hb.departure.value,
      adults: hb.adults.value,
      children: hb.children.value
    });
    if (hb.room.value) params.set("room", hb.room.value);
    location.href = `booking.html?${params.toString()}`;
  });
}

// Une demande newsletter est enregistrée, mais aucun envoi ni désabonnement n'est déclenché.
const nf = $("#news");
nf.addEventListener("submit", async e => {
  e.preventDefault();
  const s = $("#news-status"), email = nf.email.value.trim();
  if (!nf.email.checkValidity() || !email) return status(s, "Merci d'indiquer une adresse e-mail valide.", true);
  if (!nf.ok.checked) return status(s, "Merci de cocher la case de consentement.", true);
  try { await saveContactRequest({ name: "", email, message: "Consentement à la newsletter", type: "newsletter", consentement: true }); nf.reset(); status(s, "Votre consentement est enregistré. Aucun courriel automatique n'est envoyé par ce site."); }
  catch (err) { status(s, err.message || "Inscription impossible pour le moment.", true); }
});

const roomCard = r => `<article class="card"><a href="room.html?id=${encodeURIComponent(r.id)}"><img src="${escH(r.image)}" alt="${escH(r.name)}" loading="lazy"></a><h3>${escH(r.name)}</h3>
<p class="meta">${r.size} m² · jusqu'à ${r.capacity} personnes</p><p>${escH(r.desc || "")}</p>
${r.equipments.length ? `<ul>${r.equipments.map(e => `<li>${escH(e.libelle)}${Number(e.quantite) > 1 ? ` · ${e.quantite}` : ""}</li>`).join("")}</ul>` : ""}
<div class="foot"><span class="meta">À partir de ${eur2(r.price)} / nuit</span><a class="btn ghost" href="room.html?id=${r.id}">Découvrir</a></div></article>`;

const roomEd = (r, i) => `<article class="ed${i % 2 ? " rev" : ""}"><a class="ed-img" href="room.html?id=${encodeURIComponent(r.id)}"><img src="${escH(r.image)}" alt="${escH(r.name)}" loading="lazy"></a>
<div class="ed-txt"><p class="eyebrow">${r.size} m² · jusqu'à ${r.capacity} personnes</p><h3>${escH(r.name)}</h3><p>${escH(r.desc || "")}</p>
${r.equipments.length ? `<ul class="tags">${r.equipments.map(e => `<li>${escH(e.libelle)}${Number(e.quantite) > 1 ? ` · ${e.quantite}` : ""}</li>`).join("")}</ul>` : ""}
<p class="meta">À partir de ${eur2(r.price)} / nuit · le tarif exact est calculé selon vos dates.</p><div class="bar"><a class="obtn" href="room.html?id=${r.id}">Découvrir</a><a class="obtn" href="booking.html?room=${r.id}">Réserver</a></div></div></article>`;

if (page === "rooms") {
  try {
    const rooms = await loadRooms(), isSuite = r => /suite/i.test(r.name);
    const params = new URLSearchParams(location.search);
    let initial = rooms;
    if (params.has("min")) initial = initial.filter(r => r.size >= Number(params.get("min")));
    if (params.get("type") === "suite") initial = initial.filter(isSuite);
    if (params.has("capacity")) initial = initial.filter(r => r.capacity >= Number(params.get("capacity")));
    const draw = list => {
      const ch = list.filter(r => !isSuite(r)), su = list.filter(isSuite);
      $("#rooms-grid").innerHTML = ch.length ? ch.map(roomEd).join("") : "<p>Aucune chambre ne correspond. Essayez un autre nombre de personnes.</p>";
      $("#suites-grid").innerHTML = su.length ? su.map(roomEd).join("") : "<p>Aucune suite ne correspond à ce nombre de personnes.</p>";
    };
    if (params.has("capacity")) $("#cap").value = params.get("capacity");
    draw(initial);
    const place = hotelAddress || String(hotel.ville || "").trim();
    document.title = `Chambres & Suites · ${hotelName}`;
    const eyebrow = $(".room-catalog-hero .eyebrow");
    if (eyebrow) eyebrow.textContent = place || hotelName;
    const catalogImage = $(".room-catalog-image");
    if (catalogImage && rooms[0]) {
      catalogImage.src = rooms[0].image;
      catalogImage.alt = rooms[0].name;
    }
    const intro = $("#rooms-intro-summary");
    if (intro) {
      const suites = rooms.filter(isSuite).length;
      intro.textContent = `${rooms.length} chambres et suites vous accueillent${suites ? `, dont ${suites} suites` : ""}. Consultez chaque fiche pour découvrir ses équipements et choisir vos dates.`;
    }
    void renderRoomPageSections(rooms);
    $("#cap").addEventListener("change", e => {
      const capacity = Number(e.target.value);
      let list = rooms;
      if (params.has("min")) list = list.filter(r => r.size >= Number(params.get("min")));
      if (params.get("type") === "suite") list = list.filter(isSuite);
      draw(list.filter(r => r.capacity >= capacity));
    });
  } catch (err) {
    $("#rooms-grid").innerHTML = `<p class="status err" role="alert">Impossible de charger les chambres : ${escH(err.message)}</p>`;
    $("#suites-grid").replaceChildren();
  }
}

if (page === "events") void renderEvents($("#event-list"));

async function renderRoomPageSections(rooms) {
  const packageTarget = $("#rooms-packages"), serviceTarget = $("#rooms-services");
  try {
    const [packages, services] = await Promise.all([
      api("/forfaits", { auth: false }),
      api("/services", { auth: false })
    ]);
    if (packageTarget) {
      const packageSection = $("#experiences");
      if (!packages.length) {
        if (packageSection) packageSection.hidden = true;
      } else {
        const imageForType = {
          chambre: rooms[0]?.image,
          reception: "images/v4/home-salon.jpg",
          restaurant: "images/v4/home-restaurant.jpg",
          spa: "images/v4/home-spa.jpg",
          blanchisserie: "images/v4/home-laundry.jpg"
        };
        const featured = packages[0], featuredType = featured.services?.[0]?.type_service;
        const image = imageForType[featuredType] || rooms[0]?.image;
        packageTarget.innerHTML = `<article class="ed">
          <div class="ed-img"><img src="${escH(image)}" alt="${escH(featured.libelle)}" loading="lazy"></div>
          <div class="ed-txt"><p class="eyebrow">Forfait proposé par la maison</p><h3>${escH(featured.libelle)}</h3>
          <p>${escH(featured.description || "")}</p>
          <p class="price">${eur(featured.prix)}</p>
          ${featured.services?.length ? `<ul class="tags">${featured.services.map(service => `<li>${escH(service.libelle)} · ${service.quantite_incluse}</li>`).join("")}</ul>` : ""}
          <a class="obtn" href="booking.html?package=${encodeURIComponent(featured.id_forfait)}">Choisir ce forfait</a></div></article>
          <div class="room-package-list">${packages.slice(1).map(item => `<article class="room-package">
            <h3>${escH(item.libelle)}</h3><p>${escH(item.description || "")}</p><p class="price">${eur(item.prix)}</p>
            ${item.services?.length ? `<ul>${item.services.map(service => `<li>${escH(service.libelle)} · ${service.quantite_incluse}</li>`).join("")}</ul>` : ""}
            <a class="obtn" href="booking.html?package=${encodeURIComponent(item.id_forfait)}">Choisir ce forfait</a>
          </article>`).join("")}</div>`;
      }
    }
    if (serviceTarget) {
      const serviceLinks = {
        chambre: ["Services en chambre", "rooms.html#services"],
        reception: ["Réception", "contact.html"],
        restaurant: ["Restaurant", "restaurant.html"],
        spa: ["Spa", "spa.html"],
        blanchisserie: ["Blanchisserie", "blanchisserie-maison.html"]
      };
      const grouped = new Map();
      for (const service of services) {
        const items = grouped.get(service.type_service) || [];
        items.push(service);
        grouped.set(service.type_service, items);
      }
      serviceTarget.innerHTML = services.length
        ? [...grouped.entries()].map(([type, items]) => `<section class="room-service-group">
            <h3>${escH(serviceLinks[type]?.[0] || type)}</h3>
            <div class="room-service-list">${items.map(item => `<article class="room-service">
              <span>${escH(item.libelle)}</span><strong>${eur(item.prix_unitaire)}</strong>
            </article>`).join("")}</div>
            ${serviceLinks[type] ? `<a class="obtn" href="${serviceLinks[type][1]}">En savoir plus</a>` : ""}
          </section>`).join("")
        : `<p class="meta">Aucun service disponible n’est publié pour le moment.</p>`;
    }
  } catch (err) {
    for (const target of [packageTarget, serviceTarget]) {
      if (target) target.innerHTML = `<p class="status err" role="alert">Impossible de charger ces données : ${escH(err.message)}</p>`;
    }
  }
}

async function renderCards(target, rubriques) {
  if (!target) return;
  try {
    const items = await api("/cartes", { auth: false });
    const titles = { restaurant: "Restaurant", bar: "Bar", patisserie: "Pâtisserie", spa: "Soins du Spa" };
    target.innerHTML = rubriques.map(rubrique => {
      const matching = items.filter(item => item.rubrique === rubrique);
      return `<section class="carte-section" id="${rubrique}-carte" aria-labelledby="titre-carte-${rubrique}">
        <div class="carte-heading"><h3 id="titre-carte-${rubrique}">${titles[rubrique]}</h3>
        ${matching.length ? `<div class="pdf-actions"><a class="obtn" href="/api/cartes/${rubrique}.pdf" target="_blank" rel="noopener">Ouvrir le PDF</a>
        <a class="text-link" href="/api/cartes/${rubrique}.pdf?download=true">Télécharger</a></div>` : ""}</div>
        ${matching.length ? matching.map(item => `<div class="row"><span><strong>${escH(item.libelle)}</strong><small>${escH(item.description)}</small></span><strong>${eur(item.prix)}</strong></div>`).join("") : `<p class="meta">Aucun article publié pour le moment.</p>`}
      </section>`;
    }).join("");
  } catch (err) {
    target.innerHTML = `<p class="status err" role="alert">Impossible de charger les cartes : ${escH(err.message)}</p>`;
  }
}

async function renderSpaServices(target) {
  if (!target) return;
  try {
    const spa = await api("/spa/catalogue", { auth: false });
    target.innerHTML = spa.length
      ? `<p class="spa-validation-note">Les prestations ci-dessous sont celles du catalogue hôtelier. Les informations tarifaires, durées et disponibilités non validées restent indiquées « à confirmer ».</p>
        <div class="spa-services-grid">${spa.map(service => {
          const label = String(service.libelle || "");
          const normalized = label.toLocaleLowerCase("fr");
          const imageUrl = String(service.image_url || "").toLocaleLowerCase("fr");
          const image = /visage/.test(normalized) ? "images/spa/soin-visage.jpg"
            : /corps|massage/.test(normalized) ? "images/spa-care-massage.jpg"
            : /hammam|sauna/.test(normalized) ? "images/v3/spa-hammam.jpg"
            : /piscine/.test(normalized) ? "images/v4/home-spa.jpg"
            : /sport|gym/.test(`${normalized} ${imageUrl}`) ? "images/spa/espace-sport.jpg"
            : "images/v4/home-spa.jpg";
          const confirmed = service.reservable === true;
          const description = service.conditions || "Description à confirmer";
          const price = service.prix_unitaire == null ? "À confirmer" : `${eur(service.prix_unitaire)} / personne`;
          const nameDuration = label.match(/(\d{1,3})\s*(?:min(?:ute)?s?|minutes)/i);
          const duration = service.duree_minutes != null
            ? `${service.duree_minutes} min`
            : nameDuration ? `${nameDuration[1]} min` : "À confirmer";
          const hours = confirmed && service.heure_ouverture && service.heure_fermeture
            ? `${String(service.heure_ouverture).slice(0, 5)} – ${String(service.heure_fermeture).slice(0, 5)}`
            : "À confirmer";
          const action = confirmed
            ? `<a class="obtn spa-action" href="spa.html#carte-soins">Réserver</a>`
            : `<button class="obtn spa-action" type="button" disabled>Réservation bientôt disponible</button>`;
          return `<article class="card spa-service-card"><img src="${escH(image)}" alt="${escH(label)}" loading="lazy">
            <div class="spa-service-copy"><p class="eyebrow">MAISON AUREL · SPA</p><h3>${escH(label)}</h3>
              <p>${escH(description)}</p>
              <dl class="spa-service-facts"><div><dt>Durée</dt><dd>${escH(duration)}</dd></div>
                <div><dt>Tarif</dt><dd>${escH(price)}</dd></div><div><dt>Disponibilité</dt><dd>${escH(hours)}</dd></div></dl>
              ${action}</div></article>`;
        }).join("")}</div>`
      : `<p class="meta">Aucune prestation spa n’est publiée dans le catalogue.</p>`;
    renderSpaInstallations(spa);
  } catch (err) {
    target.innerHTML = `<p class="status err" role="alert">Impossible de charger les prestations : ${escH(err.message)}</p>`;
    const installations = $("#spa-installations");
    if (installations) installations.innerHTML = `<p class="status err" role="alert">Impossible de charger les espaces : ${escH(err.message)}</p>`;
  }
}

function renderSpaInstallations(services) {
  const target = $("#spa-installations");
  if (!target) return;
  const available = services.map(item => String(item.libelle || ""));
  const facilities = [
    { match: /hammam|sauna/i, title: "Hammam & sauna", image: "images/v3/spa-hammam.jpg", alt: "Espace hammam et sauna",
      text: "Le catalogue de l’hôtel répertorie l’accès au hammam et au sauna. Les horaires et conditions d’accès restent à confirmer tant que leur configuration n’est pas validée." },
    { match: /piscine/i, title: "La piscine", image: "images/v4/home-spa.jpg", alt: "Bassin intérieur lumineux",
      text: "L’accès à la piscine figure dans le catalogue. L’équipe confirme les informations pratiques et les créneaux avant l’ouverture des réservations." }
  ].filter(facility => available.some(label => facility.match.test(label)));
  target.innerHTML = facilities.length
    ? facilities.map(facility => `<article class="spa-installation"><img src="${escH(facility.image)}" alt="${escH(facility.alt)}" loading="lazy"><div><p class="eyebrow">Espaces de la maison</p><h3>${escH(facility.title)}</h3><p>${escH(facility.text)}</p></div></article>`).join("")
    : `<p class="meta">Aucun espace bien-être n’est renseigné dans le catalogue.</p>`;
}

async function renderSpaClientRequests(target) {
  if (!target) return;
  if (!session.get()?.token) {
    target.innerHTML = `<p class="meta">Connectez-vous pour consulter vos demandes spa. <a href="login.html?next=spa.html%23mon-espace">Connexion à l’espace client</a></p>`;
    return;
  }
  try {
    const user = await me();
    if (!user || user.role !== "client") {
      target.innerHTML = `<p class="meta">Le suivi des demandes spa est réservé à l’espace client.</p>`;
      return;
    }
    const rows = await api("/spa/reservations");
    const labels = { demandee: "En attente", confirmee: "Confirmée", en_cours: "En cours", terminee: "Terminée", annulee: "Annulée" };
    if (!rows.length) {
      target.innerHTML = `<p class="meta">Aucune demande spa enregistrée pour votre compte.</p>`;
      return;
    }
    target.innerHTML = `<div class="spa-client-list"><table><thead><tr><th>Date</th><th>Prestation</th><th>Personnes</th><th>Statut</th><th></th></tr></thead><tbody>${rows.map(row => {
      const date = String(row.date_heure || "").replace("T", " ").slice(0, 16);
      const cancel = row.statut === "demandee"
        ? `<button class="obtn spa-cancel" type="button" data-spa-cancel="${Number(row.id_reservation_spa)}">Annuler</button>` : "—";
      return `<tr><td>${escH(date)}</td><td>${escH(row.service || "")}</td><td>${Number(row.nb_personnes) || 0}</td><td>${escH(labels[row.statut] || row.statut)}</td><td>${cancel}</td></tr>`;
    }).join("")}</tbody></table></div>`;
    target.querySelectorAll("[data-spa-cancel]").forEach(button => button.addEventListener("click", async () => {
      button.disabled = true;
      try {
        await api(`/spa/reservations/${Number(button.dataset.spaCancel)}`, { method: "DELETE" });
        await renderSpaClientRequests(target);
      } catch (error) {
        const message = document.createElement("p");
        message.className = "status err";
        message.setAttribute("role", "alert");
        message.textContent = error.message;
        target.prepend(message);
        button.disabled = false;
      }
    }));
  } catch (err) {
    target.innerHTML = `<p class="status err" role="alert">Impossible de charger vos demandes spa : ${escH(err.message)}</p>`;
  }
}

function renderSpaContact(target) {
  if (!target) return;
  const lines = [
    hotelAddress ? `<p><strong>Adresse</strong><br>${escH(hotelAddress)}</p>` : "",
    hotelPhone ? `<p><strong>Téléphone</strong><br><a href="tel:${encodeURIComponent(hotelPhone)}">${escH(hotelPhone)}</a></p>` : "",
    hotelEmail ? `<p><strong>E-mail</strong><br><a href="mailto:${encodeURIComponent(hotelEmail)}">${escH(hotelEmail)}</a></p>` : ""
  ].filter(Boolean);
  target.innerHTML = lines.length ? lines.join("") : `<p class="meta">${escH(unverifiedContact)}</p>`;
  const map = $("#spa-contact-map");
  if (map) {
    map.innerHTML = hotelAddress
      ? `<iframe title="Plan d’accès à MAISON AUREL" loading="lazy" referrerpolicy="no-referrer-when-downgrade" src="https://www.google.com/maps?q=${encodeURIComponent(hotelAddress)}&output=embed"></iframe>`
      : `<p class="meta">${escH(unverifiedContact)}</p>`;
  }
}

if (page === "restaurant") void renderCards($("#restaurant-services"), ["restaurant", "bar", "patisserie"]);
if (page === "spa") {
  void renderSpaServices($("#spa-services"));
  void renderSpaClientRequests($("#spa-client-requests"));
  renderSpaContact($("#spa-contact-details"));
}
if (page === "laundry-public") {
  void renderLaundryCatalogue($("#laundry-catalogue"));
  initLaundryOrder();
}

window.openLaundryRequest = article => document.dispatchEvent(new CustomEvent("laundry-request", { detail: article }));

async function initLaundryOrder() {
  const dialog = $("#laundry-order-dialog");
  if (!dialog) return;
  const rows = $("#laundry-article-rows");
  const summary = $("#laundry-summary");
  const status = $("#laundry-order-status");
  const form = $("#laundry-order-form");

  let catalogueRows = [];
  let laundryServices = [];
  try { catalogueRows = await api("/laundry/catalogue", { auth: false }); } catch {}
  try { laundryServices = (await api("/services", { auth: false })).filter(s => s.type_service === "blanchisserie"); } catch {}

  const articleOptions = [...new Map(catalogueRows.map(item => [String(item.code), String(item.libelle)])).values()];
  const treatmentLabels = ["Lavage", "Repassage", "Lavage et repassage", "Nettoyage à sec"];
  const serviceForTreatment = label => laundryServices.find(service => {
    const libelle = String(service.libelle).toLowerCase();
    if (label === "Nettoyage à sec") return libelle.includes("sec");
    if (label === "Repassage") return libelle.includes("repassage") && !libelle.includes("et");
    if (label === "Lavage et repassage") return libelle.includes("et repassage") || (libelle.includes("lavage") && libelle.includes("repassage"));
    return libelle.includes("lavage") && !libelle.includes("repassage") && !libelle.includes("sec");
  });
  const treatmentOptions = treatmentLabels.map(label => ({ label, id_service: serviceForTreatment(label)?.id_service }));

  const addRow = (article = "") => {
    if (article === "Costume") article = "Costume complet";
    const row = document.createElement("fieldset");
    row.className = "laundry-order-row";
    row.innerHTML = `<legend>Article</legend><label>Type de vêtement<select name="article">${articleOptions.map(value => `<option${value === article ? " selected" : ""}>${escH(value)}</option>`).join("")}</select></label>
      <div class="laundry-quantity"><button type="button" data-qty="-1" aria-label="Retirer une pièce">−</button><input name="quantity" type="number" min="1" value="1" readonly><button type="button" data-qty="1" aria-label="Ajouter une pièce">+</button></div>
      <label>Traitement<select name="treatment">${treatmentOptions.map(item => `<option value="${escH(item.label)}" data-service="${item.id_service ?? ""}">${escH(item.label)}</option>`).join("")}</select></label>
      <button class="laundry-remove" type="button">Retirer cet article</button>`;
    rows.append(row);
  };
  addRow();

  const pendingSelection = sessionStorage.getItem("laundry_pending_selection");
  if (pendingSelection) {
    try {
      const pending = JSON.parse(pendingSelection);
      rows.innerHTML = "";
      (pending.articles || []).forEach(item => addRow(item.article));
      [...rows.querySelectorAll("fieldset")].forEach((row, index) => {
        row.elements.quantity.value = pending.articles[index]?.quantity || 1;
        const treatmentId = Number(pending.articles[index]?.treatment);
        if (Number.isInteger(treatmentId)) row.elements.treatment.value = treatmentId;
        else {
          const label = pending.articles[index]?.treatment || "Lavage";
          const option = [...row.elements.treatment.options].find(o => o.textContent === label);
          if (option) row.elements.treatment.value = option.value;
        }
      });
      form.elements.return_style.value = pending.returnStyle || "plié";
      form.elements.instructions.value = pending.instructions || "";
      sessionStorage.removeItem("laundry_pending_selection");
    } catch {}
  }

  const lineData = () => [...rows.querySelectorAll("fieldset")].map(row => {
    const article = row.elements.article.selectedOptions[0]?.textContent || "";
    const quantity = Math.max(0, Number(row.elements.quantity.value) || 0);
    const treatment = row.elements.treatment.selectedOptions[0]?.textContent || "";
    const prestation = treatment === "Nettoyage à sec" ? "Nettoyage à sec (pièce)"
      : treatment === "Repassage" ? "Repassage (pièce)" : "Lavage (pièce)";
    const match = catalogueRows.find(item =>
      String(item.libelle).toLocaleLowerCase("fr") === String(article).toLocaleLowerCase("fr")
      && String(item.prestation) === prestation);
    const service = treatmentOptions.find(t => t.label === treatment);
    const id_service = service?.id_service ?? match?.id_service ?? null;
    const price = match?.prix == null ? null : Number(match.prix);
    return { article, quantity, treatment, price, id_service, valid: Boolean(id_service) && quantity >= 1 };
  });

  const updateSummary = () => {
    const lines = lineData();
    const groups = new Map();
    for (const line of lines) {
      const key = `${line.article}::${line.treatment}`;
      if (!groups.has(key)) groups.set(key, { ...line, quantity: 0 });
      groups.get(key).quantity += line.quantity;
    }
    let total = 0;
    let complete = lines.length > 0;
    const items = [...groups.values()].map(group => {
      if (group.price != null && group.price > 0) total += group.price * group.quantity;
      else complete = false;
      return `${group.quantity} × ${group.article} — ${group.treatment}${group.price == null ? " — Tarif indisponible" : ` — ${eur(group.price)} / pièce`}`;
    });
    summary.innerHTML = items.length
      ? `<h3>Récapitulatif</h3><ul>${items.map(item => `<li>${escH(item)}</li>`).join("")}</ul><p><strong>Total : ${complete ? eur(total) : "Tarif indisponible"}</strong></p>`
      : "";
  };

  rows.addEventListener("click", event => {
    const qty = event.target.closest("[data-qty]");
    if (qty) {
      const input = qty.parentElement.querySelector("[name=quantity]");
      input.value = Math.max(1, Number(input.value) + Number(qty.dataset.qty));
    }
    if (event.target.closest(".laundry-remove") && rows.children.length > 1) event.target.closest("fieldset").remove();
    if (qty || event.target.closest(".laundry-remove")) form.dispatchEvent(new Event("change"));
  });
  $("#laundry-add-article").onclick = () => addRow();
  document.querySelectorAll("[data-open-laundry]").forEach(button => button.onclick = () => openLaundryRequest());
  document.addEventListener("laundry-request", event => {
    rows.innerHTML = "";
    addRow(event.detail || "");
    dialog.showModal();
    form.dispatchEvent(new Event("change"));
    refreshMyLaundryRequests();
  });
  document.addEventListener("click", event => {
    const articleButton = event.target.closest("[data-laundry-article]");
    if (!articleButton) return;
    const current = rows.querySelector("fieldset select[name=article]");
    const wanted = articleButton.dataset.laundryArticle;
    if (current && [...current.options].some(option => option.value === wanted)) current.value = wanted;
    dialog.showModal();
  });
  document.querySelector(".laundry-dialog-close").onclick = () => dialog.close();
  const catalogueDialog = $("#laundry-catalogue-dialog");
  catalogueDialog?.querySelector(".laundry-dialog-close")?.addEventListener("click", () => catalogueDialog.close());
  $("#laundry-catalogue-dialog-request")?.addEventListener("click", event => {
    catalogueDialog.close();
    openLaundryRequest(event.currentTarget.dataset.article);
  });
  catalogueDialog?.addEventListener("close", () => {});

  const submitButton = () => form.querySelector('button[type="submit"]');
  const refreshMyLaundryRequests = async () => {
    const target = $("#laundry-my-requests");
    if (!target) return;
    if (!session.get()?.token) { target.innerHTML = ""; return; }
    try {
      const orders = await api("/laundry/orders");
      const list = (Array.isArray(orders) ? orders : []).slice(0, 20);
      target.innerHTML = list.length
        ? `<h2 class="h2s">Mes demandes de blanchisserie</h2>
           <div class="tbl"><table><thead><tr><th>Date</th><th>Articles</th><th>Total</th><th>Statut</th></tr></thead><tbody>
           ${list.map(order => {
             let articles = [];
             try { articles = JSON.parse(order.articles || "[]"); } catch {}
             const label = articles.map(a => `${a.quantite} × ${a.article}`).join(", ") || "—";
             return `<tr><td>${escH(String(order.date_commande || "").slice(0, 10))}</td><td>${escH(label)}</td><td>${eur2(Number(order.montant || 0))}</td><td>${escH(order.statut)}</td></tr>`;
           }).join("")}
           </tbody></table></div>`
        : `<p class="meta">Aucune demande de blanchisserie pour le moment.</p>`;
    } catch (error) {
      target.innerHTML = `<p class="status error" role="alert">Impossible de charger vos demandes : ${escH(error.message)}</p>`;
    }
  };

  form.addEventListener("submit", async event => {
    event.preventDefault();
    const button = submitButton();
    if (button.disabled) return;
    if (!session.get()?.token) {
      sessionStorage.setItem("laundry_pending_selection", JSON.stringify({
        articles: [...rows.querySelectorAll("fieldset")].map(row => ({
          article: row.elements.article.value,
          quantity: Number(row.elements.quantity.value),
          treatment: row.elements.treatment.value
        })),
        returnStyle: form.elements.return_style.value,
        instructions: form.elements.instructions.value
      }));
      location.href = "login.html?next=blanchisserie-maison.html";
      return;
    }
    const lines = lineData();
    const valid = lines.filter(line => line.valid);
    if (!valid.length) {
      status.textContent = "Ajoutez au moins un article avec une prestation disponible et une quantité d'au moins 1.";
      return;
    }
    if (valid.length !== lines.length) {
      status.textContent = "Une prestation sélectionnée est indisponible. Corrigez le tableau avant d'envoyer.";
      return;
    }
    button.disabled = true;
    const originalLabel = button.textContent;
    button.textContent = "Envoi en cours…";
    status.textContent = "Envoi en cours…";
    try {
      const stays = await api("/sejours");
      const active = (Array.isArray(stays) ? stays : []).find(stay => !stay.date_checkout);
      if (!active) throw new Error("Aucun séjour actif trouvé pour cette demande.");
      await api("/laundry/orders", {
        method: "POST",
        body: {
          num_sejour: active.num_sejour,
          articles: valid.map(line => ({
            article: line.article,
            quantite: line.quantity,
            id_service: line.id_service,
            traitement: line.treatment
          })),
          express: false,
          preference_retour: form.elements.return_style.value,
          instructions: form.elements.instructions.value.trim()
        }
      });
      status.textContent = "Votre demande a bien été envoyée.";
      button.textContent = "Demande envoyée";
      await refreshMyLaundryRequests();
      dialog.close();
    } catch (error) {
      status.textContent = error.message || "Impossible d'envoyer la demande. Veuillez réessayer.";
      button.disabled = false;
      button.textContent = originalLabel;
    }
    if (button.disabled) {
      button.disabled = false;
      button.textContent = originalLabel;
    }
  });

  rows.addEventListener("change", updateSummary);
  form.addEventListener("change", updateSummary);
  form.dispatchEvent(new Event("change"));
  updateSummary();
  await refreshMyLaundryRequests();
}

async function renderLaundryCatalogue(target) {
  if (!target) return;
  try {
    const rows = await api("/laundry/catalogue", { auth: false });
    if (!Array.isArray(rows) || !rows.length) {
      target.innerHTML = '<p class="meta">Aucun article de blanchisserie n’est publié pour le moment.</p>';
      return;
    }
    const articlesByCode = new Map();
    rows.forEach(row => {
      const code = String(row.code);
      if (!articlesByCode.has(code)) articlesByCode.set(code, { ...row, prestations: [] });
      if (row.prestation) articlesByCode.get(code).prestations.push({
        prestation: row.prestation,
        prix: row.prix,
        express_supplement: row.express_supplement
      });
    });
    const articleImages = {
      chemise: "images/blanchisserie/chemise.jpg",
      costume: "images/blanchisserie/costume.jpg",
      linge_de_corps: "images/blanchisserie/linge-de-corps.jpg",
      pantalon: "images/blanchisserie/pantalon.jpg",
      robe: "images/blanchisserie/robe.jpg",
      veste: "images/blanchisserie/veste.jpg"
    };
    target.innerHTML = `<div class="laundry-article-grid">${[...articlesByCode.values()].map(article => `
      <article class="laundry-article-card">
        <img src="${escH(articleImages[String(article.code)] || "images/laundry-new/openai-01.jpg")}" alt="${escH(article.libelle)}">
        <div><h3>${escH(article.libelle)}</h3>
          <div class="laundry-card-actions">
            <button class="obtn" type="button" data-laundry-discover="${escH(article.code)}">Découvrir</button>
            <button class="obtn" type="button" data-laundry-request="${escH(article.libelle)}">Demander</button>
          </div>
        </div>
      </article>`).join("")}</div>`;
    const catalogueDialog = $("#laundry-catalogue-dialog");
    document.querySelectorAll("[data-laundry-discover]").forEach(button => button.addEventListener("click", () => {
      const article = articlesByCode.get(button.dataset.laundryDiscover);
      if (!article) return;
      $("#laundry-catalogue-dialog-title").textContent = article.libelle;
      $("#laundry-catalogue-dialog-content").innerHTML = `<ul class="laundry-catalogue-list">${article.prestations.map(item =>
        `<li><span>${escH(item.prestation)}</span><strong>${item.prix == null ? "Prix à confirmer" : eur(item.prix)}</strong></li>`).join("")}</ul>`;
      $("#laundry-catalogue-dialog-request").dataset.article = article.libelle;
      catalogueDialog.showModal();
    }));
    document.querySelectorAll("[data-laundry-request]").forEach(button => button.addEventListener("click", () => openLaundryRequest(button.dataset.laundryRequest)));
  } catch (err) {
    target.innerHTML = `<p class="status err" role="alert">Impossible de charger le catalogue : ${escH(err.message)}</p>`;
  }
}

async function renderOffers(target) {
  if (!target) return;
  try {
    const [offers, packages] = await Promise.all([
      api("/offres", { auth: false }),
      api("/forfaits", { auth: false })
    ]);
    const offerCards = offers.map(offer => {
      const image = offer.image_url || offer.image;
      return `<article class="offer-card">
        ${image ? `<img src="${escH(image)}" alt="${escH(offer.titre)}" loading="lazy" onerror="this.hidden=true">` : ""}
        <div class="offer-card-copy"><p class="eyebrow">Offre</p><h2>${escH(offer.titre)}</h2>
          <p>${escH(offer.description)}</p>
          <p class="offer-price">${Number(offer.taux_remise) ? `Remise de ${Number(offer.taux_remise)} %` : "Avantage de la maison"}</p>
          <p class="meta">Code : <strong>${escH(offer.code_offre)}</strong></p>
          <a class="obtn" href="${offerBookingUrl(offer.code_offre)}">Réserver cette offre</a>
        </div>
      </article>`;
    }).join("");
    const packageCards = packages.map(item => {
      const image = item.image_url;
      const included = (item.services || []).map(service =>
        `<li>${escH(service.libelle)}${Number(service.quantite_incluse) > 1 ? ` · ${service.quantite_incluse}` : ""}</li>`
      ).join("");
      return `<article class="offer-card">
        ${image ? `<img src="${escH(image)}" alt="${escH(item.libelle)}" loading="lazy" onerror="this.hidden=true">` : ""}
        <div class="offer-card-copy"><p class="eyebrow">Forfait</p><h2>${escH(item.libelle)}</h2>
          <p>${escH(item.description || "")}</p>
          ${included ? `<ul class="offer-included">${included}</ul>` : ""}
          <p class="offer-price">${eur(item.prix)}</p>
          <a class="obtn" href="booking.html?package=${encodeURIComponent(item.id_forfait)}">Choisir ce forfait</a>
        </div>
      </article>`;
    }).join("");
    target.innerHTML = offerCards || packageCards
      ? `<div class="offer-grid">${offerCards}${packageCards}</div>`
      : `<p class="meta">Aucune offre ou formule n’est disponible pour le moment.</p>`;
  } catch (err) {
    target.innerHTML = `<p class="status err" role="alert">Impossible de charger les offres : ${escH(err.message)}</p>`;
  }
}

if (page === "offers") void renderOffers($("#offers-list"));

if (page === "home" && $("#offers-home")) {
  try {
    const hotelRooms = await loadRooms();
    const count = $("#category-count");
    const range = $("#surface-range");
    if (count) count.textContent = String(hotelRooms.length);
    if (range && hotelRooms.length) {
      const sizes = hotelRooms.map(room => Number(room.size)).filter(Number.isFinite);
      if (sizes.length) range.textContent = `${Math.min(...sizes)} à ${Math.max(...sizes)} m²`;
    }
    const shortcuts = $(".hero-ideas .chips");
    if (shortcuts) {
      const suites = hotelRooms.filter(room => /suite/i.test(room.name));
      shortcuts.innerHTML = `<a class="chip-f" href="rooms.html">Toutes les chambres</a>`
        + (suites.length ? `<a class="chip-f" href="rooms.html?type=suite">Suites · ${suites.length}</a>` : "");
    }
  } catch (err) {
    console.error("[statistiques accueil]", err);
  }
  void renderFaq($("#home-faq"));
  void renderHomeSections();
  let rooms = [], roomError = null;
  try { rooms = await loadRooms(); } catch (err) { roomError = err; }
  const esc = v => String(v ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const sym = `<i class="sym" aria-hidden="true"></i>`;

  // 1) Offres actives issues de PostgreSQL.
  try {
    const offers = await api("/offres", { auth: false });
    $("#offers-home").innerHTML = offers.length ? offers.slice(0, 3).map(o => {
      const badge = Number(o.taux_remise) ? `-${Number(o.taux_remise)} %` : "Offre active";
      return `<a class="oh" href="${offerBookingUrl(o.code_offre)}"><img src="${esc(o.image || "images/salon-maison.jpg")}" alt="${esc(o.titre)}" loading="lazy" onerror="this.onerror=null;this.src='images/salon-maison.jpg'"><span class="oh-b">${badge}</span><span class="oh-t"><b>${esc(o.titre)}</b><small>${esc(o.description)} · Code : ${esc(o.code_offre)}</small></span><span class="oh-s">${sym}</span></a>`;
    }).join("") : `<p class="meta">Aucune offre active pour le moment.</p>`;
  } catch (err) {
    $("#offers-home").innerHTML = `<p class="status err" role="alert">Impossible de charger les offres : ${esc(err.message)}</p>`;
  }

  // 2) Chambres + filtres « envies » (Bien-être, Luxe, Petits prix, Famille)
  const box = $("#rooms-grid"), note = $("#sel-note"), chips = $("#chips");
  const filters = [
    { id: "capacite", label: "3 personnes ou plus", matches: r => r.capacity >= 3 },
    { id: "surface", label: "À partir de 40 m²", matches: r => r.size >= 40 },
    { id: "suite", label: "Suites", matches: r => /suite/i.test(r.name) }
  ];
  const miniCard = r => `<article class="rm"><a class="rm-img" href="room.html?id=${r.id}"><img src="${esc(r.image)}" alt="${esc(r.name)}" loading="lazy"></a>
<button class="fav" type="button" data-fav="${r.id}" aria-pressed="false" aria-label="Ajouter ${esc(r.name)} aux favoris"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><path d="M12 20.5s-7.5-4.6-7.5-10A4.3 4.3 0 0 1 12 7.9a4.3 4.3 0 0 1 7.5 2.600c0 5.400-7.500 10-7.500 10z"/></svg></button>
<p class="rm-m">${r.size} m² · jusqu'à ${r.capacity} pers.</p><h3><a href="room.html?id=${encodeURIComponent(r.id)}">${esc(r.name)}</a></h3><p class="rm-p">À partir de ${eur2(r.price)} / nuit</p></article>`;
  let current = "", identity = null, identityError = null, favoriteError = null;
  const draw = () => {
    if (roomError) {
      box.innerHTML = `<p class="status err" role="alert">Impossible de charger les chambres : ${esc(roomError.message)}</p>`;
      chips.hidden = true;
      note.hidden = true;
      return;
    }
    const list = current ? rooms.filter(r => filters.find(f => f.id === current)?.matches(r)) : rooms;
    box.innerHTML = list.length ? list.map(miniCard).join("") : "<p>Aucune chambre ne correspond à cette envie pour le moment.</p>";
    const messages = [];
    if (current) messages.push(`Sélection « ${filters.find(f => f.id === current).label} » : ${list.length} catégorie${list.length > 1 ? "s" : ""}.`);
    if (identityError) messages.push(`Impossible de vérifier la session : ${identityError.message}`);
    if (favoriteError) messages.push(`Impossible de charger ou d'enregistrer vos favoris : ${favoriteError}`);
    note.hidden = messages.length === 0;
    note.textContent = messages.join(" ");
    [...chips.children].forEach(c => c.setAttribute("aria-pressed", c.dataset.id === current));
    markFavs();
  };
  chips.innerHTML = filters.map(c => `<button type="button" class="chip-f" data-id="${c.id}" aria-pressed="false">${c.label}</button>`).join("");
  chips.addEventListener("click", e => { const b = e.target.closest(".chip-f"); if (!b) return; current = current === b.dataset.id ? "" : b.dataset.id; draw(); $("#selection").scrollIntoView({ behavior: "smooth" }); });

  // Favoris persistés dans PostgreSQL pour le compte client connecté.
  try { identity = await whoami(); }
  catch (err) { identityError = err; console.error("[session]", err); }
  let favs = new Set();
  if (identity?.role === "client") {
    try {
      const options = await api("/client/options");
      favs = new Set(options.filter(o => o.code_option === "favori").map(o => Number(o.id_categorie)));
    } catch (err) { favoriteError = err.message; }
  }
  const markFavs = () => box.querySelectorAll("[data-fav]").forEach(b => {
    const category = rooms.find(r => r.id === b.dataset.fav);
    const on = category && favs.has(category.catId);
    b.setAttribute("aria-pressed", String(Boolean(on)));
    b.classList.toggle("on", Boolean(on));
  });
  box.addEventListener("click", async e => {
    const b = e.target.closest("[data-fav]"); if (!b) return;
    if (identity?.role !== "client") {
      location.href = "login.html?next=" + encodeURIComponent("index.html#selection");
      return;
    }
    const category = rooms.find(r => r.id === b.dataset.fav);
    if (!category) return;
    try {
      if (favs.has(category.catId)) {
        await api(`/client/favoris/${category.catId}`, { method: "DELETE" });
        favs.delete(category.catId);
      } else {
        await api(`/client/favoris/${category.catId}`, { method: "POST" });
        favs.add(category.catId);
      }
      favoriteError = null;
      markFavs();
      draw();
    } catch (err) {
      favoriteError = err.message;
      draw();
    }
  });
  draw();

  // 3) Au-delà du séjour : bandeau qui défile à la main/au doigt (aucune flèche), avec une fine ligne de progression
  const bey = $("#beyond");
  if (bey) {
    bey.innerHTML = BEYOND.map(t => `<a class="by" href="${t.href}"><img src="${t.image}" alt="" loading="lazy"><span class="by-t">${esc(t.title)}${t.note ? `<small>${esc(t.note)}</small>` : ""}</span></a>`).join("");
    const bar = $("#beyond-bar"), prog = () => { const max = bey.scrollWidth - bey.clientWidth; bar.style.width = (max > 0 ? 20 + 80 * bey.scrollLeft / max : 100) + "%"; };
    bey.addEventListener("scroll", prog, { passive: true }); addEventListener("resize", prog); prog();
    let drag = null;
    bey.addEventListener("pointerdown", e => { if (e.pointerType === "mouse") drag = { x: e.clientX, l: bey.scrollLeft }; });
    addEventListener("pointermove", e => { if (drag) { bey.scrollLeft = drag.l - (e.clientX - drag.x); bey.classList.add("drag"); } });
    addEventListener("pointerup", () => { drag = null; setTimeout(() => bey.classList.remove("drag"), 0); });
    bey.addEventListener("click", e => { if (bey.classList.contains("drag")) e.preventDefault(); }, true);
  }

  // 4) Guides et inspiration (le quartier)
  const guidesGrid = $("#guides-grid");
  if (guidesGrid)
    guidesGrid.innerHTML = GUIDES.map(g => `<a class="gd" href="guides.html#guide-${g.id}"><img src="${g.image}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${g.fallback}'"><h3>${esc(g.title)}</h3><p>${esc(g.text)}</p></a>`).join("");
}

if (page === "room") {
  const o = $("#room-box");
  try {
    const rooms = await loadRooms(), id = new URLSearchParams(location.search).get("id"),
      r = id ? rooms.find(x => x.id === id) : rooms[0];
    if (!r) throw new Error("Aucune catégorie de chambre n'est disponible.");
    document.title = r.name + " – " + hotelName;
    o.innerHTML = `<div class="room-detail"><div class="room-detail-head"><p class="room-detail-breadcrumb"><a href="rooms.html">Chambres &amp; Suites</a><span aria-hidden="true"> / </span>${escH(r.name)}</p><h1>${escH(r.name)}</h1><p>${escH(r.desc || "")}</p><p class="room-detail-intro">Une chambre pensée pour retrouver votre rythme, entre lumière, calme et attention aux détails.</p></div>
    <div class="room-detail-hero"><img src="${escH(r.image)}" alt="${escH(r.name)}"></div>
    <div class="room-detail-layout"><div class="room-detail-copy"><p class="eyebrow">Informations</p><h2>Votre chambre, à votre rythme</h2><p>${escH(r.desc || "")}</p>
    <dl class="facts"><dt>Surface</dt><dd>${r.size} m²</dd><dt>Couchage</dt><dd>${escH(r.bed || "—")}</dd><dt>Capacité</dt><dd>${r.capacity} personne${r.capacity > 1 ? "s" : ""}</dd></dl>
    ${r.equipments.length ? `<h3>Équipements</h3><ul class="tags">${r.equipments.map(e => `<li>${escH(e.libelle)}${Number(e.quantite) > 1 ? ` · ${e.quantite}` : ""}</li>`).join("")}</ul>` : ""}</div>
    <aside class="room-detail-aside"><p class="eyebrow">Votre séjour</p><h2>Réserver cette chambre</h2><p>Le tarif et la disponibilité sont calculés selon vos dates.</p><p class="room-detail-price">À partir de ${eur2(r.price)} / nuit</p><a class="btn" href="booking.html?room=${encodeURIComponent(r.id)}">Voir les disponibilités</a></aside></div>
    <h2 class="room-detail-other">Autres chambres</h2><div class="grid">${rooms.filter(x => x.id !== r.id).slice(0, 3).map(roomCard).join("")}</div></div>`;
  } catch (err) {
    o.innerHTML = `<div class="wrap"><p class="status err" role="alert">Impossible de charger cette chambre : ${escH(err.message)}</p><a href="rooms.html">Voir les chambres</a></div>`;
  }
}

if (page === "booking") {
  const f = $("#bf"), sel = f.room, out = $("#status"), sum = $("#sum");
  let rooms = null;
  try { rooms = await loadRooms(); }
  catch (err) {
    sel.innerHTML = `<option value="">Indisponible : ${escH(err.message)}</option>`;
    sel.disabled = true;
    $("button", f).disabled = true;
    sum.textContent = "Le tarif et la disponibilité ne peuvent pas être vérifiés pour le moment.";
    status(out, "Impossible de charger les catégories de chambres.", true);
  }
  if (rooms) {
    sel.innerHTML = rooms.map(r => `<option value="${r.id}">${escH(r.name)}</option>`).join("");
    bindSelectSearch($("#room-search", f), sel, rooms, {
      valueOf: r => r.id, labelOf: r => r.name, placeholder: "Choisissez une catégorie"
    });
  const packageSelect = $("#package", f);
  let packages = [], packageError = null;
  try {
    packages = await api("/forfaits", { auth: false });
    packageSelect.innerHTML = `<option value="">Aucun forfait</option>` + packages.map(p =>
      `<option value="${p.id_forfait}">${escH(p.libelle)} · ${eur(p.prix)}</option>`
    ).join("");
  } catch (err) {
    packageError = err;
    packageSelect.disabled = true;
  }
  bindSelectSearch($("#package-search", f), packageSelect, packages, {
    valueOf: p => p.id_forfait, labelOf: p => `${p.libelle} · ${eur(p.prix)}`, placeholder: "Aucun forfait"
  });
  const packageDetails = $("#package-details", f);
  const updatePackageDetails = () => {
    const selected = packages.find(p => String(p.id_forfait) === packageSelect.value);
    const details = selected
      ? [selected.description, ...(selected.services || []).map(s => `${s.libelle} × ${s.quantite_incluse}`)].filter(Boolean)
      : [];
    packageDetails.textContent = selected ? details.join(" · ") || selected.libelle : "";
    packageDetails.hidden = !selected;
  };
  const P = new URLSearchParams(location.search), q = P.get("room"); if (q) sel.value = q;
  const requestedPackage = packages.find(item => String(item.id_forfait) === P.get("package"));
  if (requestedPackage) {
    packageSelect.value = String(requestedPackage.id_forfait);
    $("#package-search", f).value = `${requestedPackage.libelle} · ${eur(requestedPackage.prix)}`;
  }
  ["arrival", "departure", "adults", "children", "rooms"].forEach(k => { const el=f.elements.namedItem(k); if (el && P.get(k)) el.value = P.get(k); });
  const adultField = f.elements.namedItem("adults"), childField = f.elements.namedItem("children"), roomCountField = f.elements.namedItem("rooms");
  if (!roomCountField.value) roomCountField.value = "1";
  if (!P.has("adults") && P.has("guests")) adultField.value = P.get("guests");
  const roomCount = () => {
    const count = Math.floor(Number(roomCountField?.value || 1));
    return Number.isFinite(count) ? Math.max(1, count) : 1;
  };
  const partySize = () => Number(adultField.value) + Number(childField.value);
  let user = null, userError = null;
  try { user = await whoami(); } catch (err) { userError = err; }
  if (user) { f.email.value = user.email; f.fullname.value = user.displayName || ""; f.phone.value = user.phone || ""; if (user.role !== "client") status(out, "Vous êtes connecté avec un compte employé : utilisez l'espace employé pour réserver pour un client.", true); }
  else if (userError) status(out, `Impossible de vérifier la session : ${userError.message}`, true);
  else status(out, "Pour envoyer votre demande, connectez-vous ou créez un compte (gratuit).");
  if (packageError) status(out, `Impossible de charger les forfaits : ${packageError.message}`, true);
  updatePackageDetails();
  const today = new Date().toISOString().slice(0, 10); f.arrival.min = f.departure.min = today;
  const offerWrap = $("#offer-wrap"), offerSelect = f.offer;
  let run = 0;
  const calc = async () => {
    const my = ++run, r = rooms.find(x => x.id === sel.value);
    if (!f.arrival.value || !f.departure.value || !r) {
      offerWrap.hidden = true;
      sum.innerHTML = "<span>Choisissez vos dates pour voir le total estimé.</span>";
      return;
    }
    if (partySize() < 1) {
      offerWrap.hidden = true;
      sum.innerHTML = "<span>Indiquez au moins un adulte.</span>";
      return;
    }
    if (partySize() > r.capacity * roomCount()) {
      offerWrap.hidden = true;
      sum.innerHTML = `<span>Cette catégorie accueille ${r.capacity * roomCount()} personnes au maximum pour ${roomCount()} chambre${roomCount() > 1 ? "s" : ""}.</span>`;
      return;
    }
    sum.innerHTML = "<span>Calcul du tarif…</span>";
    try {
      const qt = await quote(r, f.arrival.value, f.departure.value, partySize()); if (my !== run) return;
      if (qt.nights < 1 || qt.free < roomCount()) {
        offerWrap.hidden = true;
        offerSelect.innerHTML = `<option value="">Aucune offre éligible</option>`;
        sum.innerHTML = qt.nights < 1
          ? "<span>La date de départ doit être après l'arrivée.</span>"
          : `<span>${qt.nights} nuit${qt.nights > 1 ? "s" : ""} · complet sur ces dates, aucun tarif estimable.</span>`;
        return;
      }
      const offers = await api(`/offres-eligibles?categorie=${r.catId}&arrivee=${f.arrival.value}&depart=${f.departure.value}`);
      if (my !== run) return;
      const code = (P.get("promo") || P.get("code"))?.toLowerCase();
      const selectedOffer = offers.find(o => String(o.id_offre) === String(offerSelect.value))
        || offers.find(o => String(o.code_offre).toLowerCase() === code);
      const selected = selectedOffer?.id_offre;
      offerSelect.innerHTML = `<option value="">Aucune offre</option>` + offers.map(o =>
        `<option value="${o.id_offre}"${String(o.id_offre) === String(selected) ? " selected" : ""}>${escH(o.titre)} · -${Number(o.taux_remise)} %</option>`
      ).join("");
      offerWrap.hidden = offers.length === 0;
      if (code && !offers.some(o => String(o.code_offre).toLowerCase() === code))
        status(out, "Cette offre n'est pas éligible pour ces dates, cette chambre ou votre solde de points.", true);
      const selectedPackage = packages.find(p => String(p.id_forfait) === packageSelect.value);
      const packagePrice = Number(selectedPackage?.prix || 0);
      const roomAmount = Number(qt.total) * roomCount();
      const rate = Number(selectedOffer?.taux_remise || 0);
      const discount = Math.round((roomAmount * rate + Number.EPSILON) * 100) / 100;
      const total = roomAmount - discount + (packagePrice * roomCount());
      sum.innerHTML = `<span>${qt.nights} nuit${qt.nights > 1 ? "s" : ""} · ${adultField.value} adulte(s), ${childField.value} enfant(s) · ${qt.free} chambre${qt.free > 1 ? "s" : ""} libre${qt.free > 1 ? "s" : ""}</span>
        <span>Hébergement : ${eur2(roomAmount)}</span>
        ${selectedOffer ? `<span>Remise ${escH(selectedOffer.code_offre)} (${rate} %) : −${eur2(discount)}</span>` : ""}
        ${selectedPackage ? `<span>Forfait ${escH(selectedPackage.libelle)} : ${eur2(packagePrice * roomCount())}</span>` : ""}
        <strong>Total estimé : ${eur2(total)}</strong>`;
    } catch (err) {
      if (my === run) {
        offerWrap.hidden = true;
        sum.innerHTML = `<span>${escH(err.message)}</span>`;
        status(out, err.message, true);
      }
    }
  };
  ["arrival", "departure"].forEach(name =>
    f.elements.namedItem(name).addEventListener("input", () => { void calc(); }));
  [adultField, childField, roomCountField].forEach(field =>
    field.addEventListener("input", () => { void calc(); }));
  sel.addEventListener("change", () => { void calc(); });
  offerSelect.addEventListener("change", () => { void calc(); });
  packageSelect.addEventListener("change", () => { updatePackageDetails(); void calc(); });
  void calc();
  f.onsubmit = async e => { e.preventDefault();
    const r = rooms.find(x => x.id === sel.value), btn = $("button", f);
    if (!r) return status(out, "Choisissez une catégorie de chambre disponible.", true);
    const adults = Number(adultField.value), children = Number(childField.value), roomsCount = roomCount();
    if (roomsCount < 1 || roomsCount > 4) return status(out, "Vous pouvez réserver entre 1 et 4 chambres maximum.", true);
    if (adults < 1 || children < 0) return status(out, "Indiquez un nombre d'adultes et d'enfants valide.", true);
    if (adults < roomsCount) return status(out, "Indiquez au moins 1 adulte par chambre.", true);
    if (adults + children > r.capacity * roomsCount)
      return status(out, `Cette catégorie accueille ${r.capacity * roomsCount} personnes au maximum pour ${roomsCount} chambre${roomsCount > 1 ? "s" : ""}.`, true);
    const params = new URLSearchParams({ room: r.id, arrival: f.arrival.value, departure: f.departure.value, adults, children, rooms: roomsCount });
    if (!session.get()?.token) return location.href = "login.html?next=" + encodeURIComponent("booking.html?" + params);
    btn.disabled = true;
    try {
      const qt = await quote(r, f.arrival.value, f.departure.value, adults + children);
      if (qt.nights < 1) throw new Error("La date de départ doit être après la date d'arrivée.");
      if (!qt.free) throw new Error("Cette catégorie est complète sur ces dates. Essayez d'autres dates ou une autre chambre.");
      const res = await api("/reservations", { method: "POST", body: { id_categorie: r.catId, id_forfait: packageSelect.value ? +packageSelect.value : null, date_arrivee: f.arrival.value, date_depart: f.departure.value, nb_adultes: adults, nb_enfants: children, nb_chambres: roomsCount, id_offre: offerSelect.value ? +offerSelect.value : null, remarques: f.notes.value.trim() || null } });
      location.href = "reservations.html?created=" + encodeURIComponent(res.num_reservation);
    } catch (err) { status(out, err.message || "L'envoi a échoué.", true); }
    btn.disabled = false; };
  }
}

if (page === "contact") {
  const f = $("#cf"), out = $("#status");
  const params = new URLSearchParams(location.search);
  const eventId = params.get("event");
  if (eventId) {
    const title = params.get("title") || "cet événement";
    f.message.value = `Je souhaite m'inscrire à l'événement « ${title} ».`;
  }
  f.onsubmit = async e => { e.preventDefault(); const btn = $("button", f); btn.disabled = true;
    try { await saveContactRequest({ name: f.fullname.value.trim(), email: f.email.value.trim(), message: f.message.value.trim(),
      type: eventId ? "event" : "contact", eventId });
      status(out, eventId ? "Votre inscription à l'événement est enregistrée." : "Message envoyé. Nous vous répondons dès que possible."); f.reset();
    } catch (err) { status(out, err.message || "L'envoi a échoué.", true); }
    btn.disabled = false; };
}

async function renderHomeSections() {
  const blocks = [...document.querySelectorAll("#table-bienetre .acc-block")];
  if (blocks.length < 4) return;
  const targets = blocks.map(block => block.querySelector("p"));
  try {
    const [cards, services, packages] = await Promise.all([
      api("/cartes", { auth: false }),
      api("/services", { auth: false }),
      api("/forfaits", { auth: false })
    ]);
    const serviceCount = $("#service-count");
    if (serviceCount) serviceCount.textContent = String(services.length);
    const sections = [
      {
        title: "Restaurant & bars",
        image: "images/v4/home-restaurant.jpg",
        alt: "Assiette de fruits de mer et cocktails",
        items: cards.filter(item => ["restaurant", "bar", "patisserie"].includes(item.rubrique)),
        price: item => item.prix
      },
      {
        title: "Spa & Bien-être",
        image: "images/v4/home-spa.jpg",
        alt: "Bassin intérieur du spa",
        items: cards.filter(item => item.rubrique === "spa"),
        price: item => item.prix
      },
      {
        title: "Blanchisserie",
        image: "images/v4/home-laundry.jpg",
        alt: "Serviettes blanches préparées pour un séjour",
        items: services.filter(item => item.type_service === "blanchisserie"),
        price: item => item.prix_unitaire
      }
    ];
    for (const [index, section] of sections.entries()) {
      const block = blocks[index], heading = block.querySelector("h2"), image = block.querySelector("img");
      if (heading) heading.textContent = section.title;
      if (image) { image.src = section.image; image.alt = section.alt; }
      if (!section.items.length) { block.hidden = true; continue; }
      const summary = section.items.slice(0, 3).map(item => {
        const name = escH(item.libelle || item.titre);
        const price = eur(section.price(item));
        const description = item.description ? ` — ${escH(item.description)}` : "";
        return `<span><strong>${name}</strong>${description} <b>${price}</b></span>`;
      }).join("<br>");
      if (targets[index]) targets[index].innerHTML = summary;
    }
    if (packages.length) {
      const firstIncludedType = packages.find(item => item.services?.length)?.services[0]?.type_service;
      const imageByService = {
        restaurant: ["images/v4/home-restaurant.jpg", "Restaurant"],
        bar: ["images/v4/home-restaurant.jpg", "Bar de la maison"],
        patisserie: ["images/v4/home-restaurant.jpg", "Pâtisserie"],
        spa: ["images/v4/home-spa.jpg", "Spa"],
        blanchisserie: ["images/v4/home-laundry.jpg", "Blanchisserie"]
      };
      const image = blocks[3].querySelector("img");
      if (imageByService[firstIncludedType] && image) {
        [image.src, image.alt] = imageByService[firstIncludedType];
      }
    }
  } catch (err) {
    for (const target of targets) {
      if (target) target.innerHTML = `<span class="status err" role="alert">Impossible de charger ces informations : ${escH(err.message)}</span>`;
    }
    const serviceCount = $("#service-count");
    if (serviceCount) serviceCount.textContent = "—";
  }
}

// ===== Hero : video unique en boucle (muted autoplay playsinline), muet par defaut =====
if ($('#hero-media')) {
const HERO_VIDEO_SRC = "";
const HERO_POSTER = "https://cheapfortrip.com/blog/app/uploads/2023/03/best-hotels-paris_hotel-lutetia-exterior_facebook.jpeg";
const va = $('#hero-video-a'), vb = $('#hero-video-b');
const fallback = $('#hero-fallback');
if (fallback) {
  fallback.src = HERO_POSTER;
  fallback.alt = "Façade extérieure de l'hôtel Lutetia à Paris, Maison Aurel";
}
const audioEl = $('#hero-ambience');
const sonBtn = $('#hero-son-toggle');
const tourUi = document.querySelector('.hero-tour-ui');
if (tourUi) tourUi.hidden = true;
const progress = $('#hero-progress');
if (progress) progress.innerHTML = '';
const clipMeta = { index: $('#hero-clip-index'), title: $('#hero-clip-title'), link: $('#hero-clip-link') };
if (clipMeta.title) clipMeta.title.textContent = '';
if (clipMeta.link) { clipMeta.link.hidden = true; clipMeta.link.removeAttribute('href'); }

let reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
let playing = true, sonOn = false;
let timer = null;
try { sonOn = localStorage.getItem('maisonAurelHeroSon') === 'on'; } catch {}
const audioUrl = (hotel && hotel.hero_audio_url) || '/media/hero-ambiance.mp3';

function loadHero() {
  va.poster = HERO_POSTER;
  va.src = HERO_VIDEO_SRC;
  va.muted = true; // autoplay muet autorisé par les navigateurs
  va.loop = true;
  va.load();
}

function posterOnly() {
  if (fallback) fallback.hidden = false;
  [va, vb].forEach(v => { if (v) v.poster = HERO_POSTER; });
  [va, vb].forEach(v => { if (v) { v.pause(); v.removeAttribute('src'); v.load(); v.classList.remove('show'); } });
  if (timer) { clearInterval(timer); timer = null; }
  document.body.classList.add('hero-poster-only');
}

function startHero() {
  if (timer) clearInterval(timer);
  if (reduced || !HERO_VIDEO_SRC) { posterOnly(); return; }
  loadHero();
  va.classList.add('show');
  document.body.classList.remove('hero-poster-only');
  try { va.play(); } catch {}
}

function setSon(on) {
  sonOn = on;
  try { localStorage.setItem('maisonAurelHeroSon', on ? 'on' : 'off'); } catch {}
  if (sonBtn) { sonBtn.setAttribute('aria-pressed', String(on)); sonBtn.setAttribute('aria-label', on ? 'Couper le son' : 'Activer le son'); sonBtn.classList.toggle('on', on); }
  va.muted = !on;
  if (on && audioEl && audioUrl) {
    audioEl.src = audioUrl; audioEl.volume = 0.3;
    audioEl.play().catch(() => {});
  } else if (audioEl) { audioEl.pause(); audioEl.removeAttribute('src'); audioEl.load(); }
}
if (sonBtn) sonBtn.addEventListener('click', () => setSon(!sonOn));

document.addEventListener('visibilitychange', () => {
  if (document.hidden) { if (audioEl && !audioEl.paused) audioEl.pause(); va.pause(); }
  else if (playing && !reduced && !document.hidden) { try { va.play().catch(() => {}); } catch {} }
});
matchMedia('(prefers-reduced-motion: reduce)').addEventListener('change', e => {
  reduced = e.matches;
  if (reduced) { if (timer) clearInterval(timer); timer = null; posterOnly(); }
  else startHero();
});

startHero();

if (sonBtn && HERO_VIDEO_SRC) {
  fetch(audioUrl, { method: 'HEAD' }).then(r => { sonBtn.hidden = !r.ok; }).catch(() => { sonBtn.hidden = true; });
} else if (sonBtn) sonBtn.hidden = true;
}
