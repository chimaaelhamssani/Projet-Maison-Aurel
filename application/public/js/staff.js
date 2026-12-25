// Espace employé / administrateur MAISON AUREL (API Spring Boot). Les droits sont vérifiés côté serveur ; ici on masque seulement ce qui est interdit.
import { api, session, me, logout, fullName, esc, eur2, fmtDate } from "./api.js";
import { bindSelectSearch } from "./select-search.js";

const $ = (s, r = document) => r.querySelector(s);
const ROLE_LABEL = { admin: "Administrateur", dg: "Directeur général", operations: "Directeur des opérations", reception: "Réception", reservation: "Réservations", housekeeping: "Housekeeping", laundry: "Blanchisserie", fnb: "Restaurant / Spa", finance: "Finance / Caisse" };
const CONSUMPTION_TRANSITIONS = { demandee: ["en_cours", "livree", "annulee"], en_cours: ["livree", "annulee"], livree: [], annulee: [] };
const REQUEST_TRANSITIONS = { demandee: ["confirmee", "refusee", "annulee"], confirmee: ["en_cours", "refusee", "annulee"], en_cours: ["realisee", "annulee"], realisee: [], refusee: [], annulee: [] };
const RESTAURANT_TRANSITIONS = { demandee: ["confirmee", "annulee"], confirmee: ["terminee", "annulee"], terminee: [], annulee: [] };
const SPA_TRANSITIONS = { demandee: ["confirmee", "annulee"], confirmee: ["en_cours", "annulee"], en_cours: ["terminee", "annulee"], terminee: [], annulee: [] };
const LAUNDRY_TRANSITIONS = { recue: ["lavage", "annulee"], lavage: ["sechage", "annulee"], sechage: ["repassage", "annulee"], repassage: ["prete", "annulee"], prete: ["livree", "annulee"], livree: [], annulee: [] };
const transitionOptions = (current, transitions) => [current, ...(transitions[current] || [])]
  .map(state => `<option value="${esc(state)}"${state === current ? " selected" : ""}>${esc(state)}</option>`).join("");
let user = null, sessionError = null, viewGeneration = 0;
try { user = await me(); } catch (error) { sessionError = error; }
if (sessionError) $("#view").innerHTML = `<p class="status on err" role="alert">${esc(sessionError.message)}</p>`;
else if (!user) location.replace("login.html?next=staff.html");
else if (user.role === "client") location.replace("account.html");
else {
const role = user.role;
$("#who").textContent = `${fullName(user)} · ${ROLE_LABEL[role] || role}`;
$("#out").onclick = () => { logout(); location.href = "login.html"; };
const dlg = $("#dlg"); $("#dlg-x").onclick = () => dlg.close();
const view = $("#view");
const say = (el, m, err) => { el.textContent = m; el.className = "status on" + (err ? " err" : ""); };
const fail = e => `<p class="status on err">${esc(e.message)}</p>`;
const can = (...r) => r.includes(role);
const day = v => String(v).slice(0, 10);

const TABS = [
  { id: "bord", label: "Tableau de bord", roles: ["admin", "dg", "operations", "finance"] },
  { id: "res", label: "Réservations", roles: ["admin", "reception", "reservation", "dg", "operations", "finance"] },
  { id: "sej", label: "Séjours & consommations", roles: ["reception", "fnb", "laundry", "dg", "operations", "finance", "housekeeping"] },
  { id: "fac", label: "Factures & paiements", roles: ["admin", "reception", "finance", "dg"] },
  { id: "rec", label: "Réclamations affectées", roles: ["admin", "dg", "operations", "reception", "housekeeping", "laundry", "fnb"] },
  { id: "requests", label: "Demandes de service", roles: ["admin", "operations", "reception", "housekeeping", "laundry", "fnb"] },
  { id: "laundry", label: "Blanchisserie", roles: ["admin", "reception", "finance", "laundry"] },
  { id: "shifts", label: "Planning des shifts", roles: ["admin", "dg", "operations", "reception", "reservation", "housekeeping", "laundry", "fnb", "finance"] },
  { id: "rooms", label: "État des chambres", roles: ["admin", "reception", "operations", "housekeeping"] },
  { id: "dispo", label: "Chambres disponibles", roles: ["reception", "reservation", "operations", "housekeeping"] },
  { id: "admin", label: "Administration", roles: ["admin"] }
].filter(t => t.roles.includes(role));

const VIEWS = {
  async bord() {
    const [occ, fid, movements, rooms, serviceRevenue] = await Promise.all([
      api("/stats/occupation"), can("admin", "dg", "finance") ? api("/stats/fidelite") : [],
      api("/stats/mouvements"), api("/stats/chambres"), api("/stats/services")
    ]);
    const last = occ[occ.length - 1], avg = occ.length ? occ.reduce((s, x) => s + Number(x.taux_occupation), 0) / occ.length : 0;
    const roomCounts = Object.groupBy ? Object.groupBy(rooms, r => r.etat) : rooms.reduce((acc, r) => ((acc[r.etat] ||= []).push(r), acc), {});
    const stateLabels = { sale: "Sale", propre: "Propre", inspectee: "Inspectée", prete: "Prête", occupee: "Occupée", hors_service: "Hors service" };
    const arrivals = movements.filter(x => x.type_mouvement === "arrivee");
    const departures = movements.filter(x => x.type_mouvement === "depart");
    return `<h1>Tableau de bord</h1><div class="st-cards"><div class="st-card">Taux d'occupation moyen<b>${avg.toFixed(1)} %</b></div><div class="st-card">Dernier mois (${esc(last?.mois || "—")})<b>${last ? Number(last.taux_occupation).toFixed(1) : "—"} %</b></div><div class="st-card">ADR dernier mois<b>${last ? eur2(last.adr) : "—"}</b></div><div class="st-card">RevPAR dernier mois<b>${last ? eur2(last.revpar) : "—"}</b></div></div>
<h2>Taux d'occupation mensuel</h2><div class="st-scroll"><table><thead><tr><th>Mois</th><th>Nuitées vendues</th><th>Nuitées disponibles</th><th>Taux</th><th>ADR</th><th>RevPAR</th></tr></thead><tbody>${occ.map(o => `<tr><td>${esc(o.mois)}</td><td>${o.nuitees_vendues}</td><td>${o.nuitees_disponibles}</td><td>${Number(o.taux_occupation).toFixed(1)} %</td><td>${eur2(o.adr)}</td><td>${eur2(o.revpar)}</td></tr>`).join("")}</tbody></table></div>
<div class="two"><section><h2>Arrivées du jour (${arrivals.length})</h2>${arrivals.length ? `<ul>${arrivals.map(x => `<li>${esc(x.prenom)} ${esc(x.nom)} · ${esc(x.categorie)} · réservation n° ${x.num_reservation}</li>`).join("")}</ul>` : "<p>Aucune arrivée aujourd'hui.</p>"}</section><section><h2>Départs du jour (${departures.length})</h2>${departures.length ? `<ul>${departures.map(x => `<li>${esc(x.prenom)} ${esc(x.nom)} · ${esc(x.categorie)} · réservation n° ${x.num_reservation}</li>`).join("")}</ul>` : "<p>Aucun départ aujourd'hui.</p>"}</section></div>
<h2>État des chambres</h2><div class="st-cards">${Object.entries(roomCounts).map(([state, values]) => `<div class="st-card">${esc(stateLabels[state] || state)}<b>${values.length}</b></div>`).join("")}</div>
<h2>Chiffre d'affaires des services</h2><div class="st-scroll"><table><thead><tr><th>Service</th><th>Type</th><th>Chiffre d'affaires</th></tr></thead><tbody>${serviceRevenue.map(x => `<tr><td>${esc(x.libelle)}</td><td>${esc(x.type_service)}</td><td>${eur2(x.chiffre_affaires)}</td></tr>`).join("")}</tbody></table></div>
${fid.length ? `<h2>Fidélité des clients</h2><div class="st-scroll"><table><thead><tr><th>Client</th><th>Séjours facturés</th><th>Dépensé</th><th>Points</th><th>Niveau</th></tr></thead><tbody>${fid.map(c => `<tr><td>${esc(c.prenom)} ${esc(c.nom)}</td><td>${c.sejours_factures}</td><td>${eur2(c.total_depense)}</td><td>${c.points}</td><td>${esc(c.niveau)}</td></tr>`).join("")}</tbody></table></div>` : ""}`;
  },
  async res() {
    const [list, stays, cats] = await Promise.all([api("/reservations"), api("/sejours").catch(() => []), api("/categories", { auth: false })]);
    window._ctx = { list, stays, cats };
    const desk = can("admin", "reception", "reservation");
    return `<h1>Réservations</h1>${desk ? `<details><summary>Nouvelle réservation (pour un client)</summary><form class="st-form" id="nr"><label>N° client<input name="c" type="number" min="1" required></label><label>Rechercher une catégorie<input name="cat-search" type="search" autocomplete="off"></label><label>Catégorie<select name="cat" required>${cats.map(c => `<option value="${c.id_categorie}">${esc(c.libelle)}</option>`).join("")}</select></label><label>Arrivée<input type="date" name="a" required></label><label>Départ<input type="date" name="d" required></label><label>Adultes<input type="number" name="adults" min="1" max="4" value="2" required></label><label>Enfants<input type="number" name="children" min="0" max="4" value="0" required></label><button class="btn" type="submit">Créer</button><span class="status" id="nrs"></span></form></details>` : ""}
<div class="st-scroll"><table><thead><tr><th>N°</th><th>Client</th><th>Catégorie</th><th>Séjour</th><th>Pers.</th><th>Chambre</th><th>Statut</th><th>Prévu</th><th></th></tr></thead><tbody>${list.map(r => { const c = cats.find(x => x.id_categorie === r.id_categorie) || {}, s = stays.find(x => x.num_reservation === r.num_reservation);
      const acts = [];
      if (can("admin", "reception", "reservation") && ["en_attente", "confirmee"].includes(r.statut)) acts.push(`<button data-cancel="${r.num_reservation}">Annuler</button>`);
      if (can("admin", "reception") && r.statut === "confirmee" && !r.num_chambre) acts.push(`<button class="pri" data-checkin="${r.num_reservation}">Check-in / attribuer chambre</button>`);
      if (can("admin", "reception") && r.statut === "en_cours" && s) acts.push(`<button class="pri" data-out="${s.num_sejour}">Check-out</button>`);
      if (can("admin", "dg", "operations", "reception") && ["en_attente", "confirmee", "en_cours"].includes(r.statut)) acts.push(`<button data-hotel-cancel="${r.num_reservation}">Annuler (hôtel)</button>`);
      return `<tr><td>${r.num_reservation}</td><td>${esc(r.prenom || "")} ${esc(r.nom || "")} (n° ${r.id_client})</td><td>${esc(c.libelle || "")}</td><td>${fmtDate(r.date_arrivee)} → ${fmtDate(r.date_depart)}</td><td>${r.nb_adultes + r.nb_enfants}</td><td>${r.num_chambre ?? "—"}</td><td>${esc(r.statut)}</td><td>${eur2(r.montant_prevu)}</td><td class="st-act">${acts.join("")}</td></tr>`; }).join("")}</tbody></table></div>`;
  },
  async sej() {
    const stays = await api("/sejours");
    window._stays = stays;
    if (!can("reception", "finance", "dg", "operations"))
      return `<h1>Séjours & consommations</h1><p>Accès limité aux séjours en cours et aux informations nécessaires à votre département.</p><div class="st-scroll"><table><thead><tr><th>Séjour</th><th>Chambre</th><th>Arrivée</th><th></th></tr></thead><tbody>${stays.map(s => `<tr><td>${s.num_sejour}</td><td>${s.num_chambre ?? "—"}</td><td>${fmtDate(s.date_checkin)}</td><td class="st-act"><button class="pri" data-cons="${s.num_sejour}">Consommations</button></td></tr>`).join("")}</tbody></table></div>`;
    return `<h1>Séjours & consommations</h1><div class="st-scroll"><table><thead><tr><th>Séjour</th><th>Client</th><th>Chambre</th><th>Nuitées</th><th>Services</th><th>Taxe</th><th>Déjà payé</th><th></th></tr></thead><tbody>${stays.map(s => `<tr><td>${s.num_sejour}</td><td>${esc(s.prenom)} ${esc(s.nom)}</td><td>${s.num_chambre ?? "—"}</td><td>${eur2(s.montant_nuitees)}</td><td>${eur2(s.montant_services)}</td><td>${eur2(s.taxe_sejour)}</td><td>${eur2(s.deja_paye)}</td><td class="st-act"><button class="pri" data-cons="${s.num_sejour}">Consommations</button></td></tr>`).join("")}</tbody></table></div>`;
  },
  async fac() {
    const [f, payments] = await Promise.all([api("/factures"), api("/paiements")]);
    const refunds = payments.filter(p => p.type_paiement === "remboursement");
    return `<h1>Factures & paiements</h1><div class="st-scroll"><table><thead><tr><th>Facture</th><th>Séjour</th><th>Émise le</th><th>Nuitées</th><th>Services</th><th>TVA</th><th>Taxe</th><th>Total TTC</th></tr></thead><tbody>${f.map(x => `<tr><td>${x.num_facture}</td><td>${x.num_sejour}</td><td>${fmtDate(x.date_emission)}</td><td>${eur2(x.montant_nuitees)}</td><td>${eur2(x.montant_services)}</td><td>${eur2(x.montant_tva)}</td><td>${eur2(x.montant_taxe_sejour)}</td><td><b>${eur2(x.total_ttc)}</b></td></tr>`).join("")}</tbody></table></div>
<h2>Paiements enregistrés</h2><div class="st-scroll"><table><thead><tr><th>Date</th><th>Réservation</th><th>Type</th><th>Mode</th><th>Montant</th><th>Remboursement</th></tr></thead><tbody>${payments.map(p => `<tr><td>${fmtDate(p.date_paiement)}</td><td>${p.num_reservation}</td><td>${esc(p.type_paiement)}</td><td>${esc(p.mode_paiement)}</td><td>${eur2(p.montant)}</td><td>${esc(p.statut_remboursement || "—")}${can("finance", "dg", "admin") && p.type_paiement === "remboursement" && p.statut_remboursement === "a_traiter" ? ` <button data-refund-done="${p.id_paiement}">Marquer effectué</button>` : ""}</td></tr>`).join("")}</tbody></table></div>
${can("reception", "finance", "admin") ? `<h2>Enregistrer un paiement ou un remboursement</h2><form class="st-form" id="pay"><label>N° réservation<input name="r" type="number" min="1" required></label><label>Montant (€)<input name="m" type="number" min="0.01" step="0.01" required></label><label>Type<select name="t"><option value="acompte">Acompte</option><option value="solde">Solde</option><option value="remboursement">Remboursement</option></select></label><label>Référence du paiement d'origine (remboursement)<input name="origine" type="number" min="1"></label><label>Mode<select name="mo"><option value="carte">Carte</option><option value="especes">Espèces</option><option value="virement">Virement</option></select></label><button class="btn" type="submit">Enregistrer</button><span class="status" id="pays"></span></form>` : ""}`;
  },
  async requests() {
    const [rows, restaurant] = await Promise.all([
      api("/service-requests"), api("/restaurant/reservations")
    ]);
    let spa = [], spaError = "";
    try { spa = await api("/spa/reservations"); }
    catch (error) { spaError = error.message; }
    return `<h1>Demandes de service</h1>${rows.length ? `<div class="st-scroll"><table><thead><tr><th>Date</th><th>Client</th><th>Service</th><th>Quantité</th><th>Statut</th></tr></thead><tbody>${rows.map(r => `<tr><td>${esc(String(r.date_heure).replace("T", " ").slice(0, 16))}</td><td>${esc(r.prenom || "")} ${esc(r.nom || "")}</td><td>${esc(r.libelle)}</td><td>${r.quantite}</td><td><select data-request-status data-stay="${r.num_sejour}" data-service="${r.id_service}" data-date="${esc(r.date_heure)}">${transitionOptions(r.statut, REQUEST_TRANSITIONS)}</select></td></tr>`).join("")}</tbody></table></div>` : `<p>Aucune demande de service.</p>`}<h2>Demandes et réservations spa</h2>${spaError ? `<p class="status on err" role="alert">Impossible de charger les demandes spa : ${esc(spaError)}</p>` : spa.length ? `<div class="st-scroll"><table><thead><tr><th>Date</th><th>Client</th><th>Prestation</th><th>Personnes</th><th>Durée</th><th>Statut</th></tr></thead><tbody>${spa.map(r => `<tr><td>${esc(String(r.date_heure).replace("T", " ").slice(0, 16))}</td><td>${esc(r.prenom || "")} ${esc(r.nom || "")} · ${esc(r.email || "")}</td><td>${esc(r.service || "")}</td><td>${r.nb_personnes}</td><td>${r.est_exemple !== false ? "À confirmer" : `${r.duree_minutes} min`}</td><td><select data-spa-status="${r.id_reservation_spa}">${transitionOptions(r.statut, SPA_TRANSITIONS)}</select></td></tr>`).join("")}</tbody></table></div>` : `<p>Aucune demande spa.</p>`}<h2>Réservations restaurant &amp; bar</h2>${restaurant.length ? `<div class="st-scroll"><table><thead><tr><th>Date</th><th>Client</th><th>Lieu</th><th>Personnes</th><th>Allergies / message</th><th>Statut</th></tr></thead><tbody>${restaurant.map(r => `<tr><td>${esc(String(r.date_reservation))} · ${esc(String(r.heure_reservation).slice(0,5))}</td><td>${esc(r.prenom || "")} ${esc(r.nom || "")}</td><td>${esc(r.lieu)}</td><td>${r.nb_personnes}</td><td>${esc(r.allergies || "")}${r.remarques ? `<br>${esc(r.remarques)}` : ""}</td><td><select data-restaurant-status="${r.id_reservation_restaurant}">${transitionOptions(r.statut, RESTAURANT_TRANSITIONS)}</select></td></tr>`).join("")}</tbody></table></div>` : `<p>Aucune réservation restaurant ou bar.</p>`}`;
  },
  async laundry() {
    const rows = await api("/laundry/orders");
    return `<h1>Commandes de blanchisserie</h1>${rows.length ? `<div class="st-scroll"><table><thead><tr><th>Commande</th><th>Date</th><th>Client</th><th>Articles</th><th>Express</th><th>Montant</th><th>Statut</th></tr></thead><tbody>${rows.map(r => {
      let articles = r.articles;
      if (typeof articles === "string") articles = JSON.parse(articles);
      if (!Array.isArray(articles)) throw new Error("Format de la liste d'articles de blanchisserie invalide.");
      const status = can("admin", "reception", "laundry")
        ? `<select data-laundry-status="${esc(r.id_commande)}">${transitionOptions(r.statut, LAUNDRY_TRANSITIONS)}</select>`
        : `<span>${esc(r.statut)}</span>`;
      return `<tr><td>${esc(String(r.id_commande))}</td><td>${fmtDate(r.date_commande)}</td><td>${esc(r.prenom)} ${esc(r.nom)}</td><td>${(articles || []).map(a => `${esc(a.article)} × ${a.quantite} (${esc(a.service)})`).join("<br>")}</td><td>${r.express ? "Oui" : "Non"}</td><td>${eur2(r.montant)}</td><td>${status}</td></tr>`;
    }).join("")}</tbody></table></div>` : `<p>Aucune commande de blanchisserie.</p>`}`;
  },
  async shifts() {
    const rows = await api("/shifts");
    const manager = can("admin", "dg", "operations");
    const employees = manager ? await api("/admin/employes") : [];
    window._shiftEmployees = employees;
    return `<h1>Planning des shifts</h1>${manager ? `<h2>Planifier un shift ou un remplacement</h2><form class="st-form" id="shift-form"><label>Rechercher un employé<input name="employee-search" type="search" autocomplete="off"></label><label>Employé absent / planifié<select name="employee" required>${employees.map(e => `<option value="${e.id_employe}">${esc(e.prenom)} ${esc(e.nom)} · ${esc(e.departement || e.role)}</option>`).join("")}</select></label><label>Jour<input name="jour" type="date" required></label><label>Début<input name="debut" type="time" required></label><label>Fin<input name="fin" type="time" required></label><label>Poste<input name="poste" maxlength="80" required></label><label class="chk"><input name="absence" type="checkbox"> Signaler une absence</label><label>Motif d'absence<input name="motif" maxlength="300"></label><label>Rechercher un remplaçant<input name="replacement-search" type="search" autocomplete="off"></label><label>Remplaçant (même département)<select name="replacement"><option value="">Aucun</option>${employees.map(e => `<option value="${e.id_employe}">${esc(e.prenom)} ${esc(e.nom)} · ${esc(e.departement || e.role)}</option>`).join("")}</select></label><button class="btn" type="submit">Enregistrer le shift</button><span class="status" id="shift-status"></span></form>` : ""}
<div class="st-scroll"><table><thead><tr><th>Jour</th><th>Début</th><th>Fin</th><th>Département</th><th>Employé</th><th>Poste</th><th>Absence</th><th>Remplaçant</th><th>Statut</th>${manager ? "<th></th>" : ""}</tr></thead><tbody>${rows.map(r => `<tr><td>${fmtDate(r.jour)}</td><td>${esc(String(r.heure_debut).slice(0, 5))}</td><td>${esc(String(r.heure_fin).slice(0, 5))}</td><td>${esc(r.departement || "")}</td><td>${esc(r.prenom)} ${esc(r.nom)}</td><td>${esc(r.poste)}</td><td>${r.absence ? esc(r.motif_absence || "Oui") : "Non"}</td><td>${esc([r.prenom_remplacant, r.nom_remplacant].filter(Boolean).join(" ") || "—")}</td><td>${esc(r.statut)}</td>${manager ? `<td>${r.statut === "planifie" ? `<button data-shift-cancel="${r.id_shift}">Annuler</button>` : ""}</td>` : ""}</tr>`).join("")}</tbody></table></div>`;
  },
  async rooms() {
    const rows = await api("/rooms");
    const labels = { sale: "Sale", propre: "Propre", inspectee: "Inspectée", prete: "Prête", occupee: "Occupée", hors_service: "Hors service" };
    const states = ["sale", "propre", "inspectee", "prete", "hors_service"];
    return `<h1>État des chambres</h1><p class="muted">Les chambres occupées sont protégées contre toute modification manuelle.</p><div class="st-scroll"><table><thead><tr><th>Chambre</th><th>Catégorie</th><th>Étage</th><th>État</th><th>Client / séjour</th></tr></thead><tbody>${rows.map(r => `<tr><td>${r.num_chambre}</td><td>${esc(r.categorie)}</td><td>${r.etage}</td><td><select data-room-status="${r.num_chambre}" data-previous="${esc(r.etat)}"${r.etat === "occupee" ? " disabled" : ""}>${states.map(s => `<option value="${s}"${s === r.etat ? " selected" : ""}>${labels[s]}</option>`).join("")}${r.etat === "occupee" ? `<option value="occupee" selected>${labels.occupee}</option>` : ""}</select></td><td>${esc([r.prenom, r.nom].filter(Boolean).join(" ") || (r.num_sejour ? `Séjour n° ${r.num_sejour}` : "—"))}</td></tr>`).join("")}</tbody></table></div>`;
  },
  async rec() {
    const rows = await api("/reclamations");
    const category = {
      chambre: "Chambre et équipements", proprete: "Propreté", reception: "Réception",
      restaurant: "Restaurant", spa: "Spa", blanchisserie: "Blanchisserie",
      facturation: "Facturation", paiement: "Paiement", reservation: "Réservation",
      maintenance: "Maintenance", personnel: "Personnel", autre: "Autre"
    };
    const labelStatus = { ouverte: "Reçue", en_cours: "En cours de traitement", resolue: "Résolue" };
    const rowsHtml = rows.map(r => {
      const requestType = r.type_interaction === "remarque" ? "Remarque" : "Réclamation";
      const client = r.demandeur || [r.prenom, r.nom].filter(Boolean).join(" ") || "Client";
      const search = `${r.id_reclamation} ${client} ${r.email_demandeur || ""} ${r.message || ""}`.toLocaleLowerCase("fr");
      const message = String(r.message || "");
      const subject = message.match(/^Objet\s*:\s*([^\r\n]+)/i)?.[1] || "—";
      return `<tr data-complaint-row data-search="${esc(search)}" data-category="${esc(r.type_concerne)}" data-status="${esc(r.statut)}"><td>#${r.id_reclamation}<br><span class="muted">${requestType}</span></td><td>${fmtDate(r.date_reclamation)}</td><td>${esc(client)}<br><span class="muted">${esc(r.email_demandeur || "")}</span></td><td>${esc(category[r.type_concerne] || r.type_concerne)}</td><td><strong>${esc(subject)}</strong><br>${esc(message.replace(/^Objet\s*:\s*[^\r\n]+\s*/i, ""))}</td><td><select data-complaint-status="${r.id_reclamation}" aria-label="Statut de la demande ${r.id_reclamation}">${[["ouverte", "Reçue"], ["en_cours", "En cours de traitement"], ["resolue", "Résolue"]].map(([value, title]) => `<option value="${value}"${r.statut === value ? " selected" : ""}>${title}</option>`).join("")}</select></td><td><button type="button" data-complaint-detail="${r.id_reclamation}">Détails / réponse</button></td></tr>`;
    }).join("");
    return `<h1>Réclamations et remarques</h1><p class="muted">Vous voyez uniquement les demandes autorisées par votre rôle et votre affectation.</p>
<div class="st-form"><label>Recherche (référence, client ou texte)<input id="complaint-search" type="search"></label><label>Catégorie<select id="complaint-category-filter"><option value="">Toutes</option>${Object.entries(category).map(([value, title]) => `<option value="${value}">${esc(title)}</option>`).join("")}</select></label><label>Statut<select id="complaint-status-filter"><option value="">Tous</option><option value="ouverte">Reçue</option><option value="en_cours">En cours de traitement</option><option value="resolue">Résolue</option></select></label></div>
${rowsHtml ? `<div class="st-scroll"><table><thead><tr><th>Référence / type</th><th>Date</th><th>Client</th><th>Catégorie</th><th>Objet / message</th><th>Statut</th><th></th></tr></thead><tbody>${rowsHtml}</tbody></table></div><p id="complaint-no-results" class="muted" hidden>Aucune demande ne correspond aux filtres.</p><section id="complaint-workspace" class="st-panel" hidden></section>` : `<p>Aucune demande ne vous est affectée pour le moment.</p>`}`;
  },
  async dispo() {
    return `<h1>Chambres disponibles</h1><form class="st-form" id="dv"><label>Arrivée<input type="date" name="a" required></label><label>Départ<input type="date" name="d" required></label><label>Adultes<input type="number" name="adults" min="1" max="4" value="2" required></label><label>Enfants<input type="number" name="children" min="0" max="4" value="0" required></label><button class="btn" type="submit">Rechercher</button></form><div id="dr"></div>`;
  },
  async admin() {
    return `<h1>Administration</h1><p class="muted">Gestion des données de référence. Les suppressions respectent les liens historiques; un client est désactivé sans effacer son historique.</p><div class="st-form"><label>Table<select id="tb">${Object.keys(ADMIN).map(t => `<option>${t}</option>`).join("")}</select></label></div><div id="tbv"></div>
<h2>Configuration de l'hôtel</h2><div id="hotel-settings"><p>Chargement…</p></div>
<h2>Gestion des employés</h2><div id="employee-management"><p>Chargement…</p></div>
<h2>Tarifs saisonniers</h2><div id="tariffs"></div><h2>Permissions des rôles</h2><div id="role-permissions"></div><h2>Journal d'audit</h2><div id="audit-log"></div>
<h2>Compte utilisateur</h2><form class="st-form" id="cs"><label>N° de compte<input name="i" type="number" min="1" required></label><label>Statut<select name="s"><option value="actif">Actif</option><option value="bloque">Bloqué</option><option value="desactive">Désactivé</option></select></label><button class="btn" type="submit">Appliquer</button><span class="status" id="css"></span></form>`;
  }
};

const ADMIN = {
  categorie_chambre: ["id_hotel", "libelle", "description", "capacite", "superficie", "type_lit", "prix_base", "image"],
  chambre: ["num_chambre", "id_categorie", "etage"],
  saison: ["libelle", "date_debut", "date_fin"],
  service: ["id_hotel", "libelle", "type_service", "prix_unitaire", "disponible"],
  spa_parametre: ["id_service", "duree_minutes", "heure_ouverture", "heure_fermeture", "capacite", "est_exemple", "conditions"],
  forfait: ["id_hotel", "libelle", "description", "prix"],
  offre: ["id_hotel", "code_offre", "titre", "description", "taux_remise", "date_debut", "date_fin", "image"],
  equipement: ["libelle", "type_equipement"],
  client: ["civilite", "nom", "prenom", "email", "telephone", "pays", "num_piece_identite"],
  evenement: ["id_hotel", "titre", "description", "date_debut", "date_fin", "capacite", "image_url", "actif"],
  faq: ["question", "reponse", "categorie", "ordre_affichage", "actif"]
};
const KEY = { categorie_chambre: "id_categorie", chambre: "num_chambre", saison: "id_saison", service: "id_service", spa_parametre: "id_service", forfait: "id_forfait", offre: "id_offre", equipement: "id_equipement", client: "id_client", evenement: "id_evenement", faq: "id_faq" };
const inputFor = (c, v = "") => ["publie", "actif", "disponible", "est_exemple"].includes(c)
  ? `<input type="checkbox" name="${c}"${v === true || v === "true" ? " checked" : ""}>`
  : /date_/.test(c) ? `<input type="date" name="${c}" value="${esc(day(v || ""))}">`
    : /^heure_/.test(c) ? `<input type="time" name="${c}" value="${esc(String(v || "").slice(0, 5))}">`
    : `<input name="${c}" value="${esc(v ?? "")}">`;
const formBody = (form, columns) => {
  const body = {};
  columns.forEach(column => {
    const field = form.elements.namedItem(column);
    if (field.type === "checkbox") body[column] = field.checked;
    else if (field.value !== "") body[column] = field.value;
  });
  return body;
};

async function drawTable(name) {
  const box = $("#tbv"); box.textContent = "Chargement…";
  try {
    const rows = await api("/admin/" + name), cols = ADMIN[name], key = KEY[name];
    window._rows = rows;
    box.innerHTML = `<div class="st-scroll"><table><thead><tr><th>${key}</th>${cols.map(c => `<th>${c}</th>`).join("")}<th>Actions</th></tr></thead><tbody>${rows.map(r => `<tr><td>${r[key]}</td>${cols.map(c => `<td>${esc(String(r[c] ?? "").slice(0, 60))}</td>`).join("")}<td class="st-act"><button data-edit="${r[key]}">Modifier</button>${name === "spa_parametre" ? "" : `<button data-delete="${r[key]}">Supprimer</button>`}</td></tr>`).join("")}</tbody></table></div>
<h2>Ajouter</h2><form class="st-form" id="af">${cols.map(c => `<label>${c}${inputFor(c)}</label>`).join("")}<button class="btn" type="submit">Ajouter</button><span class="status" id="afs"></span></form>`;
    $("#af").onsubmit = async e => { e.preventDefault(); const f = e.target, body = formBody(f, cols);
      try { await api("/admin/" + name, { method: "POST", body }); drawTable(name); } catch (err) { say($("#afs"), err.message, true); } };
    box.querySelectorAll("[data-edit]").forEach(b => b.onclick = () => { const r = window._rows.find(x => String(x[key]) === b.dataset.edit);
      $("#dlg-body").innerHTML = `<h2>Modifier ${name} n° ${r[key]}</h2><form class="st-form" id="ef">${cols.filter(c => c !== key).map(c => `<label>${c}${inputFor(c, r[c])}</label>`).join("")}<button class="btn" type="submit">Enregistrer</button><span class="status" id="efs"></span></form>`; dlg.showModal();
      $("#ef").onsubmit = async e => { e.preventDefault(); const f = e.target, body = formBody(f, cols.filter(c => c !== key));
        try { await api(`/admin/${name}/${r[key]}`, { method: "PUT", body }); dlg.close(); drawTable(name); } catch (err) { say($("#efs"), err.message, true); } }; });
    box.querySelectorAll("[data-delete]").forEach(b => b.onclick = async () => {
      const row = window._rows.find(x => String(x[key]) === b.dataset.delete);
      if (!row || !confirm(`Supprimer ${name} n° ${row[key]} ? Les liens historiques peuvent interdire cette action.`)) return;
      try { await api(`/admin/${name}/${row[key]}`, { method: "DELETE" }); drawTable(name); }
      catch (err) { say($("#afs"), err.message, true); }
    });
  } catch (e) { box.innerHTML = fail(e); }
}

async function loadHotelSettings() {
  const box = $("#hotel-settings");
  try {
    let config = await api("/configuration", { auth: false });
    const fields = [
      ["nom", "Nom de l'hôtel", "text", true],
      ["adresse", "Adresse", "text", true],
      ["ville", "Ville", "text", true],
      ["telephone", "Téléphone", "tel", true],
      ["email", "E-mail", "email", true],
      ["horaires", "Horaires", "text", false],
      ["devise", "Devise", "text", true]
    ];
    const inputs = () => fields.map(([name, label, type, required]) =>
      `<label>${label}<input name="${name}" type="${type}" value="${esc(config[name] ?? "")}"${required ? " required" : ""}></label>`
    ).join("");
    box.innerHTML = `<form class="st-form" id="hotel-settings-form">${inputs()}<button class="btn" type="submit">Enregistrer la configuration</button><span class="status" id="hotel-settings-status" role="status"></span></form>`;
    $("#hotel-settings-form").onsubmit = async event => {
      event.preventDefault();
      const form = event.currentTarget;
      const body = Object.fromEntries(fields.map(([name]) => [name, form.elements.namedItem(name).value.trim()]));
      try {
        config = await api("/admin/configuration", { method: "PUT", body });
        fields.forEach(([name]) => { form.elements.namedItem(name).value = config[name] ?? ""; });
        say($("#hotel-settings-status"), "Configuration enregistrée.");
      } catch (error) { say($("#hotel-settings-status"), error.message, true); }
    };
  } catch (error) { box.innerHTML = fail(error); }
}

async function loadEmployeeManagement() {
  const box = $("#employee-management");
  try {
    const [employees, roleRows, hotels] = await Promise.all([
      api("/admin/employes"), api("/admin/role-permissions"), api("/admin/hotels")
    ]);
    const roles = [...new Map(roleRows.map(row => [row.id_role, {
      id_role: row.id_role, code_role: row.code_role, libelle: row.libelle, departement: row.departement
    }])).values()];
    const roleOptions = (selected, includeBlank) =>
      `${includeBlank ? `<option value="">Conserver le rôle actuel</option>` : ""}${roles.map(item =>
        `<option value="${item.id_role}"${item.id_role === selected ? " selected" : ""}>${esc(item.libelle)} · ${esc(item.departement)}</option>`
      ).join("")}`;
    const statusOptions = selected =>
      `<option value="">Conserver le statut</option>${[
        ["actif", "Actif"], ["bloque", "Bloqué"], ["desactive", "Désactivé"]
      ].map(([value, label]) => `<option value="${value}"${selected === value ? " selected" : ""}>${label}</option>`).join("")}`;
    box.innerHTML = `<p class="status" id="employee-feedback" role="status"></p>
<div class="st-scroll"><table><thead><tr><th>Employé</th><th>E-mail</th><th>Nom</th><th>Prénom</th><th>Téléphone</th><th>Rôle</th><th>Statut du compte</th><th></th></tr></thead><tbody>${employees.map(employee => {
      const states = [...new Set(String(employee.statut_compte || "").split(",").map(value => value.trim()).filter(Boolean))];
      const status = states.length === 1 ? states[0] : "";
      const deleted = status === "supprime";
      return `<tr data-employee="${employee.id_employe}"><td>${employee.id_employe}</td><td>${esc(employee.email || "—")}</td><td><input name="nom" maxlength="60" value="${esc(employee.nom)}" required${deleted ? " disabled" : ""}></td><td><input name="prenom" maxlength="60" value="${esc(employee.prenom)}" required${deleted ? " disabled" : ""}></td><td><input name="telephone" maxlength="20" value="${esc(employee.telephone || "")}" required${deleted ? " disabled" : ""}></td><td><select name="id_role" required${deleted ? " disabled" : ""}>${roleOptions(employee.id_role, false)}</select></td><td><span>${esc(employee.statut_compte || "—")}</span><select name="statut"${deleted ? " disabled" : ""}>${statusOptions(status)}</select></td><td><button type="button" data-employee-save="${employee.id_employe}"${deleted ? " disabled" : ""}>Enregistrer</button>${deleted ? "" : ` <button type="button" data-employee-delete="${employee.id_employe}">Supprimer</button>`}</td></tr>`;
    }).join("")}</tbody></table></div>
<h3>Créer un compte employé</h3><form class="st-form" id="employee-create"><label>E-mail professionnel<input name="email" type="email" maxlength="120" required></label><label>Mot de passe initial<input name="mot_de_passe" type="password" minlength="8" pattern="(?=.*[0-9]).{8,}" autocomplete="new-password" title="8 caractères minimum et au moins un chiffre" required></label><label>Nom<input name="nom" maxlength="60" required></label><label>Prénom<input name="prenom" maxlength="60" required></label><label>Téléphone<input name="telephone" maxlength="20" required></label><label>Rôle<select name="id_role" required>${roleOptions(null, false)}</select></label><label>Hôtel<select name="id_hotel" required>${hotels.map(hotel => `<option value="${hotel.id_hotel}">${esc(hotel.nom)}</option>`).join("")}</select></label><label>Date d'embauche<input name="date_embauche" type="date"></label><button class="btn" type="submit"${roles.length && hotels.length ? "" : " disabled"}>Créer l'employé</button></form>`;
    box.querySelectorAll("[data-employee-save]").forEach(button => button.onclick = async () => {
      const row = button.closest("tr");
      const invalid = row.querySelector(":invalid");
      if (invalid) { invalid.reportValidity(); return; }
      try {
        const values = {
          nom: row.querySelector('[name="nom"]').value.trim(),
          prenom: row.querySelector('[name="prenom"]').value.trim(),
          telephone: row.querySelector('[name="telephone"]').value.trim(),
          id_role: Number(row.querySelector('[name="id_role"]').value)
        };
        const status = row.querySelector('[name="statut"]').value;
        if (status) values.statut = status;
        await api(`/admin/employes/${button.dataset.employeeSave}`, { method: "PUT", body: values });
        await loadEmployeeManagement();
        const feedback = $("#employee-feedback");
        if (feedback) say(feedback, "Employé mis à jour.");
      } catch (error) { say($("#employee-feedback"), error.message, true); }
    });
    box.querySelectorAll("[data-employee-delete]").forEach(button => button.onclick = async () => {
      if (!confirm("Supprimer logiquement cet employé ? Son historique sera conservé.")) return;
      try {
        await api(`/admin/employes/${button.dataset.employeeDelete}`, { method: "DELETE" });
        await loadEmployeeManagement();
        const feedback = $("#employee-feedback");
        if (feedback) say(feedback, "Employé supprimé logiquement; son historique est conservé.");
      } catch (error) { say($("#employee-feedback"), error.message, true); }
    });
    $("#employee-create").onsubmit = async event => {
      event.preventDefault();
      const form = event.currentTarget;
      const body = {
        email: form.elements.namedItem("email").value.trim(),
        mot_de_passe: form.elements.namedItem("mot_de_passe").value,
        nom: form.elements.namedItem("nom").value.trim(),
        prenom: form.elements.namedItem("prenom").value.trim(),
        telephone: form.elements.namedItem("telephone").value.trim(),
        id_role: Number(form.elements.namedItem("id_role").value),
        id_hotel: Number(form.elements.namedItem("id_hotel").value),
        date_embauche: form.elements.namedItem("date_embauche").value || null
      };
      try {
        await api("/admin/employes", { method: "POST", body });
        await loadEmployeeManagement();
        const feedback = $("#employee-feedback");
        if (feedback) say(feedback, "Employé créé.");
      } catch (error) { say($("#employee-feedback"), error.message, true); }
    };
  } catch (error) { box.innerHTML = fail(error); }
}

async function consDialog(sejour) {
  const [cons, services] = await Promise.all([api("/consommations/" + sejour), api("/services", { auth: false })]);
  const edit = can("reception", "fnb");
  const allowedTypes = role === "fnb" ? ["restaurant", "spa"] : role === "laundry" ? ["blanchisserie"] : null;
  const availableServices = services.filter(s => s.type_service !== "blanchisserie"
    && (!allowedTypes || allowedTypes.includes(s.type_service)));
  $("#dlg-body").innerHTML = `<h2>Consommations du séjour n° ${sejour}</h2>${cons.length ? `<div class="st-scroll"><table><thead><tr><th>Date</th><th>Service</th><th>Qté</th><th>Montant</th><th>Statut</th></tr></thead><tbody>${cons.map(c => `<tr><td>${esc(String(c.date_heure).replace("T", " ").slice(0, 16))}</td><td>${esc(c.libelle)}</td><td>${c.quantite}</td><td>${eur2(c.quantite * c.prix_applique)}</td><td>${edit && c.type_flux === "consommation" ? `<select data-st="${esc(c.reference)}" data-svc="${c.id_service}">${transitionOptions(c.statut, CONSUMPTION_TRANSITIONS)}</select>` : esc(c.statut)}</td></tr>`).join("")}</tbody></table></div>` : "<p>Aucune consommation.</p>"}
${role === "laundry" ? `<p class="muted">Les commandes et leurs étapes se gèrent dans l'onglet Blanchisserie.</p>` : ""}${edit ? `<h3>Ajouter une consommation</h3><form class="st-form" id="cf"><label>Rechercher un service<input name="service-search" type="search" autocomplete="off"></label><label>Service<select name="s">${availableServices.map(s => `<option value="${s.id_service}">${esc(s.libelle)} – ${eur2(s.prix_unitaire)}</option>`).join("")}</select></label><label>Quantité<input type="number" name="q" min="1" value="1"></label><button class="btn" type="submit"${availableServices.length ? "" : " disabled"}>Ajouter</button></form>` : ""}<div class="status" id="cst"></div>`;
  const serviceSearch = $("#dlg-body [name=\"service-search\"]"), serviceSelect = $("#dlg-body [name=\"s\"]");
  if (serviceSearch && serviceSelect) bindSelectSearch(serviceSearch, serviceSelect, availableServices, {
    valueOf: s => s.id_service, labelOf: s => `${s.libelle} – ${eur2(s.prix_unitaire)}`, placeholder: "Choisir un service"
  });
  dlg.showModal();
  $("#cf")?.addEventListener("submit", async e => { e.preventDefault(); const f = e.target;
    try { await api("/consommations", { method: "POST", body: { num_sejour: sejour, id_service: +f.s.value, quantite: +f.q.value } }); consDialog(sejour); } catch (err) { say($("#cst"), err.message, true); } });
  $("#dlg-body").querySelectorAll("[data-st]").forEach(sel => sel.onchange = async () => {
    try { await api(`/consommations/${sejour}/statut`, { method: "POST", body: { statut: sel.value, id_service: +sel.dataset.svc, reference: sel.dataset.st } }); say($("#cst"), "Statut mis à jour."); } catch (err) { say($("#cst"), err.message, true); } });
}

async function checkinDialog(id) {
  const r = window._ctx.list.find(x => x.num_reservation === id), cat = window._ctx.cats.find(c => c.id_categorie === r.id_categorie);
  let free;
  try { free = await api(`/disponibilites?arrivee=${day(r.date_arrivee)}&depart=${day(r.date_depart)}&personnes=${r.nb_adultes + r.nb_enfants}&reservation=${id}`); }
  catch (e) { $("#dlg-body").innerHTML = fail(e); dlg.showModal(); return; }
  $("#dlg-body").innerHTML = `<h2>Check-in et attribution de la chambre · réservation n° ${id}</h2>${free.length ? `<form class="st-form" id="cfm"><label>Rechercher une chambre<input name="room-search" type="search" autocomplete="off"></label><label>Chambre prête (${esc(cat.libelle)})<select name="c">${free.map(x => `<option value="${x.num_chambre}">n° ${x.num_chambre} · étage ${x.etage}</option>`).join("")}</select></label><button class="btn" type="submit">Effectuer le check-in</button></form>` : "<p>Aucune chambre prête et disponible de cette catégorie sur ces dates.</p>"}<div class="status" id="cfs"></div>`;
  const roomSearch = $("#dlg-body [name=\"room-search\"]"), roomSelect = $("#dlg-body [name=\"c\"]");
  if (roomSearch && roomSelect) bindSelectSearch(roomSearch, roomSelect, free, {
    valueOf: room => room.num_chambre,
    labelOf: room => `n° ${room.num_chambre} · étage ${room.etage}`,
    placeholder: "Choisir une chambre prête"
  });
  dlg.showModal();
  $("#cfm")?.addEventListener("submit", async e => { e.preventDefault(); try { await api(`/checkin/${id}`, { method: "POST", body: { num_chambre: +e.target.c.value } }); dlg.close(); go("res"); } catch (err) { say($("#cfs"), err.message, true); } });
}

function bind(id) {
  view.querySelectorAll("[data-checkin]").forEach(b => b.onclick = () => checkinDialog(+b.dataset.checkin));
  view.querySelectorAll("[data-cancel]").forEach(b => b.onclick = async () => { if (!confirm("Annuler cette réservation ?")) return; try { await api(`/reservations/${b.dataset.cancel}/annuler`, { method: "POST" }); go("res"); } catch (e) { alert(e.message); } });
  view.querySelectorAll("[data-hotel-cancel]").forEach(b => b.onclick = async () => {
    const motif = prompt("Motif de l'annulation par l'hôtel :");
    if (motif === null) return;
    try { await api(`/reservations/${b.dataset.hotelCancel}/annuler-hotel`, { method: "POST", body: { motif } }); go("res"); }
    catch (e) { alert(e.message); }
  });
  view.querySelectorAll("[data-out]").forEach(b => b.onclick = async () => { try { const f = await api(`/checkout/${b.dataset.out}`, { method: "POST" }); alert(`Check-out effectué. Facture n° ${f.num_facture ?? ""} : total TTC ${f.total_ttc ?? ""} €`); go("res"); } catch (e) { alert(e.message); } });
  view.querySelectorAll("[data-cons]").forEach(b => b.onclick = () => consDialog(+b.dataset.cons).catch(e => alert(e.message)));
  view.querySelectorAll("[data-complaint-status]").forEach(sel => sel.onchange = async () => {
    try { await api(`/reclamations/${sel.dataset.complaintStatus}/statut`, { method: "PUT", body: { statut: sel.value } }); go("rec"); }
    catch (e) { alert(e.message); go("rec"); }
  });
  const complaintSearch = $("#complaint-search", view);
  const complaintCategory = $("#complaint-category-filter", view);
  const complaintStatus = $("#complaint-status-filter", view);
  const filterComplaints = () => {
    const query = (complaintSearch?.value || "").trim().toLocaleLowerCase("fr");
    const category = complaintCategory?.value || "";
    const status = complaintStatus?.value || "";
    let visible = 0;
    view.querySelectorAll("[data-complaint-row]").forEach(row => {
      const matches = (!query || row.dataset.search.includes(query))
        && (!category || row.dataset.category === category)
        && (!status || row.dataset.status === status);
      row.hidden = !matches;
      if (matches) visible++;
    });
    const empty = $("#complaint-no-results", view);
    if (empty) empty.hidden = visible > 0;
  };
  complaintSearch?.addEventListener("input", filterComplaints);
  complaintCategory?.addEventListener("change", filterComplaints);
  complaintStatus?.addEventListener("change", filterComplaints);
  view.querySelectorAll("[data-complaint-detail]").forEach(button => button.onclick = async () => {
    const id = button.dataset.complaintDetail;
    const workspace = $("#complaint-workspace", view);
    if (!workspace) return;
    workspace.hidden = false;
    workspace.textContent = "Chargement de l'historique…";
    try {
      const [requests, history] = await Promise.all([
        api("/reclamations"), api(`/reclamations/${id}/historique`)
      ]);
      const request = requests.find(item => String(item.id_reclamation) === id);
      if (!request) throw new Error("Demande introuvable.");
      const events = history.map(item => `<li><time>${fmtDate(item.date_action)}</time><strong>${esc(item.libelle)}${item.nouveau_statut ? ` · ${esc(item.nouveau_statut)}` : ""}</strong>${item.message ? `<p>${esc(item.message)}</p>` : ""}</li>`).join("");
      workspace.innerHTML = `<h2>Demande n° ${esc(id)}</h2><p><strong>${esc(request.type_interaction === "remarque" ? "Remarque" : "Réclamation")}</strong> · ${esc(request.type_concerne)} · ${esc(request.statut)}</p><p>${esc(request.message)}</p><h3>Historique</h3>${events ? `<ol class="complaint-timeline">${events}</ol>` : `<p class="muted">Aucun événement supplémentaire.</p>`}<form id="complaint-message-form" class="st-form"><label>Type de message<select name="visibilite"><option value="client">Réponse visible par le client</option><option value="interne">Note interne</option></select></label><label>Message<textarea name="message" maxlength="1500" required></textarea></label><button class="btn" type="submit">Enregistrer le message</button><span class="status" id="complaint-message-status" role="status"></span></form>`;
      const form = $("#complaint-message-form", workspace);
      form.onsubmit = async event => {
        event.preventDefault();
        if (!confirm("Enregistrer ce message dans l'historique de la demande ?")) return;
        const submit = form.querySelector('button[type="submit"]');
        submit.disabled = true;
        try {
          await api(`/reclamations/${id}/messages`, { method: "POST", body: {
            visibilite: form.elements.namedItem("visibilite").value,
            message: form.elements.namedItem("message").value.trim()
          } });
          go("rec");
        } catch (error) {
          const status = $("#complaint-message-status", workspace);
          if (status) { status.textContent = error.message; status.className = "status on err"; }
        } finally { submit.disabled = false; }
      };
    } catch (error) {
      workspace.innerHTML = `<p class="status on err" role="alert">Impossible d'ouvrir la demande : ${esc(error.message)}</p>`;
    }
  });
  view.querySelectorAll("[data-request-status]").forEach(sel => sel.onchange = async () => {
    try {
      await api("/service-requests/status", { method: "PUT", body: {
        num_sejour: +sel.dataset.stay, id_service: +sel.dataset.service,
        date_heure: sel.dataset.date, statut: sel.value
      } });
      go("requests");
    } catch (e) { alert(e.message); go("requests"); }
  });
  view.querySelectorAll("[data-restaurant-status]").forEach(sel => sel.onchange = async () => {
    try {
      await api(`/restaurant/reservations/${sel.dataset.restaurantStatus}/status`, {
        method: "PUT", body: { statut: sel.value }
      });
      go("requests");
    } catch (e) { alert(e.message); go("requests"); }
  });
  view.querySelectorAll("[data-spa-status]").forEach(sel => sel.onchange = async () => {
    try {
      await api(`/spa/reservations/${sel.dataset.spaStatus}/status`, {
        method: "PUT", body: { statut: sel.value }
      });
      go("requests");
    } catch (e) { alert(e.message); go("requests"); }
  });
  view.querySelectorAll("[data-laundry-status]").forEach(sel => sel.onchange = async () => {
    try {
      await api(`/laundry/orders/${sel.dataset.laundryStatus}/status`, { method: "PUT", body: { statut: sel.value } });
      go("laundry");
    } catch (e) { alert(e.message); go("laundry"); }
  });
  view.querySelectorAll("[data-shift-cancel]").forEach(b => b.onclick = async () => {
    if (!confirm("Annuler ce shift ?")) return;
    try { await api(`/shifts/${b.dataset.shiftCancel}/annuler`, { method: "PUT" }); go("shifts"); }
    catch (e) { alert(e.message); }
  });
  view.querySelectorAll("[data-room-status]").forEach(sel => sel.onchange = async () => {
    try {
      await api(`/rooms/${sel.dataset.roomStatus}/status`, { method: "PUT", body: { etat: sel.value } });
      go("rooms");
    } catch (e) {
      sel.value = sel.dataset.previous;
      alert(e.message);
    }
  });
  const nr = $("#nr"); if (nr) {
    nr.a.min = nr.d.min = new Date().toISOString().slice(0, 10);
    bindSelectSearch(nr.querySelector('[name="cat-search"]'), nr.cat, window._ctx.cats, {
      valueOf: c => c.id_categorie, labelOf: c => c.libelle, placeholder: "Choisir une catégorie"
    });
    nr.onsubmit = async e => { e.preventDefault();
      try { const r = await api("/reservations", { method: "POST", body: { id_client: +nr.elements.namedItem("c").value, id_categorie: +nr.elements.namedItem("cat").value, date_arrivee: nr.elements.namedItem("a").value, date_depart: nr.elements.namedItem("d").value, nb_adultes: +nr.elements.namedItem("adults").value, nb_enfants: +nr.elements.namedItem("children").value } }); say($("#nrs"), `Demande n° ${r.num_reservation} créée (statut : ${r.statut}).`); go("res"); } catch (err) { say($("#nrs"), err.message, true); } };
  }
  const shiftForm = $("#shift-form");
  if (shiftForm) {
    const employees = window._shiftEmployees || [];
    bindSelectSearch(shiftForm.elements.namedItem("employee-search"), shiftForm.elements.namedItem("employee"), employees, {
      valueOf: e => e.id_employe, labelOf: e => `${e.prenom} ${e.nom} · ${e.departement || e.role}`, placeholder: "Choisir un employé"
    });
    bindSelectSearch(shiftForm.elements.namedItem("replacement-search"), shiftForm.elements.namedItem("replacement"), employees, {
      valueOf: e => e.id_employe, labelOf: e => `${e.prenom} ${e.nom} · ${e.departement || e.role}`, placeholder: "Aucun"
    });
  }
  const pay = $("#pay");
  if (pay) {
    pay.t.onchange = () => { pay.origine.required = pay.t.value === "remboursement"; };
    pay.onsubmit = async e => { e.preventDefault();
    try {
      await api("/paiements", { method: "POST", body: {
        num_reservation: +pay.r.value, montant: pay.m.value, type_paiement: pay.t.value,
        mode_paiement: pay.mo.value, id_paiement_origine: pay.origine.value ? +pay.origine.value : null
      } });
      say($("#pays"), pay.t.value === "remboursement" ? "Remboursement enregistré dans la file de traitement." : "Paiement enregistré.");
      pay.reset(); go("fac");
    } catch (err) { say($("#pays"), err.message, true); } };
  }
  view.querySelectorAll("[data-refund-done]").forEach(b => b.onclick = async () => {
    if (!confirm("Confirmer que le remboursement a effectivement été transmis ?")) return;
    try { await api(`/paiements/${b.dataset.refundDone}/remboursement/terminer`, { method: "POST" }); go("fac"); }
    catch (e) { alert(e.message); }
  });
  const shifts = $("#shift-form"); if (shifts) shifts.onsubmit = async e => {
    e.preventDefault();
    const f = e.currentTarget;
    try {
      await api("/shifts", { method: "POST", body: {
        id_employe: +f.employee.value, jour: f.jour.value, heure_debut: f.debut.value,
        heure_fin: f.fin.value, poste: f.poste.value.trim(), absence: f.absence.checked,
        motif_absence: f.motif.value.trim() || null,
        id_employe_remplacant: f.replacement.value ? +f.replacement.value : null
      } });
      go("shifts");
    } catch (err) { say($("#shift-status"), err.message, true); }
  };
  const dv = $("#dv"); if (dv) dv.onsubmit = async e => { e.preventDefault(); const out = $("#dr"); out.textContent = "Recherche…";
    const people = Number(dv.elements.namedItem("adults").value) + Number(dv.elements.namedItem("children").value);
    if (people < 1) { out.textContent = "Indiquez au moins un adulte."; return; }
    try { const l = await api(`/disponibilites?arrivee=${dv.a.value}&depart=${dv.d.value}&personnes=${people}`, { auth: false });
      out.innerHTML = l.length ? `<div class="st-scroll"><table><thead><tr><th>Chambre</th><th>Catégorie</th><th>Étage</th><th>Capacité</th><th>Prix du séjour</th></tr></thead><tbody>${l.map(x => `<tr><td>${x.num_chambre}</td><td>${esc(x.categorie)}</td><td>${x.etage}</td><td>${x.capacite}</td><td>${eur2(x.prix_total)}</td></tr>`).join("")}</tbody></table></div>` : "<p>Aucune chambre libre.</p>"; } catch (err) { out.innerHTML = fail(err); } };
  if (id === "admin") { const tb = $("#tb"); tb.onchange = () => drawTable(tb.value); drawTable(tb.value);
    loadHotelSettings();
    loadEmployeeManagement();
    Promise.all([
      api("/admin/role-permissions"), api("/admin/audit"),
      api("/admin/tarifs"), api("/admin/categorie_chambre"), api("/admin/saison")
    ]).then(([permissions, audit, tariffs, categories, seasons]) => {
      $("#tariffs").innerHTML = `<div class="st-scroll"><table><thead><tr><th>Catégorie</th><th>Saison</th><th>Début</th><th>Fin</th><th>Prix / nuit (€)</th><th></th></tr></thead><tbody>${tariffs.map(t => `<tr><td>${esc(t.categorie)}</td><td>${esc(t.saison)}</td><td>${fmtDate(t.date_debut)}</td><td>${fmtDate(t.date_fin)}</td><td><input type="number" min="0.01" step="0.01" value="${esc(t.prix_nuit)}" data-tariff-price="${t.id_categorie}" data-season="${t.id_saison}"></td><td><button data-tariff-save="${t.id_categorie}" data-season="${t.id_saison}">Enregistrer</button></td></tr>`).join("")}</tbody></table></div>
<h3>Ajouter ou mettre à jour un tarif</h3><form id="tariff-form" class="st-form"><label>Rechercher une catégorie<input name="category-search" type="search" autocomplete="off"></label><label>Catégorie<select name="category">${categories.map(c => `<option value="${c.id_categorie}">${esc(c.libelle)}</option>`).join("")}</select></label><label>Rechercher une saison<input name="season-search" type="search" autocomplete="off"></label><label>Saison<select name="season">${seasons.map(s => `<option value="${s.id_saison}">${esc(s.libelle)}</option>`).join("")}</select></label><label>Prix par nuit (€)<input name="price" type="number" min="0.01" step="0.01" required></label><button class="btn" type="submit">Enregistrer</button><span class="status" id="tariff-status"></span></form>`;
      const tariffForm = $("#tariff-form");
      bindSelectSearch(tariffForm.elements.namedItem("category-search"), tariffForm.elements.category, categories, {
        valueOf: c => c.id_categorie, labelOf: c => c.libelle, placeholder: "Choisir une catégorie"
      });
      bindSelectSearch(tariffForm.elements.namedItem("season-search"), tariffForm.elements.season, seasons, {
        valueOf: s => s.id_saison, labelOf: s => s.libelle, placeholder: "Choisir une saison"
      });
      $("#tariffs").querySelectorAll("[data-tariff-save]").forEach(button => button.onclick = async () => {
        const price = $("#tariffs").querySelector(`[data-tariff-price="${button.dataset.tariffSave}"][data-season="${button.dataset.season}"]`);
        try {
          await api(`/admin/tarifs/${button.dataset.tariffSave}/${button.dataset.season}`, { method: "PUT", body: { prix_nuit: price.value } });
          button.textContent = "Enregistré";
        } catch (err) { alert(err.message); }
      });
      $("#tariff-form").onsubmit = async e => {
        e.preventDefault();
        const form = e.currentTarget;
        try {
          await api("/admin/tarifs", { method: "POST", body: {
            id_categorie: +form.elements.category.value,
            id_saison: +form.elements.season.value,
            prix_nuit: form.elements.price.value
          } });
          say($("#tariff-status"), "Tarif enregistré.");
          go("admin");
        } catch (err) { say($("#tariff-status"), err.message, true); }
      };
      const renderRolePermissions = rows => {
        const roles = [...new Map(rows.map(row => [row.id_role, row])).values()];
        const codes = [...new Set(rows.map(row => row.code_permission))].sort();
        $("#role-permissions").innerHTML = `<h3>Ajouter ou réactiver une permission connue</h3>
<form class="st-form" id="role-permission-add"><label>Rôle<select name="role" required>${roles.map(row => `<option value="${row.id_role}">${esc(row.libelle)}</option>`).join("")}</select></label><label>Permission<select name="permission" required>${codes.map(code => `<option value="${esc(code)}">${esc(code)}</option>`).join("")}</select></label><button class="btn" type="submit"${roles.length && codes.length ? "" : " disabled"}>Ajouter / réactiver</button><span class="status" id="role-permission-status" role="status"></span></form>
<div class="st-scroll"><table><thead><tr><th>Rôle</th><th>Département</th><th>Permission</th><th>Active</th></tr></thead><tbody>${rows.map(p => `<tr><td>${esc(p.libelle)}</td><td>${esc(p.departement || "")}</td><td>${esc(p.code_permission)}</td><td><input type="checkbox" data-permission-role="${p.id_role}" data-permission-code="${esc(p.code_permission)}"${p.actif ? " checked" : ""} aria-label="Activer ${esc(p.code_permission)} pour ${esc(p.libelle)}"></td></tr>`).join("")}</tbody></table></div>`;
        $("#role-permission-add").onsubmit = async event => {
          event.preventDefault();
          const form = event.currentTarget;
          try {
            await api(`/admin/role-permissions/${form.role.value}/${encodeURIComponent(form.permission.value)}`, { method: "POST" });
            renderRolePermissions(await api("/admin/role-permissions"));
            say($("#role-permission-status"), "Permission activée pour le rôle.");
          } catch (error) { say($("#role-permission-status"), error.message, true); }
        };
        $("#role-permissions").querySelectorAll("[data-permission-role]").forEach(input => input.onchange = async () => {
          try {
            await api(`/admin/role-permissions/${input.dataset.permissionRole}/${encodeURIComponent(input.dataset.permissionCode)}`, { method: "PUT", body: { actif: input.checked } });
          } catch (err) { input.checked = !input.checked; alert(err.message); }
        });
      };
      renderRolePermissions(permissions);
      $("#audit-log").innerHTML = `<div class="st-scroll"><table><thead><tr><th>Date</th><th>Utilisateur</th><th>Action</th><th>Entité</th><th>ID</th></tr></thead><tbody>${audit.map(a => `<tr><td>${fmtDate(a.date_action)}</td><td>${esc(a.utilisateur_base)}</td><td>${esc(a.action)}</td><td>${esc(a.entite)}</td><td>${esc(a.id_entite)}</td></tr>`).join("")}</tbody></table></div>`;
    }).catch(err => {
      $("#tariffs").innerHTML = fail(err);
      $("#role-permissions").innerHTML = fail(err);
      $("#audit-log").innerHTML = fail(err);
    });
    $("#cs").onsubmit = async e => { e.preventDefault(); const f = e.target; try { await api(`/admin/comptes/${f.i.value}/statut`, { method: "POST", body: { statut: f.s.value } }); say($("#css"), "Statut mis à jour."); } catch (err) { say($("#css"), err.message, true); } }; }
}

async function go(id) {
  const generation = ++viewGeneration;
  [...$("#tabs").children].forEach(b => b.setAttribute("aria-current", b.dataset.id === id));
  view.innerHTML = "<p>Chargement…</p>";
  try {
    const html = await VIEWS[id]();
    if (generation !== viewGeneration) return;
    view.innerHTML = html;
    bind(id);
  } catch (e) {
    if (generation !== viewGeneration) return;
    view.innerHTML = fail(e);
    if (e.status === 401) setTimeout(() => location.replace("login.html?next=staff.html"), 1200);
  }
}
if (TABS.length) {
  const laundryLink = TABS.some(t => t.id === "laundry")
    ? `<a class="st-tab-link" href="blanchisserie.html">Blanchisserie</a>`
    : "";
  $("#tabs").innerHTML = TABS.map(t => `<button type="button" data-id="${t.id}">${t.label}</button>`).join("") + laundryLink;
  $("#tabs").onclick = e => { const b = e.target.closest("button"); if (b) go(b.dataset.id); };
  const requestedTab = location.hash.slice(1);
  go(TABS.some(t => t.id === requestedTab) ? requestedTab : TABS[0].id);
}
else view.innerHTML = "<p>Votre rôle n'a pas encore de rubrique dans l'application.</p>";
}
