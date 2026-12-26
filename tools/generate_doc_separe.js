const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");
const root = path.resolve(__dirname, "..");
const out = path.join(root, "livrables_soutenance");
const psql = "C:\\Program Files\\PostgreSQL\\19\\bin\\psql.exe";
const db = "maison_aurel_propre_20261222_2245";
const q = (sql) => execFileSync(psql, ["-U", "postgres", "-d", db, "-At", "-F", "\t", "-c", sql], { encoding: "utf8" }).trim().split(/\r?\n/).filter(Boolean);

const tables = q("select table_name from information_schema.tables where table_schema='public' and table_type='BASE TABLE' order by table_name;");
const cols = q(`select table_name,column_name,data_type,coalesce(character_maximum_length::text,''),is_nullable,coalesce(column_default,'') from information_schema.columns where table_schema='public' order by table_name,ordinal_position;`);
const pk = q(`select tc.table_name,kcu.column_name from information_schema.table_constraints tc join information_schema.key_column_usage kcu on tc.constraint_name=kcu.constraint_name and tc.table_schema=kcu.table_schema where tc.table_schema='public' and tc.constraint_type='PRIMARY KEY' order by tc.table_name,kcu.ordinal_position;`);
const fks = q(`select tc.table_name,kcu.column_name,ccu.table_name,ccu.column_name from information_schema.table_constraints tc join information_schema.key_column_usage kcu on tc.constraint_name=kcu.constraint_name and tc.table_schema=kcu.table_schema join information_schema.constraint_column_usage ccu on ccu.constraint_name=tc.constraint_name and ccu.table_schema=tc.table_schema where tc.table_schema='public' and tc.constraint_type='FOREIGN KEY' order by tc.table_name,kcu.column_name;`);
const views = q("select table_name from information_schema.views where table_schema='public' order by table_name;");
const triggers = q("select trigger_name||' | '||event_object_table||' | '||string_agg(event_manipulation,',')||' | '||action_timing from information_schema.triggers where trigger_schema='public' group by trigger_name,event_object_table,action_timing order by event_object_table,trigger_name;");
const counts = q(`select (select count(*) from information_schema.tables where table_schema='public' and table_type='BASE TABLE'), (select count(*) from information_schema.views where table_schema='public'), (select count(distinct trigger_name) from information_schema.triggers where trigger_schema='public'), (select count(*) from pg_constraint c join pg_namespace n on n.oid=c.connamespace where n.nspname='public');`)[0].split("\t");

const byTable = new Map();
for (const line of cols) {
  const [t, c, type, len, nullable, def] = line.split("\t");
  if (!byTable.has(t)) byTable.set(t, []);
  byTable.get(t).push({ c, type: type + (len ? `(${len})` : ""), nullable: nullable === "YES" ? "NULL" : "NOT NULL", def });
}
const pkMap = new Map(), fkMap = new Map();
for (const line of pk) { const [t, c] = line.split("\t"); if (!pkMap.has(t)) pkMap.set(t, []); pkMap.get(t).push(c); }
for (const line of fks) { const [t, c, rt, rc] = line.split("\t"); if (!fkMap.has(t)) fkMap.set(t, []); fkMap.get(t).push(`${c} → ${rt}(${rc})`); }

let md = `# MAISON AUREL — Dictionnaire complet des données et texte oral\n\n`;
md += `Source : base PostgreSQL active \`${db}\` (catalogue \`information_schema\`), lue le 25 décembre 2026.\n\n`;
md += `## 1. Inventaire de la base active\n\n| Objet | Nombre |\n|---|---:|\n| Tables ordinaires | ${counts[0]} |\n| Vues | ${counts[1]} |\n| Triggers utilisateur | ${counts[2]} |\n| Contraintes cataloguées | ${counts[3]} |\n\n`;
md += `### Vues (${views.length})\n\n${views.map(v => "- `" + v + "`").join("\n")}\n\n`;
md += `### Triggers (${triggers.length})\n\n| Trigger | Table | Événements | Timing |\n|---|---|---|---|\n${triggers.map(t => "| " + t.split(" | ").map(x => "`" + x + "`").join(" | ") + " |").join("\n")}\n\n`;
md += `## 2. Dictionnaire complet — ${tables.length} tables\n\n`;
for (const t of tables) {
  md += `### Table \`${t}\`\n\n`;
  md += `- Clé primaire : ${(pkMap.get(t) || []).map(c => "`" + c + "`").join(", ") || "—"}\n`;
  md += `- Clés étrangères : ${(fkMap.get(t) || []).map(c => "`" + c + "`").join(", ") || "—"}\n\n`;
  md += `| Colonne | Type PostgreSQL | Null | Défaut |\n|---|---|---|---|\n`;
  for (const col of byTable.get(t) || []) md += `| \`${col.c}\` | ${col.type} | ${col.nullable} | ${col.def ? "`" + col.def.replace(/\|/g, "\\|").replace(/\n/g, " ") + "`" : "—"} |\n`;
  md += `\n`;
}

md += `## 3. Texte oral court pour chaque diapositive\n\n`;
const oral = [
  ["1 — Titre", "Bonjour, nous présentons MAISON AUREL, une application de gestion hôtelière réalisée dans le cadre du Sujet 3, module Merise et Bases de Données."],
  ["2 — Introduction : contexte", "Le projet suit une maison parisienne de bout en bout : catalogue des chambres, réservation, arrivée, prestations, départ et facture. L'interface est en HTML, CSS et JavaScript, l'API en Java 21 Spring Boot, et les données sont dans PostgreSQL."],
  ["3 — Problématique", "Les difficultés métier sont les doubles réservations, le suivi des séjours et des services, la facturation et les paiements. Le paiement carte est simulé, il n'y a pas de banque réelle connectée."],
  ["4 — Objectifs et technologies", "Les objectifs sont des disponibilités fiables, un séjour cohérent, une facturation traçable et deux interfaces : client et employé. Nous utilisons Java 21, Spring Boot 3.4.1, PostgreSQL 19 avec btree_gist et pgcrypto."],
  ["5 — Règles de gestion", "Les six règles imposent une chambre rattachée à une catégorie, des dates et une capacité valides, l'interdiction de chevauchement sur une même chambre, un séjour unique par réservation, des consommations positives à prix figé et un solde réglé avant le check-out."],
  ["6 — Dictionnaire des données", "Cette diapositive résume les huit tables principales : client, catégorie, chambre, réservation, séjour, consommation, paiement et facture. Le dictionnaire complet des 44 tables est fourni dans le document séparé."],
  ["7 — MCD", "Le MCD distingue la catégorie commerciale de la chambre physique. Une réservation concerne une catégorie et peut recevoir une chambre au check-in ; elle devient un séjour, qui porte les consommations, les paiements et la facture."],
  ["8 — MLD", "Le MLD transforme les entités en relations avec clés primaires et étrangères. On voit la chaîne réservation vers séjour, puis consommer et facture, ainsi que les tables de tarification et de paiement."],
  ["9 — MPD", "Le MPD reprend les tables PostgreSQL réelles avec leurs types, clés, contraintes CHECK, UNIQUE et les deux contraintes d'exclusion GiST."],
  ["10 — Bilan des contraintes", "La base active contient 44 tables, 11 vues, 24 triggers et 517 contraintes : 44 clés primaires, 66 clés étrangères, 92 CHECK, 288 NOT NULL, 25 UNIQUE et 2 exclusions."],
  ["11 — MCT", "Le MCT simplifié présente six traitements : recherche de disponibilité, réservation, check-in, prestations, paiement et check-out avec génération de la facture."],
  ["12 — Cycle de vie d'une réservation", "Une réservation passe par en_attente, confirmee, en_cours puis terminee, ou bien annulee. La base active contient 44 réservations en attente, 5 confirmées, 1 en cours, 10 terminées et 6 annulées."],
  ["13 — Vues SQL", "Onze vues fournissent les calculs utiles : reste à payer, facture par séjour, état des chambres, occupation mensuelle, chiffre d'affaires par service et fidélité client. Par exemple, v_occupation_mensuelle donne 8 nuitées vendues sur 899 en juillet 2026."],
  ["14 — Triggers", "Les triggers appliquent les règles dans PostgreSQL, même en écriture directe. Exemple réel de refus : une insertion sur la chambre 303 aux dates déjà occupées est rejetée par trg_controle_reservation avec le message indiquant que la chambre n'est pas prête ou appartient à une autre catégorie."],
  ["15 — Client : accueil et chambres", "Voici l'accueil avec le moteur de recherche, puis le catalogue des chambres alimenté par l'API et la base."],
  ["16 — Client : réservation et offres", "La réservation affiche les chambres disponibles pour les dates choisies, ici du 10 au 12 avril 2028. La page offres présente les offres publiées par l'hôtel."],
  ["17 — Client : restaurant et spa", "Les pages restaurant et spa présentent les prestations et cartes issues de la base."],
  ["18 — Client : blanchisserie et espace", "La blanchisserie permet de demander un service lié au séjour. L'espace client affiche les points de fidélité et la prochaine réservation."],
  ["19 — Employé : réception et check-in", "Côté réception, l'employé voit les réservations et peut annuler, faire le check-in ou le check-out. Le check-in attribue une chambre de la catégorie réservée."],
  ["20 — Employé : séjours et services", "L'écran séjours suit les nuitées, les services, la taxe et le déjà-payé. L'écran demandes de service centralise les prestations, le spa et le restaurant."],
  ["21 — Employé : factures et tableau de bord", "La facturation affiche les factures TTC et les paiements. Le tableau de bord présente l'occupation, l'ADR, le RevPAR et le chiffre d'affaires par service."],
  ["22 — Conclusion", "La chaîne réservation, séjour, services, paiement et facture est modélisée et implémentée. Les limites sont l'accès protégé selon les rôles et la simulation des paiements. Notre démonstration suit recherche, réservation, check-in, prestation, check-out puis facture."],
  ["23 — Merci", "Merci de votre attention. Nous sommes prêts pour les questions."]
];
for (const [t, s] of oral) md += `### Diapositive ${t}\n\n${s}\n\n`;
fs.writeFileSync(path.join(out, "dictionnaire_et_texte_oral.md"), md, "utf8");
console.log("DOC OK", md.length);
