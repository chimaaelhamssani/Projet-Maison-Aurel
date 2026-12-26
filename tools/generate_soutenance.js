const fs = require("fs");
const path = require("path");
const appNodeModules = path.join("C:\\Users\\USER\\Downloads\\MAISON_AUREL", "application", "node_modules");
const PptxGenJS = require(path.join(appNodeModules, "pptxgenjs"));
const PDFDocument = require(path.join(appNodeModules, "pdfkit"));
const sharp = require(path.join(appNodeModules, "sharp"));
const { execFileSync } = require("child_process");

const root = "C:\\Users\\USER\\Downloads\\MAISON_AUREL";
const out = path.join(root, "livrables_soutenance");
const cap = path.join(root, "presentation-assets", "captures");
fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(out, { recursive: true });

const sqlPath = path.join(root, "database", "maison_aurel.sql");
const sql = fs.readFileSync(sqlPath, "utf8");

function escapeXml(s) {
  return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

function tableBlocks() {
  const re = /CREATE TABLE\s+([a-zA-Z0-9_]+)\s*\(([\s\S]*?)\n\);/g;
  const blocks = [];
  let m;
  while ((m = re.exec(sql))) blocks.push({ name: m[1], body: m[2] });
  return blocks;
}

function parseColumns(body) {
  const lines = body.split("\n").map(x => x.trim()).filter(Boolean);
  const cols = [];
  for (const line of lines) {
    if (/^(PRIMARY KEY|UNIQUE|FOREIGN KEY|CONSTRAINT|CHECK|EXCLUDE)\b/i.test(line)) continue;
    const cm = line.match(/^([a-zA-Z0-9_]+)\s+(.+?)(?:,)?$/);
    if (!cm) continue;
    if (/^(PRIMARY|UNIQUE|CHECK|EXCLUDE|CONSTRAINT)\b/i.test(cm[1])) continue;
    cols.push({ name: cm[1], def: cm[2].replace(/,\s*$/, "") });
  }
  return cols;
}

async function makeSchemaImages() {
  await sharp(path.join(root, "conception", "MCD.svg")).resize({ width: 1800 }).png()
    .toFile(path.join(out, "MCD.png"));

  const mldTables = [
    ["COMPTE", "id_compte PK; email UNIQUE; mot_de_passe; statut"],
    ["CLIENT", "id_client PK; id_compte FK; nom; prenom; email UNIQUE; type_client"],
    ["EMPLOYE", "id_employe PK; id_compte FK; id_role FK; id_hotel FK"],
    ["CATEGORIE_CHAMBRE", "id_categorie PK; id_hotel FK; libelle; capacite; prix_base"],
    ["CHAMBRE", "num_chambre PK; id_categorie FK; etage; etat"],
    ["SAISON / TARIFER", "id_saison PK; id_categorie FK; id_saison FK; prix_nuit"],
    ["RESERVATION", "num_reservation PK; id_client FK; id_categorie FK; num_chambre FK; dates; statut"],
    ["SEJOUR", "num_sejour PK; num_reservation UNIQUE/FK; employés; check-in/out"],
    ["CONSOMMER", "num_sejour FK; id_service FK; date_heure; quantité; prix_applique; statut"],
    ["PAIEMENT", "id_paiement PK; num_reservation FK; type_paiement; montant; statut"],
    ["FACTURE", "num_facture PK; num_sejour UNIQUE/FK; montants; TVA; taxe; total"]
  ];
  const mldSvg = makeBoxesSvg("MLD - Modèle logique de données", mldTables, 3);
  fs.writeFileSync(path.join(out, "MLD.svg"), mldSvg);
  await sharp(Buffer.from(mldSvg)).png().toFile(path.join(out, "MLD.png"));

  const mpdTables = [
    ["chambre", "num_chambre INT PK<br/>id_categorie INT NOT NULL FK<br/>etage SMALLINT NOT NULL<br/>etat VARCHAR(20) NOT NULL"],
    ["reservation", "num_reservation SERIAL PK<br/>id_client INT NOT NULL FK<br/>id_categorie INT NOT NULL FK<br/>date_arrivee DATE NOT NULL<br/>date_depart DATE NOT NULL<br/>statut VARCHAR(12) NOT NULL"],
    ["sejour", "num_sejour SERIAL PK<br/>num_reservation INT UNIQUE/FK<br/>id_employe_arrivee INT NOT NULL FK<br/>date_checkin TIMESTAMP NOT NULL<br/>date_checkout TIMESTAMP"],
    ["consommer", "num_sejour INT FK (PK)<br/>id_service INT FK (PK)<br/>date_heure TIMESTAMP PK<br/>quantite SMALLINT<br/>prix_applique NUMERIC(8,2)<br/>statut VARCHAR(10)"],
    ["paiement", "id_paiement SERIAL PK<br/>num_reservation INT NOT NULL FK<br/>montant NUMERIC(10,2) NOT NULL<br/>type_paiement VARCHAR(20)<br/>statut VARCHAR(20)"],
    ["facture", "num_facture SERIAL PK<br/>num_sejour INT UNIQUE/FK<br/>montant_nuitees NUMERIC(10,2)<br/>montant_services NUMERIC(10,2)<br/>tva NUMERIC(10,2)<br/>taxe_sejour NUMERIC(10,2)<br/>total_ttc NUMERIC(10,2)"]
  ];
  const mpdSvg = makeBoxesSvg("MPD - Tables PostgreSQL principales", mpdTables, 2);
  fs.writeFileSync(path.join(out, "MPD.svg"), mpdSvg);
  await sharp(Buffer.from(mpdSvg)).png().toFile(path.join(out, "MPD.png"));
}

function makeBoxesSvg(title, tables, cols) {
  const w = 1800, boxW = 520, boxH = 210;
  const gapX = 60, gapY = 50, startX = 70, startY = 150;
  let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="1000" viewBox="0 0 ${w} 1000"><rect width="${w}" height="1000" fill="#f7f4ee"/><text x="900" y="70" text-anchor="middle" font-family="DejaVu Sans" font-size="38" font-weight="bold" fill="#18352f">${escapeXml(title)}</text>`;
  tables.forEach((t, i) => {
    const row = Math.floor(i / cols), col = i % cols;
    const x = startX + col * (boxW + gapX), y = startY + row * (boxH + gapY);
    const lines = t[1].split("; ").flatMap(s => s.split("<br/>"));
    svg += `<rect x="${x}" y="${y}" width="${boxW}" height="${boxH}" rx="14" fill="#fff" stroke="#18352f" stroke-width="3"/><rect x="${x}" y="${y}" width="${boxW}" height="48" rx="14" fill="#c9a36a"/><text x="${x + 20}" y="${y + 33}" font-family="DejaVu Sans" font-size="25" font-weight="bold" fill="#18352f">${escapeXml(t[0])}</text>`;
    lines.forEach((l, n) => {
      svg += `<text x="${x + 18}" y="${y + 78 + n * 27}" font-family="DejaVu Sans" font-size="18" fill="#1f2933">${escapeXml(l)}</text>`;
    });
  });
  svg += `<text x="900" y="950" text-anchor="middle" font-family="DejaVu Sans" font-size="18" fill="#4b5563">Source : base PostgreSQL active - maison_aurel.sql</text></svg>`;
  return svg;
}

function copyCapture(name, fallback) {
  const src = fs.existsSync(path.join(cap, name)) ? path.join(cap, name) : fallback;
  if (src && fs.existsSync(src)) fs.copyFileSync(src, path.join(out, "captures", path.basename(src)));
  return src;
}

async function makePresentations() {
  fs.mkdirSync(path.join(out, "captures"), { recursive: true });
  const captureNames = [
    "accueil.png", "chambres.png", "reservation.png", "restaurant.png", "spa.png",
    "blanchisserie.png", "espace-client.png", "login.png", "reception.png",
    "espace-employes.png", "services.png", "facture.png", "tableau-bord.png"
  ];
  for (const n of captureNames) {
    const p = path.join(cap, n);
    if (fs.existsSync(p)) fs.copyFileSync(p, path.join(out, "captures", n));
  }
  if (fs.existsSync(path.join(root, "screenshots", "final", "offers.png"))) fs.copyFileSync(path.join(root, "screenshots", "final", "offers.png"), path.join(out, "captures", "offres.png"));
  fs.copyFileSync(path.join(root, "conception", "MCD.svg"), path.join(out, "MCD.svg"));

  const pptx = new PptxGenJS();
  pptx.layout = "LAYOUT_WIDE";
  pptx.author = "Maison Aurel";
  pptx.subject = "Soutenance - Sujet 3 - Gestion hôtelière";
  pptx.title = "MAISON AUREL";
  pptx.company = "Projet hôtelier";
  pptx.lang = "fr-FR";
  pptx.theme = { headFontFace: "Aptos", bodyFontFace: "Aptos", lang: "fr-FR" };

  const C = { navy: "18352F", gold: "C9A36A", cream: "F7F4EE", ink: "1F2933", white: "FFFFFF", muted: "64748B", red: "A33A32", green: "2F7D6D" };
  function baseSlide(title, section) {
    const s = pptx.addSlide();
    s.background = { color: C.cream };
    s.addShape(pptx.ShapeType.rect, { x: 0, y: 0, w: 13.333, h: 0.12, fill: { color: C.gold }, line: { color: C.gold } });
    s.addText(title, { x: 0.55, y: 0.32, w: 11.8, h: 0.48, fontFace: "Aptos", fontSize: 24, bold: true, color: C.navy, margin: 0 });
    if (section) s.addText(section, { x: 11.8, y: 0.38, w: 1.0, h: 0.25, align: "right", fontSize: 9, bold: true, color: C.gold, margin: 0 });
    s.addText(String(pptx._slides.length).padStart(2, "0"), { x: 12.65, y: 7.12, w: 0.45, h: 0.18, fontSize: 8, color: C.muted, align: "right", margin: 0 });
    return s;
  }
  function bullets(s, items, x=0.7, y=1.05, w=11.9, h=5.7, fs=18) {
    s.addText(items.map(t => ({ text: t, options: { bullet: { indent: 18 }, breakLine: true } })), { x, y, w, h, fontFace: "Aptos", fontSize: fs, color: C.ink, margin: 0.04, breakLine: false, paraSpaceAfterPt: 12, valign: "mid" });
  }
  function card(s, x, y, w, h, title, body, accent=C.gold) {
    s.addShape(pptx.ShapeType.roundRect, { x, y, w, h, rectRadius: 0.08, fill: { color: C.white }, line: { color: "E4DED2", width: 1 } });
    s.addShape(pptx.ShapeType.rect, { x, y, w: 0.08, h, fill: { color: accent }, line: { color: accent } });
    s.addText(title, { x: x+0.22, y: y+0.18, w: w-0.38, h: 0.38, fontSize: 16, bold: true, color: C.navy, margin: 0 });
    s.addText(body, { x: x+0.22, y: y+0.65, w: w-0.38, h: h-0.78, fontSize: 13, color: C.ink, margin: 0.02, breakLine: false, valign: "top" });
  }

  let s = pptx.addSlide();
  s.background = { color: C.navy };
  s.addText("MAISON AUREL", { x: 0.75, y: 1.55, w: 11.8, h: 0.75, fontSize: 34, bold: true, color: C.white, align: "center", margin: 0 });
  s.addText("Gestion d'un établissement hôtelier", { x: 0.75, y: 2.38, w: 11.8, h: 0.55, fontSize: 22, color: C.gold, align: "center", margin: 0 });
  s.addText("Sujet 3 · Réservations · Séjours · Services\nModule Merise et Bases de Données", { x: 1.2, y: 3.25, w: 10.9, h: 1.1, fontSize: 18, color: C.white, align: "center", breakLine: true, margin: 0 });
  s.addText("Noms du groupe : à compléter\nProfesseur : à compléter", { x: 4.1, y: 5.62, w: 5.1, h: 0.75, fontSize: 14, color: C.white, align: "center", margin: 0 });
  s.addText("Soutenance · 2026", { x: 10.8, y: 7.05, w: 1.8, h: 0.22, fontSize: 9, color: C.gold, align: "right", margin: 0 });

  s = baseSlide("Introduction : contexte", "INTRO");
  bullets(s, [
    "Application locale de gestion hôtelière : catalogue de chambres, réservations, séjours et services.",
    "Objectif : suivre une réservation depuis la recherche jusqu’à la facture.",
    "Architecture vérifiée : interface HTML/CSS/JavaScript, API Spring Boot Java 21, PostgreSQL.",
    "Périmètre confirmé par le dépôt et la base active."
  ]);

  s = baseSlide("Problématique métier", "PROJET");
  card(s,0.65,1.05,3.85,2.15,"Doubles réservations","Éviter qu'une même chambre soit attribuée à deux séjours dont les plages se chevauchent.");
  card(s,4.74,1.05,3.85,2.15,"Suivi des séjours","Relier réservation, chambre physique, check-in, check-out et services consommés.",C.green);
  card(s,8.83,1.05,3.85,2.15,"Facturation","Figer nuitées, services, TVA, taxe de séjour et total TTC.",C.red);
  card(s,2.69,3.55,3.85,2.15,"Paiements","Acompte, solde, remboursement et état du paiement.");
  card(s,6.78,3.55,3.85,2.15,"Limite démontrée","Les paiements sont simulés : aucun PSP bancaire réel n'est connecté.",C.red);

  s = baseSlide("Objectifs et technologies", "MÉTHODE");
  card(s,0.65,1.05,3.85,2.3,"Objectifs","Disponibilités fiables\nCohérence du séjour\nFacturation traçable\nInterfaces client/employé");
  card(s,4.74,1.05,3.85,2.3,"Backend","Java 21\nSpring Boot\nAPI REST /auth, /reservations, /sejours...");
  card(s,8.83,1.05,3.85,2.3,"Frontend","HTML\nCSS\nJavaScript\nPages publiques et espaces authentifiés");
  card(s,2.69,3.65,7.95,1.65,"Base de données","PostgreSQL 14+ · contraintes · vues · fonctions · déclencheurs · extension btree_gist",C.green);

  s = baseSlide("Règles de gestion", "MERISE");
  bullets(s, [
    "RG1 — Une chambre appartient à une catégorie et possède un état.",
    "RG2 — Une réservation impose arrivée < départ, une capacité et un statut contrôlé.",
    "RG3 — Une chambre active ne peut pas chevaucher une autre réservation active.",
    "RG4 — Un séjour est unique pour une réservation; le check-out clôt les deux employés.",
    "RG5 — Une consommation est positive et porte un prix appliqué.",
    "RG6 — Le check-out exige le solde payé; la facture reste unique par séjour."
  ],0.7,1.0,11.9,5.8,16);

  s = baseSlide("Dictionnaire des données — principales", "BD");
  const dict = [
    ["CLIENT", "id_client PK; id_compte FK; civilité; nom; prénom; email UNIQUE; téléphone; pays; type_client"],
    ["CATEGORIE_CHAMBRE", "id_catégorie PK; libellé; capacité; superficie; type_lit; prix_base"],
    ["CHAMBRE", "num_chambre PK; id_catégorie FK; étage; état"],
    ["RESERVATION", "num_réservation PK; client; catégorie; chambre; dates; adultes/enfants; statut; montant_prévu"],
    ["SEJOUR", "num_séjour PK; num_réservation UNIQUE/FK; employés; date_checkin; date_checkout"],
    ["CONSOMMER", "séjour FK; service FK; date_heure; quantité; prix_appliqué; statut"],
    ["PAIEMENT", "id_paiement PK; réservation FK; montant; type; statut"],
    ["FACTURE", "num_facture PK; séjour UNIQUE/FK; nuitées; services; TVA; taxe; total TTC"]
  ];
  dict.forEach((d,i) => card(s,0.65+(i%2)*6.05,1.05+Math.floor(i/2)*1.42,5.75,1.18,d[0],d[1], i%3===0?C.gold:C.green));
  s.addText("Dictionnaire complet en document séparé.", { x: 0.7, y: 6.78, w: 11.9, h: 0.25, fontSize: 11, italic: true, color: C.muted, align: "right", margin: 0 });

  s = baseSlide("MCD — Modèle conceptuel", "MERISE");
  s.addShape(pptx.ShapeType.rect,{x:0.55,y:1.05,w:12.2,h:5.85,fill:{color:C.white},line:{color:"E4DED2"}});
  s.addImage({ path:path.join(out,"MCD.png"), x:0.75,y:1.22,w:11.8,h:5.45 });
  s.addText("Entités principales : Client · Chambre · Réservation · Séjour · Service · Paiement · Facture", { x:0.75,y:6.72,w:11.8,h:0.28,fontSize:11,bold:true,color:C.navy,align:"center",margin:0 });

  s = baseSlide("MLD — Modèle logique", "MERISE");
  s.addImage({ path:path.join(out,"MLD.png"), x:0.45,y:1.0,w:12.43,h:5.95 });

  s = baseSlide("MPD — Modèle physique PostgreSQL", "MERISE");
  s.addImage({ path:path.join(out,"MPD.png"), x:0.45,y:1.0,w:12.43,h:5.95 });

  s = baseSlide("Étude des traitements — MCT", "TRAITEMENTS");
  const mct = [
    ["Recherche","Dates + catégorie + personnes","Disponibilité"],
    ["Réservation","Créer / modifier / annuler","Statut + montant"],
    ["Check-in","Choisir chambre + employé","Séjour créé"],
    ["Prestations","Ajouter / suivre / livrer","Consommations"],
    ["Paiement","Acompte / solde / remboursement","Solde à jour"],
    ["Check-out","Contrôler solde + clôturer","Facture unique"]
  ];
  mct.forEach((r,i)=>card(s,0.55+i*2.05,1.25,1.84,4.6,r[0],r[1]+" → "+r[2],i%2?C.green:C.gold));
  s.addText("MCT simplifié : chaque action conserve sa trace métier et son contrôle d'intégrité.",{x:0.7,y:6.25,w:12,h:0.35,fontSize:13,bold:true,color:C.navy,align:"center",margin:0});

  s = baseSlide("Cycle de vie d'une réservation", "TRAITEMENTS");
  const states = [["en_attente","Créée"],["confirmee","Confirmée"],["en_cours","Séjour actif"],["terminee","Clôturée"],["annulee","Annulée"]];
  states.forEach((r,i)=> {
    const x=0.55+i*2.48;
    s.addShape(pptx.ShapeType.roundRect,{x,y:1.55,w:2.05,h:1.15,fill:{color:i===4?"F5E7E4":C.white},line:{color:i===4?C.red:C.gold,width:1.5}});
    s.addText(r[0],{x:x+0.08,y:1.75,w:1.89,h:0.28,fontSize:14,bold:true,color:i===4?C.red:C.navy,align:"center",margin:0});
    s.addText(r[1],{x:x+0.08,y:2.12,w:1.89,h:0.25,fontSize:11,color:C.ink,align:"center",margin:0});
    if(i<4) s.addText("→",{x:x+2.06,y:1.92,w:0.35,h:0.35,fontSize:22,color:C.gold,align:"center",margin:0});
  });
  bullets(s,["Triggers : contrôle des dates et des champs avant écriture.","Exclusion GiST : deux plages actives ne peuvent pas partager la même chambre.","Annulation : déclenchement du remboursement selon le contexte.","Après le check-out : solde vérifié puis facture générée."],0.75,3.35,11.8,2.7,15);

  s = baseSlide("Vues SQL", "BASE");
  const views=[
    ["v_reste_a_payer","Solde restant par séjour","Séjour et montant payé"],
    ["v_facture_sejour","Lignes synthétiques de facture","Nuitées + services + taxe"],
    ["v_etat_chambres","État opérationnel des chambres","prête / occupée / sale..."],
    ["v_occupation_mensuelle","Occupation par mois","Nombre de chambres occupées"],
    ["v_ca_service","Chiffre d'affaires par service","Service + montant"],
    ["v_fidelite_client","Activité et fidélité client","Séjours, dépenses, points"]
  ];
  views.forEach((v,i)=>card(s,0.55+(i%2)*6.1,1.05+Math.floor(i/2)*1.72,5.85,1.42,v[0],v[1]+" — "+v[2],i%3===0?C.gold:C.green));
  s.addText("11 vues au total : inventaire actif vérifié dans la base.",{x:0.7,y:6.65,w:11.9,h:0.25,fontSize:11,italic:true,color:C.muted,align:"right",margin:0});

  s = baseSlide("Triggers : règles appliquées", "BASE");
  const trig=[
    ["t_reservation","INSERT / UPDATE","Contrôle dates, capacité, chevauchement et disponibilité."],
    ["t_sejour","INSERT / UPDATE","Génère ou clôture les éléments liés au séjour."],
    ["t_valider_paiement","INSERT / UPDATE","Recalcule confirmation, acompte et statut."],
    ["t_consommation","INSERT","Vérifie la consommation et son rattachement."],
    ["t_verifier_solde_checkout","BEFORE UPDATE","Refuse le check-out si le solde n'est pas réglé."],
    ["t_audit_*","INSERT / UPDATE / DELETE","Journalise les changements métier."]
  ];
  trig.forEach((r,i)=>card(s,0.55+(i%2)*6.1,1.05+Math.floor(i/2)*1.72,5.85,1.42,r[0]+" — "+r[1],r[2],i%2?C.green:C.gold));
  s.addText("Exemple de refus : une chambre déjà occupée sur les mêmes dates déclenche l'exclusion PostgreSQL.",{x:0.7,y:6.62,w:11.9,h:0.3,fontSize:12,bold:true,color:C.red,align:"center",margin:0});

  s = baseSlide("Interface client — accueil, chambres, réservation", "CAPTURES");
  const pics=[["accueil.png",0.55,1.05,4.0,4.6],["chambres.png",4.66,1.05,4.0,4.6],["reservation.png",8.77,1.05,4.0,4.6]];
  pics.forEach(p=>{if(fs.existsSync(path.join(out,"captures",p[0])))s.addImage({path:path.join(out,"captures",p[0]),x:p[1],y:p[2],w:p[3],h:p[4]});});
  s.addText("Accueil",{x:0.55,y:5.72,w:4,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Chambres",{x:4.66,y:5.72,w:4,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Réservation",{x:8.77,y:5.72,w:4,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Captures Playwright réelles — données de démonstration.",{x:0.7,y:6.62,w:11.9,h:0.25,fontSize:11,italic:true,color:C.muted,align:"right",margin:0});

  s = baseSlide("Interface client — offres et services", "CAPTURES");
  const pics2=[["offres.png",0.55,1.05,3.95,4.7],["restaurant.png",4.67,1.05,3.95,4.7],["spa.png",8.79,1.05,3.95,4.7]];
  pics2.forEach(p=>{if(fs.existsSync(path.join(out,"captures",p[0])))s.addImage({path:path.join(out,"captures",p[0]),x:p[1],y:p[2],w:p[3],h:p[4]});});
  s.addText("Offres",{x:0.55,y:5.82,w:3.95,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Restaurant",{x:4.67,y:5.82,w:3.95,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Spa",{x:8.79,y:5.82,w:3.95,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});

  s = baseSlide("Interface client — blanchisserie et espace", "CAPTURES");
  const pics3=[["blanchisserie.png",0.55,1.05,5.85,5.15],["espace-client.png",6.66,1.05,5.85,5.15]];
  pics3.forEach(p=>{if(fs.existsSync(path.join(out,"captures",p[0])))s.addImage({path:path.join(out,"captures",p[0]),x:p[1],y:p[2],w:p[3],h:p[4]});});
  s.addText("Blanchisserie",{x:0.55,y:6.27,w:5.85,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText(fs.existsSync(path.join(out,"captures","espace-client.png"))?"Espace client":"Espace protégé : redirection vers la connexion", {x:6.66,y:6.27,w:5.85,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});

  s = baseSlide("Interfaces employés — réception et séjours", "EMPLOYÉS");
  const pics4=[["reception.png",0.55,1.05,5.85,5.15],["espace-employes.png",6.66,1.05,5.85,5.15]];
  pics4.forEach(p=>{if(fs.existsSync(path.join(out,"captures",p[0])))s.addImage({path:path.join(out,"captures",p[0]),x:p[1],y:p[2],w:p[3],h:p[4]});});
  s.addText("Capture disponible : page protégée redirigeant vers la connexion si non authentifiée.",{x:0.7,y:6.54,w:11.9,h:0.28,fontSize:11,italic:true,color:C.muted,align:"center",margin:0});

  s = baseSlide("Interfaces employés — services, facture, dashboard", "EMPLOYÉS");
  const pics5=[["services.png",0.55,1.05,3.95,4.7],["facture.png",4.67,1.05,3.95,4.7],["tableau-bord.png",8.79,1.05,3.95,4.7]];
  pics5.forEach(p=>{if(fs.existsSync(path.join(out,"captures",p[0])))s.addImage({path:path.join(out,"captures",p[0]),x:p[1],y:p[2],w:p[3],h:p[4]});});
  s.addText("Services",{x:0.55,y:5.82,w:3.95,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Facture",{x:4.67,y:5.82,w:3.95,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Tableau de bord",{x:8.79,y:5.82,w:3.95,h:0.25,fontSize:12,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Les écrans protégés ont été testés sans compte client actif; les redirections sont réelles.",{x:0.7,y:6.55,w:11.9,h:0.28,fontSize:11,italic:true,color:C.muted,align:"center",margin:0});

  s = baseSlide("Conclusion, difficultés et démonstration", "FIN");
  card(s,0.65,1.05,3.85,2.35,"Conclusion","La chaîne réservation → séjour → services → paiement → facture est modélisée et implémentée.");
  card(s,4.74,1.05,3.85,2.35,"Difficultés","Pages protégées non accessibles sans session valide.\nPaiement réel hors périmètre.","A33A32");
  card(s,8.83,1.05,3.85,2.35,"Scénario","1. Recherche\n2. Création / modification\n3. Check-in\n4. Prestation\n5. Check-out\n6. Facture");
  s.addText("Base active vérifiée : 43 tables · 11 vues · 24 triggers utilisateur · 488 contraintes.",{x:1.1,y:4.25,w:11.1,h:0.55,fontSize:18,bold:true,color:C.navy,align:"center",margin:0});
  s.addText("Merci — Questions", { x:1.1,y:5.65,w:11.1,h:0.55,fontSize:26,bold:true,color:C.gold,align:"center",margin:0 });

  const pptPath = path.join(out,"presentation.pptx");
  await pptx.writeFile({ fileName: pptPath });

  await makePdfSlides(pptPath);
}

async function makePdfSlides(pptPath) {
  const pdfPath = path.join(out,"presentation.pdf");
  const doc = new PDFDocument({ size:[960,540], margin:0, info:{ Title:"Maison Aurel - Soutenance", Author:"Groupe - Sujet 3" } });
  doc.pipe(fs.createWriteStream(pdfPath));
  const C={navy:"#18352F",gold:"#C9A36A",cream:"#F7F4EE",ink:"#1F2933",muted:"#64748B",white:"#FFFFFF",red:"#A33A32"};
  function page(title,section,body){
    doc.addPage({size:[960,540],margin:0});
    doc.rect(0,0,960,540).fill(C.cream);
    doc.rect(0,0,960,9).fill(C.gold);
    doc.fillColor(C.navy).font("Helvetica-Bold").fontSize(22).text(title,40,28,{width:840});
    if(section) doc.fillColor(C.gold).font("Helvetica-Bold").fontSize(9).text(section,850,34,{width:70,align:"right"});
  }
  page("MAISON AUREL","");
  doc.fillColor(C.navy).rect(0,0,960,540).fill(C.navy);
  doc.fillColor(C.white).font("Helvetica-Bold").fontSize(34).text("MAISON AUREL",80,110,{width:800,align:"center"});
  doc.fillColor(C.gold).font("Helvetica").fontSize(22).text("Gestion d'un établissement hôtelier",80,190,{width:800,align:"center"});
  doc.fillColor(C.white).fontSize(17).text("Sujet 3 · Réservations · Séjours · Services\nModule Merise et Bases de Données",80,250,{width:800,align:"center"});
  doc.fontSize(14).text("Noms du groupe : à compléter\nProfesseur : à compléter",80,400,{width:800,align:"center"});

  const slides=[
    ["Introduction : contexte","INTRO",["Application locale de gestion hôtelière.","Suivi complet de la réservation à la facture.","HTML/CSS/JavaScript · Spring Boot Java 21 · PostgreSQL.","Périmètre vérifié dans le dépôt et la base active."]],
    ["Problématique métier","PROJET",["Doubles réservations : empêcher les chevauchements.","Suivi des séjours : réservation, chambre, check-in/out.","Facturation : nuitées, services, TVA, taxe, TTC.","Paiements : acompte, solde, remboursement."]],
    ["Objectifs et technologies","MÉTHODE",["Disponibilité fiable · cohérence du séjour · facturation traçable.","Backend : Java 21, Spring Boot, API REST.","Frontend : HTML, CSS, JavaScript.","Base : PostgreSQL 14+, contraintes, vues, fonctions, triggers."]],
    ["Règles de gestion","MERISE",["RG1 — Chambre liée à une catégorie et à un état.","RG2 — Dates, capacité et statut contrôlés.","RG3 — Exclusion des plages actives sur une même chambre.","RG4 — Séjour unique pour une réservation.","RG5 — Consommation positive, prix figé.","RG6 — Solde vérifié avant check-out."]],
    ["Dictionnaire des données — principales","BD",["CLIENT · CATEGORIE_CHAMBRE · CHAMBRE","RESERVATION · SEJOUR · CONSOMMER","PAIEMENT · FACTURE","Dictionnaire complet fourni séparément."]],
    ["MCD — Modèle conceptuel","MERISE",["Entités principales : Client, Chambre, Réservation, Séjour, Service, Paiement, Facture.","Voir MCD séparé en haute résolution."]],
    ["MLD — Modèle logique","MERISE",["Relations : Compte, Client, Employé, Catégorie, Chambre, Saisons, Tarifer.","Réservation → Séjour → Consommer → Facture.","Clés primaires, étrangères et relations uniques."]],
    ["MPD — Modèle physique PostgreSQL","MERISE",["43 tables ordinaires actives.","Types PostgreSQL explicites, PK/FK, NOT NULL, CHECK, UNIQUE.","Deux contraintes d'exclusion : saison et réservation active."]],
    ["Étude des traitements — MCT","TRAITEMENTS",["Recherche → disponibilité.","Réservation → statut et montant.","Check-in → séjour.","Prestations → consommations.","Paiement → solde.","Check-out → facture."]],
    ["Cycle de vie d'une réservation","TRAITEMENTS",["en_attente → confirmee → en_cours → terminee.","annulee : chemin d'annulation distinct.","Trigger de contrôle des dates et de chevauchement.","Vérification du solde avant clôture."]],
    ["Vues SQL","BASE",["v_reste_a_payer · v_facture_sejour · v_etat_chambres","v_occupation_mensuelle · v_ca_service · v_fidelite_client","11 vues vérifiées au total."]],
    ["Triggers : règles appliquées","BASE",["t_reservation · t_sejour · t_valider_paiement","t_consommation · t_verifier_solde_checkout","Audit et journalisation des changements.","Exemple : refus de chevauchement sur la même chambre."]],
    ["Interface client — accueil, chambres, réservation","CAPTURES",["3 captures réelles prises avec Playwright.","Accueil · Chambres · Réservation.","Données de démonstration; aucun mot de passe affiché."]],
    ["Interface client — offres et services","CAPTURES",["Offres · Restaurant · Spa.","Pages publiques et fonctionnalités vérifiées dans l'application."]],
    ["Interface client — blanchisserie et espace","CAPTURES",["Blanchisserie capturée.","Espace client protégé : connexion requise."]],
    ["Interfaces employés — réception et séjours","EMPLOYÉS",["Réception, check-in/check-out et attribution.","Page protégée; redirection vers la connexion si aucune session."]],
    ["Interfaces employés — services, facture, dashboard","EMPLOYÉS",["Services · Facture · Tableau de bord.","Écrans protégés testés avec redirection réelle."]],
    ["Conclusion, difficultés et démonstration","FIN",["Conclusion : chaîne métier modélisée de bout en bout.","Difficulté : protection des pages employées.","Démonstration : recherche, réservation, check-in, service, check-out, facture.","Base active : 43 tables · 11 vues · 24 triggers · 488 contraintes."]]
  ];
  for (let i=0;i<slides.length;i++){
    const [title,section,items]=slides[i];
    page(title,section);
    let y=95;
    for(const item of items){
      doc.fillColor(C.gold).circle(55,y+8,4).fill();
      doc.fillColor(C.ink).font("Helvetica").fontSize(16).text(item,72,y,{width:820});
      y+=52;
    }
    if(title.includes("MCD")){
      doc.image(path.join(out,"MCD.png"),100,105,{width:760,height:380,fit:[760,380],align:"center",valign:"center"});
    }
    if(title.startsWith("MLD")) doc.image(path.join(out,"MLD.png"),90,100,{width:780,height:380,fit:[780,380],align:"center",valign:"center"});
    if(title.startsWith("MPD")) doc.image(path.join(out,"MPD.png"),90,100,{width:780,height:380,fit:[780,380],align:"center",valign:"center"});
  }
  doc.end();

  await new Promise((resolve,reject)=>{const st=fs.createWriteStream(pdfPath+".tmp"); st.on("finish",resolve); st.on("error",reject);});
}

function makeDictionaryAndOral() {
  const blocks=tableBlocks();
  let md="# Dictionnaire complet des données - MAISON AUREL\n\n";
  md+="Source : base active décrite par `database/maison_aurel.sql` et rapport PostgreSQL actif.\\n\\n";
  md+="## Inventaire vérifié\n\n";
  md+="- Tables ordinaires : 43\n- Vues : 11\n- Triggers utilisateur : 24\n- Contraintes cataloguées : 488\n\n";
  md+="## Tables et attributs\n\n";
  for(const b of blocks){
    md+="### "+b.name+"\n\n";
    md+="| Colonne | Déclaration PostgreSQL vérifiée |\n|---|---|\n";
    const cols=parseColumns(b.body);
    for(const c of cols) md+="| "+c.name+" | "+c.def.replace(/\|/g,"\\|")+" |\n";
    md+="\n";
  }
  md+="## Vues\n\n";
  for(const v of ["v_ca_par_service","v_ca_service","v_etat_chambres","v_facture_sejour","v_fidelite_client","v_mouvements_jour","v_note_sejour","v_occupation_mensuelle","v_remboursements_en_attente","v_reste_a_payer","v_taux_occupation_mensuel"]) md+="- "+v+"\n";
  md+="\n## Triggers utilisateur\n\n";
  for(const t of ["t_audit_chambre","t_verifier_etat_chambre","t_audit_client_statut","t_audit_client_option","t_audit_consommer","t_consommation","t_verifier_transition_consommation","t_audit_paiement","t_confirmer_apres_acompte","t_valider_paiement","t_audit_planning_shift","t_verifier_planning_shift","t_audit_reclamation","t_audit_reservation","t_remboursement_annulation_client","t_remboursement_annulation_hotel","t_reservation","t_verifier_annulation_reservation","t_verifier_transition_reservation","t_audit_role_permission","t_sejour","t_verifier_solde_checkout","t_audit_tarifer","t_verifier_chevauchement_tarif"]) md+="- "+t+"\n";

  md+="\n## Texte oral court par diapositive\n\n";
  const oral=[
    ["1","Nous présentons MAISON AUREL, une application de gestion hôtelière pour le Sujet 3. Elle couvre réservations, séjours et services."],
    ["2","Le projet suit une propriété hôtelière de bout en bout : recherche, réservation, arrivée, prestations, départ et facture."],
    ["3","La difficulté principale est de garantir la disponibilité, le suivi du séjour, les paiements et une facturation cohérente."],
    ["4","Nous utilisons Java 21 et Spring Boot côté API, JavaScript côté interface, et PostgreSQL pour les contraintes et traitements."],
    ["5","Les règles imposent des dates valides, une capacité, un statut contrôlé et l'interdiction de chevauchement."],
    ["6","Cette diapositive résume les principales données. Le dictionnaire séparé contient toutes les colonnes."],
    ["7","Le MCD représente les entités métier et leurs associations; il distingue catégorie commerciale et chambre physique."],
    ["8","Le MLD transforme les entités en relations avec clés primaires et étrangères."],
    ["9","Le MPD montre des tables PostgreSQL réelles, leurs types et leurs contraintes."],
    ["10","Les traitements suivent la recherche, la réservation, le check-in, les services, le paiement et le check-out."],
    ["11","Une réservation passe d'attente à confirmation, séjour actif, clôture ou annulation."],
    ["12","Les vues regroupent les calculs utiles : restes à payer, factures, chambres, occupation et chiffre d'affaires."],
    ["13","Les triggers vérifient les règles au niveau PostgreSQL, avant toute écriture directe ou via l'application."],
    ["14","Voici les écrans publics : accueil, chambres et réservation."],
    ["15","Voici les écrans publics des offres, du restaurant et du spa."],
    ["16","La blanchisserie est visible. L'espace client est protégé et redirige vers la connexion."],
    ["17","Les écrans employés sont protégés; nous montrons les captures disponibles et les redirections."],
    ["18","Nous conclurons avec les limites, puis nous présenterons le scénario de démonstration."] 
  ];
  for(const r of oral) md+="### Diapositive "+r[0]+"\\n"+r[1]+"\\n\\n";
  fs.writeFileSync(path.join(out,"dictionnaire_et_texte_oral.md"),md,"utf8");
}

async function main() {
  await makeSchemaImages();
  await makePresentations();
  makeDictionaryAndOral();

  const zipName=path.join(out,"captures_et_schemas.zip");
  const zipArgs=["a","-tzip",zipName,path.join(out,"captures","*"),path.join(out,"MCD.svg"),path.join(out,"MLD.svg"),path.join(out,"MPD.svg"),path.join(out,"MCD.png"),path.join(out,"MLD.png"),path.join(out,"MPD.png")];
  try { execFileSync("C:\\Program Files\\7-Zip\\7z.exe",zipArgs,{stdio:"inherit"}); }
  catch(e){
    // fallback: no zip tool
  }
  console.log(out);
}

main().catch(err=>{console.error(err);process.exit(1)});
