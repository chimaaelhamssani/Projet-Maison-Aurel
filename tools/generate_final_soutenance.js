const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");
const root = path.resolve(__dirname, "..");
const sharp = require(path.join(root, "application", "node_modules", "sharp"));
const { chromium } = require(path.join(root, "application", "node_modules", "playwright"));
const out = path.join(root, "livrables_soutenance");
const capDir = path.join(root, "presentation-assets", "captures-v2");
const schemasDir = path.join(out, "schemas");
const capsOut = path.join(out, "captures");
fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(schemasDir, { recursive: true });
fs.mkdirSync(capsOut, { recursive: true });

const capFiles = fs.readdirSync(capDir).filter(f => f.endsWith(".png")).sort();
for (const f of capFiles) fs.copyFileSync(path.join(capDir, f), path.join(capsOut, f));

function xml(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
function boxDiagram(title, tables, cols, footer) {
  const W = 1800, boxW = cols === 2 ? 840 : 560, gap = 28, startX = 45, startY = 95, lh = 25;
  const heights = tables.map(t => 46 + t[1].length * lh + 16);
  const rows = [];
  let y = startY, x = startX, rowH = 0;
  tables.forEach((t, i) => {
    if (i > 0 && i % cols === 0) { y += rowH + gap; x = startX; rowH = 0; }
    rows.push({ x, y, h: heights[i] });
    x += boxW + gap; rowH = Math.max(rowH, heights[i]);
  });
  const H = y + rowH + 70;
  let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><rect width="${W}" height="${H}" fill="#F7F4EE"/><text x="${W/2}" y="50" text-anchor="middle" font-family="Arial" font-size="30" font-weight="bold" fill="#18352F">${xml(title)}</text>`;
  tables.forEach((t, i) => {
    const r = rows[i];
    svg += `<rect x="${r.x}" y="${r.y}" width="${boxW}" height="${r.h}" rx="10" fill="#fff" stroke="#B9A16B" stroke-width="2"/><rect x="${r.x}" y="${r.y}" width="${boxW}" height="40" rx="10" fill="#18352F"/><text x="${r.x+14}" y="${r.y+27}" font-family="Arial" font-size="19" font-weight="bold" fill="#FFFFFF">${xml(t[0])}</text>`;
    t[1].forEach((line, n) => {
      const bold = /PK|FK|UNIQUE/.test(line);
      svg += `<text x="${r.x+14}" y="${r.y+67+n*lh}" font-family="Arial" font-size="16" fill="${bold ? '#18352F' : '#2B2A27'}">${xml(line)}</text>`;
    });
  });
  svg += `<text x="${W/2}" y="${H-24}" text-anchor="middle" font-family="Arial" font-size="14" fill="#64748B">${xml(footer)}</text></svg>`;
  return svg;
}

const mld = [
  ["COMPTE", ["id_compte PK", "email UNIQUE", "mot_de_passe", "email_verifie", "statut"]],
  ["CLIENT", ["id_client PK", "id_compte FK → compte", "civilite, nom, prenom", "email UNIQUE, telephone, pays"]],
  ["ROLE / EMPLOYE", ["id_role PK (code_role UNIQUE)", "id_employe PK", "id_compte FK → compte", "id_role FK → role, id_hotel FK"]],
  ["CATEGORIE_CHAMBRE", ["id_categorie PK", "id_hotel FK → hotel", "libelle, capacite, superficie", "type_lit, prix_base"]],
  ["CHAMBRE", ["num_chambre PK", "id_categorie FK → categorie_chambre", "etage, etat"]],
  ["SAISON / TARIFER", ["id_saison PK, libelle, dates", "(id_categorie, id_saison) PK", "id_categorie FK, id_saison FK", "prix_nuit"]],
  ["RESERVATION", ["num_reservation PK", "id_client FK → client", "id_categorie FK, num_chambre FK", "id_offre FK, id_forfait FK", "dates, adultes/enfants, statut, montant_prevu"]],
  ["SEJOUR", ["num_sejour PK", "num_reservation UNIQUE/FK", "id_employe_arrivee/depart FK", "date_checkin, date_checkout"]],
  ["CONSOMMER", ["(num_sejour, id_service, date_heure) PK", "num_sejour FK → sejour", "id_service FK → service", "quantite, prix_applique, statut"]],
  ["PAIEMENT", ["id_paiement PK", "num_reservation FK → reservation", "type_paiement, mode_paiement", "montant, statut_transaction"]],
  ["FACTURE", ["num_facture PK", "num_sejour UNIQUE/FK", "montant_nuitees, montant_services", "TVA, taxe_sejour, total_ttc"]],
  ["SERVICE", ["id_service PK", "id_hotel FK → hotel", "libelle, type_service", "prix_unitaire, disponible"]]
];
const mldSvg = boxDiagram("MLD — Modèle logique de données (tables principales)", mld, 3, "Source : base PostgreSQL active — 44 tables, 11 vues, 24 triggers");
fs.writeFileSync(path.join(schemasDir, "MLD.svg"), mldSvg);
sharp(Buffer.from(mldSvg)).resize({ width: 1800 }).png().toFile(path.join(schemasDir, "MLD.png"));

const mpd = [
  ["reservation", ["num_reservation SERIAL PK", "id_client INT NOT NULL FK", "id_categorie INT NOT NULL FK", "num_chambre INT NULL FK", "date_arrivee DATE NOT NULL, date_depart DATE NOT NULL", "nb_adultes/nb_enfants SMALLINT NOT NULL", "statut VARCHAR(12) CHECK (en_attente, confirmee, en_cours, terminee, annulee)", "montant_prevu NUMERIC(10,2) CHECK >= 0", "EXCLUDE GiST : pas de chevauchement actif / chambre"]],
  ["sejour", ["num_sejour SERIAL PK", "num_reservation INT NOT NULL UNIQUE FK", "id_employe_arrivee INT NOT NULL FK", "id_employe_depart INT NULL FK", "date_checkin TIMESTAMP NOT NULL", "date_checkout TIMESTAMP NULL", "CHECK date_checkout > date_checkin", "Trigger : solde exigé avant check-out"]],
  ["facture", ["num_facture SERIAL PK", "num_sejour INT NOT NULL UNIQUE FK", "date_emission TIMESTAMP NOT NULL", "montant_nuitees NUMERIC CHECK >= 0", "montant_services NUMERIC CHECK >= 0", "montant_tva NUMERIC CHECK >= 0", "montant_taxe_sejour NUMERIC CHECK >= 0", "total_ttc NUMERIC CHECK >= 0"]],
  ["consommer", ["num_sejour INT FK (PK)", "id_service INT FK (PK)", "date_heure TIMESTAMP (PK)", "quantite SMALLINT CHECK > 0", "prix_applique NUMERIC(10,2) CHECK >= 0", "statut VARCHAR(10) CHECK", "type_flux VARCHAR(20)", "Triggers : prix figé, transition contrôlée"]],
  ["paiement", ["id_paiement SERIAL PK", "num_reservation INT NOT NULL FK", "id_employe INT NULL FK", "type_paiement VARCHAR(20) CHECK", "mode_paiement VARCHAR(20) CHECK", "montant NUMERIC(10,2) CHECK > 0", "statut_transaction VARCHAR(20)", "id_paiement_origine INT NULL FK"]],
  ["client", ["id_client SERIAL PK", "id_compte INT NOT NULL FK", "civilite, nom, prenom VARCHAR", "email VARCHAR UNIQUE NOT NULL", "telephone, pays, adresse", "statut_compte VARCHAR(12) CHECK", "Trigger audit sur changement de statut"]],
  ["categorie_chambre", ["id_categorie SERIAL PK", "id_hotel INT NOT NULL FK", "libelle VARCHAR NOT NULL", "capacite SMALLINT CHECK > 0", "superficie SMALLINT CHECK > 0", "type_lit VARCHAR, prix_base NUMERIC", "UNIQUE (id_hotel, libelle)"]],
  ["chambre", ["num_chambre INT PK", "id_categorie INT NOT NULL FK", "etage SMALLINT NOT NULL", "etat VARCHAR(20) CHECK (sale, propre, inspectee, prete, occupee, hors_service)", "Trigger : transitions d'état contrôlées"]],
  ["tarifer", ["(id_categorie, id_saison) PK", "id_categorie INT FK", "id_saison INT FK", "prix_nuit NUMERIC(10,2) CHECK > 0", "Trigger : pas de chevauchement saisonnier"]],
  ["service", ["id_service SERIAL PK", "id_hotel INT NOT NULL FK", "libelle VARCHAR UNIQUE NOT NULL", "type_service VARCHAR NOT NULL", "prix_unitaire NUMERIC CHECK >= 0", "disponible BOOLEAN NOT NULL"]]
];
const mpdSvg = boxDiagram("MPD — Tables, types, clés et contraintes PostgreSQL", mpd, 2, "Source : catalogue PostgreSQL actif — 44 tables, 11 vues, 24 triggers, 517 contraintes");
fs.writeFileSync(path.join(schemasDir, "MPD.svg"), mpdSvg);
sharp(Buffer.from(mpdSvg)).resize({ width: 1800 }).png().toFile(path.join(schemasDir, "MPD.png"));

fs.copyFileSync(path.join(root, "conception", "MCD.svg"), path.join(schemasDir, "MCD.svg"));
(async () => {
  await sharp(path.join(root, "conception", "MCD.svg")).resize({ width: 2200 }).png().toFile(path.join(schemasDir, "MCD.png"));

  const caps = {};
  for (const f of capFiles) caps[f.replace(".png", "")] = "captures/" + f;

  const slide = (num, title, section, body, cls = "") => `<section class="slide ${cls}" data-num="${num}">
    <div class="topbar"></div>
    <header><h2>${title}</h2><span class="section">${section}</span></header>
    ${body}
    <footer><span>MAISON AUREL · Sujet 3 · Merise & Bases de données</span><span>${String(num).padStart(2, "0")}</span></footer>
  </section>`;

  const card = (h, b, color = "") => `<div class="card ${color}"><h3>${h}</h3><p>${b}</p></div>`;
  const bullets = arr => `<ul class="bullets">${arr.map(x => `<li>${x}</li>`).join("")}</ul>`;
  const twoShots = (a, b, la, lb) => `<div class="shots two">
    <figure><img src="${caps[a]}"><figcaption>${la}</figcaption></figure>
    <figure><img src="${caps[b]}"><figcaption>${lb}</figcaption></figure>
  </div>`;
  const oneShot = (a, l, note = "") => `<div class="shots one"><figure><img src="${caps[a]}"><figcaption>${l}${note ? " — " + note : ""}</figcaption></figure></div>`;

  let slides = [];
  let n = 0;
  // 01 title
  slides.push(`<section class="slide title-slide" data-num="1">
    <div class="title-bg"></div>
    <div class="title-content">
      <p class="eyebrow">SOUTENANCE DE PROJET</p>
      <h1>MAISON AUREL</h1>
      <h2>Gestion d'un établissement hôtelier</h2>
      <p class="subtitle">Sujet 3 · Réservations · Séjours · Services<br>Module Merise et Bases de Données</p>
      <p class="names">Noms du groupe : <b>à compléter</b><br>Professeur : <b>à compléter</b></p>
      <p class="meta">Année universitaire 2026 — 2027</p>
    </div>
  </section>`);

  slides.push(slide(++n, "Introduction : contexte", "INTRODUCTION", `
    <div class="grid2">
      ${card("Le projet", "Application locale de gestion d'un établissement hôtelier : catalogue, réservations, séjours et services.")}
      ${card("Le suivi métier", "Une réservation devient un séjour au check-in, puis les prestations sont consommées, payées et facturées au check-out.", "green")}
      ${card("L'architecture vérifiée", "Interface HTML / CSS / JavaScript · API REST Spring Boot (Java 21) · base PostgreSQL active.", "gold")}
      ${card("Le périmètre", "Réservations, chambres, saisons, séjours, services (restaurant, spa, blanchisserie), paiements simulés et factures.", "red")}
    </div>
    <p class="source">Source : code du dépôt et base PostgreSQL active <b>maison_aurel_propre_20261222_2245</b>.</p>`));

  slides.push(slide(++n, "Problématique métier", "PROBLÈME", `
    <div class="grid5">
      ${card("Doubles réservations", "Empêcher qu'une même chambre soit attribuée à deux séjours dont les plages se chevauchent.")}
      ${card("Suivi des séjours", "Relier réservation, catégorie, chambre physique, check-in, check-out et services consommés.", "green")}
      ${card("Facturation", "Figer nuitées, services, TVA, taxe de séjour et total TTC au départ.", "red")}
      ${card("Paiements", "Suivre acompte, solde, remboursement et statut de transaction.")}
      ${card("Limite connue", "Les paiements carte sont simulés : aucun PSP bancaire réel n'est connecté.", "red")}
    </div>`));

  slides.push(slide(++n, "Objectifs et technologies utilisées", "MÉTHODE", `
    <div class="grid4">
      ${card("Objectifs", "<b>Disponibilités fiables</b><br><b>Cohérence du séjour</b><br><b>Facturation traçable</b><br><b>Interfaces client et employé</b>")}
      ${card("Backend", "<b>Java 21</b><br><b>Spring Boot 3.4.1</b><br>API REST, JdbcTemplate<br>JavaMail, BCrypt", "green")}
      ${card("Frontend", "<b>HTML5</b><br><b>CSS3</b><br><b>JavaScript modules</b><br>Pages publiques et espaces authentifiés", "gold")}
      ${card("Base de données", "<b>PostgreSQL 19</b><br>Contraintes, index<br>Vues SQL, fonctions<br>Déclencheurs, btree_gist", "red")}
    </div>
    <p class="source">Extensions observées dans la base active : <b>btree_gist</b> (exclusion de plages de dates) et <b>pgcrypto</b> (hachage BCrypt).</p>`));

  slides.push(slide(++n, "Règles de gestion", "MERISE", `
    <div class="rules">
      <div class="rule"><b>RG1</b><span>Une chambre appartient à une catégorie et possède un état suivi (sale, propre, inspectée, prête, occupée, hors service).</span></div>
      <div class="rule"><b>RG2</b><span>Une réservation impose arrivée &lt; départ, une capacité suffisante, un statut contrôlé et un montant prévu.</span></div>
      <div class="rule"><b>RG3</b><span>Une même chambre physique ne peut pas accueillir deux réservations actives qui se chevauchent (contrainte d'exclusion GiST).</span></div>
      <div class="rule"><b>RG4</b><span>Un séjour est unique pour une réservation ; le check-in exige une réservation confirmée et le check-out clôt le séjour.</span></div>
      <div class="rule"><b>RG5</b><span>Une consommation est positive, rattachée à un séjour actif et porte un prix figé au moment de l'achat.</span></div>
      <div class="rule"><b>RG6</b><span>Le check-out exige un solde réglé ; la facture est unique par séjour et fige nuitées, services, TVA, taxe et total TTC.</span></div>
    </div>`));

  slides.push(slide(++n, "Dictionnaire des données — principales tables", "DONNÉES", `
    <div class="dict">
      ${card("CLIENT", "id_client PK · id_compte FK · civilité · nom · prénom · email UNIQUE · téléphone · pays · statut_compte")}
      ${card("CATEGORIE_CHAMBRE", "id_categorie PK · id_hotel FK · libellé · capacité · superficie · type_lit · prix_base", "green")}
      ${card("CHAMBRE", "num_chambre PK · id_categorie FK · étage · état", "gold")}
      ${card("RESERVATION", "num_reservation PK · id_client FK · id_categorie FK · num_chambre FK · dates · adultes/enfants · statut · montant_prevu", "red")}
      ${card("SEJOUR", "num_sejour PK · num_reservation UNIQUE/FK · employés arrivée/départ FK · date_checkin · date_checkout", "green")}
      ${card("CONSOMMER", "(num_sejour, id_service, date_heure) PK · quantité · prix_appliqué · statut · type_flux", "gold")}
      ${card("PAIEMENT", "id_paiement PK · num_reservation FK · type_paiement · mode_paiement · montant · statut_transaction")}
      ${card("FACTURE", "num_facture PK · num_sejour UNIQUE/FK · montant_nuitees · montant_services · TVA · taxe · total_ttc", "red")}
    </div>
    <p class="source">Dictionnaire complet des 44 tables fourni dans le document séparé.</p>`));

  slides.push(slide(++n, "MCD — Modèle conceptuel de données", "MERISE", `
    <div class="diagram-wrap"><img class="diagram" src="schemas/MCD.png"></div>
    <p class="source">Entités principales : Client · Catégorie · Chambre · Saison · Réservation · Séjour · Service · Paiement · Facture.</p>`));

  slides.push(slide(++n, "MLD — Modèle logique de données", "MERISE", `
    <div class="diagram-wrap"><img class="diagram contain" src="schemas/MLD.png"></div>`));

  slides.push(slide(++n, "MPD — Modèle physique PostgreSQL", "MERISE", `
    <div class="diagram-wrap"><img class="diagram contain" src="schemas/MPD.png"></div>`));

  slides.push(slide(++n, "MPD — Bilan des contraintes de la base active", "MERISE", `
    <div class="stats">
      <div class="stat"><b>44</b><span>tables</span></div>
      <div class="stat"><b>11</b><span>vues SQL</span></div>
      <div class="stat"><b>24</b><span>triggers</span></div>
      <div class="stat"><b>517</b><span>contraintes</span></div>
    </div>
    <div class="grid3">
      ${card("Clés et intégrité", "44 clés primaires<br>66 clés étrangères<br>25 contraintes UNIQUE<br>2 contraintes d'exclusion", "green")}
      ${card("Contrôles de valeurs", "92 contraintes CHECK<br>288 contraintes NOT NULL<br>Types, plages et statuts encadrés", "gold")}
      ${card("Règles SGBD", "Exclusion GiST : reservation et saison<br>Triggers BEFORE / AFTER<br>Vues métier de calcul", "red")}
    </div>
    <p class="source">Comptage live sur la base active, catalogue PostgreSQL (pg_constraint, information_schema).</p>`));

  slides.push(slide(++n, "Étude des traitements — MCT simplifié", "TRAITEMENTS", `
    <div class="mct">
      ${["Recherche|Dates + catégorie + personnes → disponibilité","Réservation|Créer / modifier / annuler → statut + montant","Check-in|Choisir chambre + employé → séjour créé","Prestations|Ajouter / suivre / livrer → consommations","Paiement|Acompte / solde / remboursement → solde à jour","Check-out|Contrôler solde + clôturer → facture unique"].map((x, i) => {
        const [a, b] = x.split("|");
        return `<div class="mct-step"><span class="num">${i + 1}</span><b>${a}</b><p>${b}</p></div>`;
      }).join("")}
    </div>
    <p class="source">Chaque traitement conserve sa trace métier et ses contrôles d'intégrité côté PostgreSQL.</p>`));

  slides.push(slide(++n, "Cycle de vie d'une réservation", "TRAITEMENTS", `
    <div class="life">
      <div class="state">en_attente<small>Créée</small></div><span class="arrow">→</span>
      <div class="state">confirmee<small>Confirmée</small></div><span class="arrow">→</span>
      <div class="state">en_cours<small>Séjour actif</small></div><span class="arrow">→</span>
      <div class="state">terminee<small>Clôturée</small></div>
      <div class="state red">annulee<small>Annulée</small></div>
    </div>
    <div class="grid2 tight">
      ${card("Règles de transition", "Machine à états stricte : <b>en_attente → confirmee / annulee</b>, <b>confirmee → en_cours / annulee</b>, <b>en_cours → terminee</b>.", "green")}
      ${card("Contrôles associés", "Contrôle des dates, capacité, disponibilité et tarif saisonnier. Après le check-out : solde vérifié puis facture générée.", "gold")}
    </div>
    <div class="stats small">
      <div class="stat"><b>44</b><span>en_attente</span></div><div class="stat"><b>5</b><span>confirmée</span></div>
      <div class="stat"><b>1</b><span>en_cours</span></div><div class="stat"><b>10</b><span>terminée</span></div><div class="stat"><b>6</b><span>annulée</span></div>
    </div>`));

  slides.push(slide(++n, "Vues SQL — rôles et exemple de résultat", "BASE DE DONNÉES", `
    <div class="views">
      ${card("v_reste_a_payer", "Solde restant par séjour — exemple : séjour 1, facture 615,00 €, payé 0,00 €.")}
      ${card("v_facture_sejour", "Lignes synthétiques de facture : nuitées, services, TVA, taxe, total TTC.", "green")}
      ${card("v_etat_chambres", "État opérationnel des chambres — exemple : chambre 106, Classique, sale.", "gold")}
      ${card("v_occupation_mensuelle", "Occupation par mois — exemple : 2026-07, 8 nuitées vendues sur 899, 0,89 %.", "red")}
      ${card("v_ca_service / v_ca_par_service", "Chiffre d'affaires par service et par type de prestation.")}
      ${card("v_fidelite_client", "Activité et fidélité client : séjours facturés, dépenses, points, niveau.", "green")}
    </div>
    <p class="source">11 vues actives : v_ca_par_service, v_ca_service, v_etat_chambres, v_facture_sejour, v_fidelite_client, v_mouvements_jour, v_note_sejour, v_occupation_mensuelle, v_remboursements_en_attente, v_reste_a_payer, v_taux_occupation_mensuel.</p>`));

  slides.push(slide(++n, "Triggers — règles appliquées et exemple de refus", "BASE DE DONNÉES", `
    <div class="views">
      ${card("t_reservation", "BEFORE INSERT/UPDATE : dates, capacité, contrôle de la chambre, disponibilité et tarif.")}
      ${card("t_verifier_transition_reservation", "Machine à états de la réservation.", "green")}
      ${card("t_valider_paiement / t_confirmer_apres_acompte", "Valide le paiement et confirme après encaissement de l'acompte.", "gold")}
      ${card("t_consommation / t_verifier_transition_consommation", "Prix figé, séjour actif, transitions autorisées.", "red")}
      ${card("t_verifier_solde_checkout", "BEFORE UPDATE sur sejour : refuse le check-out si le solde n'est pas réglé.")}
      ${card("t_audit_* / t_remboursement_annulation_*", "Journalise les changements et déclenche le remboursement à l'annulation.", "green")}
    </div>
    <div class="refusal"><b>Exemple réel de refus observé :</b> insertion d'une réservation sur la chambre 303 aux dates déjà occupées → <code>ERREUR : La chambre n'est pas prête ou appartient à une autre catégorie</code> (fonction <b>trg_controle_reservation()</b> appelée par <b>t_reservation</b>).</div>`));

  slides.push(slide(++n, "Interface client — accueil et chambres", "CAPTURES CLIENT", twoShots("01-accueil", "02-chambres", "Accueil public — hero, moteur de recherche de disponibilité", "Chambres & Suites — catalogue alimenté par l'API /api/categories")));

  slides.push(slide(++n, "Interface client — réservation et offres", "CAPTURES CLIENT", twoShots("03-reservation", "04-offres", "Réservation — étape 2 : chambres disponibles pour le 10–12 avril 2028", "Offres & forfaits — données publiées par l'hôtel")));

  slides.push(slide(++n, "Interface client — restaurant et spa", "CAPTURES CLIENT", twoShots("05-restaurant", "06-spa", "Restaurant & Bar — cartes et présentation", "Spa & Bien-être — prestations issues de la base")));

  slides.push(slide(++n, "Interface client — blanchisserie et espace personnel", "CAPTURES CLIENT", twoShots("07-blanchisserie", "08-espace-client", "Blanchisserie — demande de service liée au séjour", "Espace client — aperçu, points fidélité et prochaine réservation")));

  slides.push(slide(++n, "Interface employé — réception et check-in", "CAPTURES EMPLOYÉ", twoShots("09-reception", "10-checkin", "Réception — réservations, actions annuler / check-in / check-out", "Check-in — attribution d'une chambre de la catégorie réservée")));

  slides.push(slide(++n, "Interface employé — séjours et services", "CAPTURES EMPLOYÉ", twoShots("11-sejours-checkout", "12-services", "Séjours & consommations — nuitées, services, taxe, déjà payé", "Demandes de service — prestations, spa, restaurant")));

  slides.push(slide(++n, "Interface employé — factures et tableau de bord", "CAPTURES EMPLOYÉ", twoShots("13-factures-paiements", "14-tableau-bord", "Factures & paiements — facture TTC et journal des paiements", "Tableau de bord — occupation, ADR, RevPAR et chiffre d'affaires")));

  slides.push(slide(++n, "Conclusion, difficultés et scénario de démonstration", "CONCLUSION", `
    <div class="grid3">
      ${card("Conclusion", "La chaîne <b>réservation → séjour → services → paiement → facture</b> est modélisée et implémentée, avec des contrôles d'intégrité dans PostgreSQL.")}
      ${card("Difficultés rencontrées", "Accès aux écrans protégés selon les rôles.<br>Contrôle des transitions et des soldes.<br>Paiements bancaires réels hors périmètre (simulation).", "red")}
      ${card("Scénario de démonstration", "1. Recherche de disponibilités<br>2. Création / modification / annulation<br>3. Check-in<br>4. Ajout d'une prestation<br>5. Check-out<br>6. Consultation de la facture", "green")}
    </div>
    <div class="final-line">Base active vérifiée : <b>44 tables · 11 vues · 24 triggers · 517 contraintes</b><br>Captures réelles Playwright · comptes et données de test · e-mails et mots de passe masqués</div>`));

  slides.push(`<section class="slide thanks" data-num="${++n}">
    <div class="title-bg"></div>
    <div class="title-content"><p class="eyebrow">FIN DE LA PRÉSENTATION</p><h1>Merci</h1><h2>Questions</h2><p class="subtitle">Maison Aurel — Sujet 3<br>Merise et Bases de Données</p></div>
  </section>`);

  const total = slides.length;
  const html = `<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>MAISON AUREL — Soutenance</title>
<style>
@page { size: 13.333in 7.5in; margin: 0; }
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; background: #d9d4ca; font-family: "Segoe UI", Arial, sans-serif; color: #1F2933; }
.slide { position: relative; width: 1280px; height: 720px; overflow: hidden; background: #F7F4EE; page-break-after: always; margin: 0 auto; }
@media print { html, body { background: #fff; } .slide { margin: 0; } }
.topbar { position: absolute; left: 0; top: 0; width: 100%; height: 8px; background: #C9A36A; }
header { position: absolute; left: 48px; top: 22px; width: 1184px; display: flex; justify-content: space-between; align-items: baseline; }
header h2 { margin: 0; font-size: 28px; color: #18352F; letter-spacing: -.3px; }
header .section { font-size: 11px; font-weight: 700; color: #B08A4F; letter-spacing: 1.2px; }
footer { position: absolute; left: 48px; bottom: 14px; width: 1184px; display: flex; justify-content: space-between; font-size: 10px; color: #7A7469; letter-spacing: .4px; border-top: 1px solid #E4DED2; padding-top: 7px; }
.source { position: absolute; left: 48px; right: 48px; bottom: 44px; margin: 0; font-size: 12px; color: #64748B; text-align: right; }
.grid2 { position: absolute; left: 48px; top: 88px; width: 1184px; display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
.grid3 { position: absolute; left: 48px; top: 92px; width: 1184px; display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 16px; }
.grid4 { position: absolute; left: 48px; top: 96px; width: 1184px; display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; }
.grid5 { position: absolute; left: 48px; top: 110px; width: 1184px; display: grid; grid-template-columns: repeat(5, 1fr); gap: 12px; }
.card { background: #fff; border: 1px solid #E4DED2; border-left: 5px solid #C9A36A; border-radius: 9px; padding: 16px 18px; min-height: 120px; }
.card.green { border-left-color: #2F7D6D; } .card.red { border-left-color: #A33A32; } .card.gold { border-left-color: #C9A36A; }
.card h3 { margin: 0 0 8px; font-size: 16px; color: #18352F; }
.card p { margin: 0; font-size: 14px; line-height: 1.42; }
.grid5 .card { min-height: 250px; } .grid5 .card h3 { font-size: 16px; } .grid5 .card p { font-size: 14px; }
.grid4 .card { min-height: 260px; } .grid4 .card p { font-size: 15px; line-height: 1.6; }
.bullets { position: absolute; left: 70px; top: 100px; width: 1130px; margin: 0; padding: 0 0 0 22px; }
.bullets li { font-size: 21px; line-height: 1.45; margin-bottom: 18px; color: #1F2933; }
.rules { position: absolute; left: 48px; top: 86px; width: 1184px; display: grid; grid-template-columns: 1fr 1fr; gap: 13px; }
.rule { background: #fff; border: 1px solid #E4DED2; border-radius: 9px; padding: 13px 16px; display: flex; gap: 14px; align-items: flex-start; min-height: 86px; }
.rule b { flex: 0 0 48px; height: 38px; border-radius: 50%; background: #18352F; color: #fff; display: flex; align-items: center; justify-content: center; font-size: 13px; }
.rule span { font-size: 14px; line-height: 1.42; }
.dict { position: absolute; left: 48px; top: 84px; width: 1184px; display: grid; grid-template-columns: 1fr 1fr; gap: 9px; }
.dict .card { min-height: 104px; padding: 11px 14px; } .dict .card h3 { font-size: 14px; margin-bottom: 4px; } .dict .card p { font-size: 11.5px; line-height: 1.32; }
.diagram-wrap { position: absolute; left: 40px; top: 78px; width: 1200px; height: 576px; background: #fff; border: 1px solid #E4DED2; border-radius: 10px; display: flex; align-items: center; justify-content: center; overflow: hidden; }
.diagram { width: 100%; height: 100%; object-fit: contain; }
.stats { position: absolute; left: 48px; top: 96px; width: 1184px; display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; }
.stats.small { top: auto; bottom: 62px; grid-template-columns: repeat(5, 1fr); gap: 12px; }
.stat { background: #18352F; color: #fff; border-radius: 10px; padding: 16px 18px; display: flex; flex-direction: column; }
.stat b { font-size: 34px; color: #E7C98F; line-height: 1; } .stat span { font-size: 13px; margin-top: 6px; }
.stats.small .stat { background: #fff; color: #18352F; border: 1px solid #E4DED2; padding: 10px 14px; }
.stats.small .stat b { font-size: 24px; color: #18352F; }
.stats + .grid3 { top: 245px; } .stats + .grid3 .card { min-height: 230px; }
.grid2.tight { top: 330px; } .grid2.tight .card { min-height: 160px; }
.mct { position: absolute; left: 48px; top: 112px; width: 1184px; display: grid; grid-template-columns: repeat(6, 1fr); gap: 10px; }
.mct-step { background: #fff; border: 1px solid #E4DED2; border-top: 5px solid #C9A36A; border-radius: 9px; padding: 16px 12px; min-height: 360px; }
.mct-step .num { display: inline-flex; width: 28px; height: 28px; align-items: center; justify-content: center; border-radius: 50%; background: #18352F; color: #fff; font-size: 13px; font-weight: 700; margin-bottom: 12px; }
.mct-step b { display: block; font-size: 15px; color: #18352F; margin-bottom: 8px; } .mct-step p { margin: 0; font-size: 13px; line-height: 1.42; }
.life { position: absolute; left: 48px; top: 100px; width: 1184px; display: flex; flex-wrap: wrap; align-items: center; gap: 10px; }
.state { background: #fff; border: 2px solid #C9A36A; border-radius: 9px; padding: 12px 18px; font-weight: 700; font-size: 15px; color: #18352F; min-width: 150px; text-align: center; }
.state small { display: block; font-weight: 400; font-size: 11px; color: #64748B; margin-top: 4px; }
.state.red { border-color: #A33A32; color: #A33A32; margin-left: 18px; }
.arrow { font-size: 20px; color: #C9A36A; }
.views { position: absolute; left: 48px; top: 84px; width: 1184px; display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
.views .card { min-height: 102px; padding: 11px 14px; } .views .card h3 { font-size: 14px; margin-bottom: 4px; } .views .card p { font-size: 12px; line-height: 1.35; }
.refusal { position: absolute; left: 48px; bottom: 50px; width: 1184px; background: #f5e7e4; border: 1px solid #e0b4ad; color: #7d2b24; border-radius: 8px; padding: 10px 14px; font-size: 12.5px; line-height: 1.4; }
.refusal code { font-family: Consolas, monospace; font-size: 11.5px; background: #fff; padding: 2px 4px; border-radius: 3px; }
.shots { position: absolute; left: 40px; top: 78px; width: 1200px; height: 590px; display: flex; gap: 18px; justify-content: center; align-items: stretch; }
.shots.one { left: 140px; width: 1000px; }
.shots figure { margin: 0; flex: 1; display: flex; flex-direction: column; min-width: 0; }
.shots.two figure { max-width: 590px; }
.shots img { width: 100%; height: 512px; object-fit: contain; object-position: center; border: 1px solid #D8D1C4; border-radius: 8px; background: #fff; box-shadow: 0 2px 8px rgba(0,0,0,.06); }
.shots.one img { height: 530px; object-fit: contain; }
.shots figcaption { font-size: 12.5px; color: #18352F; font-weight: 600; text-align: center; padding-top: 9px; line-height: 1.3; }
.final-line { position: absolute; left: 80px; right: 80px; bottom: 60px; text-align: center; font-size: 16px; line-height: 1.55; color: #18352F; background: #fff; border: 1px solid #E4DED2; border-radius: 10px; padding: 16px; }
.title-slide, .thanks { background: #18352F; }
.title-bg { position: absolute; inset: 0; background: radial-gradient(circle at 78% 18%, rgba(201,163,106,.35), transparent 42%), linear-gradient(135deg, #10231f, #18352F 60%, #0d1d1a); }
.title-content { position: absolute; inset: 0; display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center; padding: 40px 120px; color: #fff; }
.eyebrow { color: #C9A36A; letter-spacing: 3px; font-size: 13px; font-weight: 700; margin: 0 0 18px; }
.title-slide h1 { font-family: Georgia, "Times New Roman", serif; font-size: 70px; font-weight: 400; letter-spacing: 2px; margin: 0 0 8px; }
.title-slide h2 { font-size: 24px; font-weight: 400; color: #E7C98F; margin: 0 0 26px; }
.title-slide .subtitle, .thanks .subtitle { font-size: 18px; line-height: 1.6; margin: 0 0 42px; color: #fff; }
.title-slide .names { font-size: 15px; line-height: 1.7; margin: 0 0 20px; color: #e9e4da; }
.title-slide .meta { font-size: 13px; color: #C9A36A; letter-spacing: 1px; }
.thanks h1 { font-family: Georgia, "Times New Roman", serif; font-size: 88px; font-weight: 400; margin: 0; }
.thanks h2 { font-size: 28px; font-weight: 400; color: #E7C98F; margin: 6px 0 30px; }
</style></head><body>${slides.join("\n")}</body></html>`;

  const htmlPath = path.join(out, "presentation_source.html");
  fs.writeFileSync(htmlPath, html, "utf8");

  const browser = await chromium.launch({ channel: "msedge", headless: true });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 });
  await page.goto("file:///" + htmlPath.replace(/\\/g, "/"), { waitUntil: "load" });
  await page.waitForTimeout(1500);
  const overflow = await page.evaluate(() => [...document.querySelectorAll(".slide")].map(s => {
    const num = s.dataset.num; const r = { num, overflow: [] };
    const sr = s.getBoundingClientRect();
    for (const el of s.querySelectorAll("h2,h3,p,li,span,figure,img,div.card,.rule,.state,.stat,.mct-step")) {
      const cr = el.getBoundingClientRect();
      if (cr.width && cr.height && (cr.bottom > sr.bottom + 1 || cr.right > sr.right + 1 || cr.top < sr.top - 1 || cr.left < sr.left - 1)) r.overflow.push(el.className || el.tagName);
    }
    if (s.scrollHeight > s.clientHeight + 1) r.overflow.push("scrollHeight " + s.scrollHeight);
    return r;
  }).filter(x => x.overflow.length));
  console.log("OVERFLOW", JSON.stringify(overflow));
  await page.pdf({ path: path.join(out, "presentation.pdf"), width: "13.333in", height: "7.5in", printBackground: true, margin: { top: 0, bottom: 0, left: 0, right: 0 }, preferCSSPageSize: true });

  // screenshots of slides for visual verification
  fs.mkdirSync(path.join(out, "verification"), { recursive: true });
  for (let i = 0; i < slides.length; i++) {
    const el = page.locator(".slide").nth(i);
    await el.screenshot({ path: path.join(out, "verification", `slide-${String(i + 1).padStart(2, "0")}.png`) });
  }
  await browser.close();

  // ZIP with captures + schemas
  const zipPath = path.join(out, "captures_et_schemas.zip");
  const zipArgs = ["a", "-tzip", zipPath, path.join(capsOut, "*"), path.join(schemasDir, "*")];
  try { execFileSync("C:\\Program Files\\7-Zip\\7z.exe", zipArgs, { stdio: "ignore" }); }
  catch (e) {
    try { execFileSync("powershell", ["-NoProfile", "-Command", `Compress-Archive -Path '${capsOut}\\*','${schemasDir}\\*' -DestinationPath '${zipPath}' -Force`], { stdio: "ignore" }); }
    catch (e2) { console.error("ZIP FAILED", e2.message); }
  }
  console.log("FILES", fs.readdirSync(out));
  console.log("SLIDES", total);
})().catch(e => { console.error(e); process.exit(1); });
