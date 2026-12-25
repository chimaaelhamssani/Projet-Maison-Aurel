-- Additive, repeatable demo data for the Maison Aurel school project.
-- All records inserted here are visibly marked as demo data.
-- This script does not create, drop, truncate, or delete database objects/data.
BEGIN;

INSERT INTO categorie_chambre
  (id_hotel, libelle, description, capacite, superficie, type_lit, prix_base, image)
SELECT h.id_hotel, x.libelle, x.description, x.capacite, x.superficie, x.type_lit, x.prix_base, x.image
FROM hotel h
CROSS JOIN (VALUES
  ('Chambre Executive [DÉMO]', 'Donnée de démonstration. Chambre lumineuse aux lignes sobres, avec espace de travail, lit King et équipements de confort référencés.', 2, 31, 'Lit King 180 cm', 285.00, 'images/room-executive.jpg'),
  ('Chambre Premium [DÉMO]', 'Donnée de démonstration. Chambre de belle superficie, au décor contemporain, avec lit King et éclairage d’ambiance.', 2, 34, 'Lit King 180 cm', 335.00, 'images/room-premium.jpg'),
  ('Chambre avec Balcon [DÉMO]', 'Donnée de démonstration. Chambre avec balcon privatif, grandes ouvertures et lit double, pensée pour un séjour à deux.', 2, 32, 'Lit double 160 cm', 355.00, 'images/room-balcony.jpg'),
  ('Chambre avec Terrasse [DÉMO]', 'Donnée de démonstration. Chambre avec terrasse privative, lit King et espace de détente intérieur.', 2, 38, 'Lit King 180 cm', 415.00, 'images/room-terrace.jpg'),
  ('Suite Prestige [DÉMO]', 'Donnée de démonstration. Suite avec chambre et salon, lit à baldaquin et couchage complémentaire pour accueillir jusqu’à trois personnes.', 3, 58, 'Lit King 200 cm + canapé-lit', 595.00, 'images/room-prestige.jpg')
) AS x(libelle, description, capacite, superficie, type_lit, prix_base, image)
WHERE h.nom = 'MAISON AUREL'
ON CONFLICT (id_hotel, libelle) DO NOTHING;

UPDATE categorie_chambre
SET image = CASE libelle
  WHEN 'Suite Junior' THEN 'images/room-junior.jpg'
  WHEN 'Suite Aurel' THEN 'images/room-aurel.jpg'
END
WHERE libelle IN ('Suite Junior', 'Suite Aurel')
  AND id_hotel = (SELECT id_hotel FROM hotel WHERE nom = 'MAISON AUREL' ORDER BY id_hotel LIMIT 1);

INSERT INTO chambre (num_chambre, id_categorie, etage)
SELECT x.num_chambre, c.id_categorie, 6
FROM (VALUES
  (601, 'Chambre Executive [DÉMO]'),
  (602, 'Chambre Premium [DÉMO]'),
  (603, 'Chambre avec Balcon [DÉMO]'),
  (604, 'Chambre avec Terrasse [DÉMO]'),
  (605, 'Suite Prestige [DÉMO]')
) AS x(num_chambre, libelle)
JOIN categorie_chambre c ON c.libelle = x.libelle
ON CONFLICT (num_chambre) DO NOTHING;

INSERT INTO equiper (id_categorie, id_equipement, quantite)
SELECT c.id_categorie, e.id_equipement, x.quantite
FROM (VALUES
  ('Chambre Executive [DÉMO]', 'Wi-Fi', 1),
  ('Chambre Executive [DÉMO]', 'Coffre-fort', 1),
  ('Chambre Executive [DÉMO]', 'Climatisation', 1),
  ('Chambre Executive [DÉMO]', 'Bureau', 1),
  ('Chambre Premium [DÉMO]', 'Wi-Fi', 1),
  ('Chambre Premium [DÉMO]', 'Coffre-fort', 1),
  ('Chambre Premium [DÉMO]', 'Minibar', 1),
  ('Chambre Premium [DÉMO]', 'Machine à café', 1),
  ('Chambre avec Balcon [DÉMO]', 'Wi-Fi', 1),
  ('Chambre avec Balcon [DÉMO]', 'Coffre-fort', 1),
  ('Chambre avec Balcon [DÉMO]', 'Climatisation', 1),
  ('Chambre avec Terrasse [DÉMO]', 'Wi-Fi', 1),
  ('Chambre avec Terrasse [DÉMO]', 'Coffre-fort', 1),
  ('Chambre avec Terrasse [DÉMO]', 'Terrasse privée', 1),
  ('Suite Prestige [DÉMO]', 'Wi-Fi', 1),
  ('Suite Prestige [DÉMO]', 'Coffre-fort', 1),
  ('Suite Prestige [DÉMO]', 'Minibar', 1),
  ('Suite Prestige [DÉMO]', 'Baignoire sur pieds', 1),
  ('Suite Prestige [DÉMO]', 'Terrasse privée', 1)
) AS x(libelle_categorie, libelle_equipement, quantite)
JOIN categorie_chambre c ON c.libelle = x.libelle_categorie
JOIN equipement e ON e.libelle = x.libelle_equipement
ON CONFLICT (id_categorie, id_equipement) DO NOTHING;

INSERT INTO tarifer (id_categorie, id_saison, prix_nuit)
SELECT c.id_categorie, s.id_saison,
       CASE s.libelle
         WHEN 'Été 2026' THEN CASE c.libelle
           WHEN 'Chambre Executive [DÉMO]' THEN 325
           WHEN 'Chambre Premium [DÉMO]' THEN 380
           WHEN 'Chambre avec Balcon [DÉMO]' THEN 405
           WHEN 'Chambre avec Terrasse [DÉMO]' THEN 470
           ELSE 675 END
         ELSE CASE c.libelle
           WHEN 'Chambre Executive [DÉMO]' THEN 355
           WHEN 'Chambre Premium [DÉMO]' THEN 420
           WHEN 'Chambre avec Balcon [DÉMO]' THEN 445
           WHEN 'Chambre avec Terrasse [DÉMO]' THEN 520
           ELSE 745 END
       END
FROM categorie_chambre c
CROSS JOIN saison s
WHERE c.libelle IN (
  'Chambre Executive [DÉMO]', 'Chambre Premium [DÉMO]',
  'Chambre avec Balcon [DÉMO]', 'Chambre avec Terrasse [DÉMO]', 'Suite Prestige [DÉMO]'
)
ON CONFLICT (id_categorie, id_saison) DO NOTHING;

INSERT INTO service (id_hotel, libelle, type_service, prix_unitaire)
SELECT h.id_hotel, x.libelle, x.type_service, x.prix_unitaire
FROM hotel h
CROSS JOIN (VALUES
  ('Démo — Brunch parisien', 'restaurant', 38.00),
  ('Démo — Petit-déjeuner', 'restaurant', 22.00),
  ('Démo — Dîner trois plats', 'restaurant', 86.00),
  ('Démo — Accès spa', 'spa', 40.00),
  ('Démo — Soin du visage 50 min', 'spa', 110.00),
  ('Démo — Nettoyage à sec express', 'blanchisserie', 12.00),
  ('Démo — Petit-déjeuner en chambre', 'chambre', 25.00)
) AS x(libelle, type_service, prix_unitaire)
WHERE h.nom = 'MAISON AUREL'
ON CONFLICT (libelle) DO NOTHING;

INSERT INTO forfait (id_hotel, libelle, description, prix)
SELECT h.id_hotel, x.libelle, x.description, x.prix
FROM hotel h
CROSS JOIN (VALUES
  ('Démo — Escapade bien-être', 'Donnée de démonstration : accès spa et soin du corps.', 155.00),
  ('Démo — Séjour gourmand', 'Donnée de démonstration : deux petits-déjeuners et un dîner.', 125.00),
  ('Démo — Parenthèse en suite', 'Donnée de démonstration : brunch et accès spa pour deux personnes.', 210.00),
  ('Démo — Séjour long', 'Donnée de démonstration : petit-déjeuner en chambre et pressing.', 95.00)
) AS x(libelle, description, prix)
WHERE h.nom = 'MAISON AUREL'
ON CONFLICT (libelle) DO NOTHING;

INSERT INTO comprendre (id_forfait, id_service, quantite_incluse)
SELECT f.id_forfait, s.id_service, x.quantite
FROM (VALUES
  ('Démo — Escapade bien-être', 'Démo — Accès spa', 2),
  ('Démo — Escapade bien-être', 'Soin du corps 60 min', 1),
  ('Démo — Séjour gourmand', 'Démo — Petit-déjeuner', 2),
  ('Démo — Séjour gourmand', 'Démo — Dîner trois plats', 1),
  ('Démo — Parenthèse en suite', 'Démo — Brunch parisien', 2),
  ('Démo — Parenthèse en suite', 'Démo — Accès spa', 2),
  ('Démo — Séjour long', 'Démo — Petit-déjeuner en chambre', 2),
  ('Démo — Séjour long', 'Démo — Nettoyage à sec express', 2)
) AS x(libelle_forfait, libelle_service, quantite)
JOIN forfait f ON f.libelle = x.libelle_forfait
JOIN service s ON s.libelle = x.libelle_service
ON CONFLICT (id_forfait, id_service) DO NOTHING;

INSERT INTO offre
  (id_hotel, code_offre, titre, description, taux_remise, date_debut, date_fin, image)
SELECT h.id_hotel, x.code_offre, x.titre, x.description, x.taux_remise,
       CURRENT_DATE - 30, CURRENT_DATE + 180, x.image
FROM hotel h
CROSS JOIN (VALUES
  ('DEMO_BIENETRE', 'Démo — Parenthèse bien-être', 'Exemple pédagogique : remise de démonstration sur une sélection de séjours.', 10.00, 'images/exp-renaissance.jpg'),
  ('DEMO_GOURMAND', 'Démo — Escapade gourmande', 'Exemple pédagogique : offre fictive associée aux prestations de restauration.', 8.00, 'images/exp-sens.jpg'),
  ('DEMO_SUITE', 'Démo — Séjour en suite', 'Exemple pédagogique : promotion fictive pour illustrer le parcours de réservation.', 12.00, 'images/room-prestige.jpg'),
  ('DEMO_BALCON', 'Démo — Séjour avec balcon', 'Exemple pédagogique : offre fictive sur une catégorie avec balcon.', 5.00, 'images/room-balcony.jpg'),
  ('DEMO_TERRASSE', 'Démo — Séjour terrasse', 'Exemple pédagogique : promotion fictive sur une catégorie avec terrasse.', 7.00, 'images/room-terrace.jpg'),
  ('DEMO_LONG', 'Démo — Séjour prolongé', 'Exemple pédagogique : offre fictive pour illustrer les séjours de plusieurs nuits.', 9.00, 'images/room-executive.jpg'),
  ('DEMO_PRESTIGE', 'Démo — Découverte Prestige', 'Exemple pédagogique : remise fictive sur la Suite Prestige.', 15.00, 'images/room-prestige.jpg')
) AS x(code_offre, titre, description, taux_remise, image)
WHERE h.nom = 'MAISON AUREL'
ON CONFLICT (code_offre) DO NOTHING;

INSERT INTO compte (email, mot_de_passe, email_verifie)
SELECT x.email, crypt('Demo@2026!', gen_salt('bf', 10)), TRUE
FROM (VALUES
  ('demo.client01@maison-aurel.test'), ('demo.client02@maison-aurel.test'),
  ('demo.client03@maison-aurel.test'), ('demo.client04@maison-aurel.test'),
  ('demo.client05@maison-aurel.test'), ('demo.client06@maison-aurel.test'),
  ('demo.client07@maison-aurel.test'), ('demo.client08@maison-aurel.test'),
  ('demo.client09@maison-aurel.test'), ('demo.client10@maison-aurel.test'),
  ('demo.client11@maison-aurel.test'), ('demo.client12@maison-aurel.test')
) AS x(email)
ON CONFLICT (email) DO NOTHING;

INSERT INTO client (id_compte, civilite, nom, prenom, email, telephone, pays)
SELECT co.id_compte, x.civilite, x.nom, x.prenom, x.email, x.telephone, x.pays
FROM (VALUES
  ('Mme', 'Demo01', 'Camille', 'demo.client01@maison-aurel.test', '+33600000101', 'France'),
  ('M.', 'Demo02', 'Noah', 'demo.client02@maison-aurel.test', '+33600000102', 'France'),
  ('Mme', 'Demo03', 'Lina', 'demo.client03@maison-aurel.test', '+33600000103', 'Belgique'),
  ('M.', 'Demo04', 'Adam', 'demo.client04@maison-aurel.test', '+33600000104', 'Suisse'),
  ('Mme', 'Demo05', 'Ines', 'demo.client05@maison-aurel.test', '+33600000105', 'Maroc'),
  ('M.', 'Demo06', 'Gabriel', 'demo.client06@maison-aurel.test', '+33600000106', 'France'),
  ('Mme', 'Demo07', 'Sarah', 'demo.client07@maison-aurel.test', '+33600000107', 'Canada'),
  ('M.', 'Demo08', 'Elias', 'demo.client08@maison-aurel.test', '+33600000108', 'France'),
  ('Mme', 'Demo09', 'Lea', 'demo.client09@maison-aurel.test', '+33600000109', 'Espagne'),
  ('M.', 'Demo10', 'Louis', 'demo.client10@maison-aurel.test', '+33600000110', 'France'),
  ('Mme', 'Demo11', 'Maya', 'demo.client11@maison-aurel.test', '+33600000111', 'Italie'),
  ('M.', 'Demo12', 'Hugo', 'demo.client12@maison-aurel.test', '+33600000112', 'France')
) AS x(civilite, nom, prenom, email, telephone, pays)
JOIN compte co ON co.email = x.email
ON CONFLICT (email) DO NOTHING;

INSERT INTO reservation
  (id_client, id_categorie, num_chambre, id_forfait, id_employe,
   date_arrivee, date_depart, nb_adultes, nb_enfants, statut, remarques)
SELECT cl.id_client, c.id_categorie, x.num_chambre, f.id_forfait, emp.id_employe,
       x.date_arrivee, x.date_depart, x.nb_adultes, x.nb_enfants, 'confirmee',
       '[DEMO-SEED-V1] ' || x.reference
FROM (VALUES
  ('demo.client01@maison-aurel.test', 'Chambre Executive [DÉMO]', 601, '2026-02-10'::date, '2026-02-12'::date, 2, 0, 'Démo — Escapade bien-être', 'séjour 01'),
  ('demo.client02@maison-aurel.test', 'Chambre Premium [DÉMO]', 602, '2026-03-15'::date, '2026-03-18'::date, 2, 0, 'Démo — Séjour gourmand', 'séjour 02'),
  ('demo.client03@maison-aurel.test', 'Chambre avec Balcon [DÉMO]', 603, '2026-04-04'::date, '2026-04-07'::date, 2, 0, NULL, 'séjour 03'),
  ('demo.client04@maison-aurel.test', 'Chambre avec Terrasse [DÉMO]', 604, '2026-05-12'::date, '2026-05-15'::date, 2, 0, 'Démo — Parenthèse en suite', 'séjour 04'),
  ('demo.client05@maison-aurel.test', 'Suite Prestige [DÉMO]', 605, '2026-06-08'::date, '2026-06-12'::date, 2, 1, 'Démo — Escapade bien-être', 'séjour 05'),
  ('demo.client06@maison-aurel.test', 'Chambre Executive [DÉMO]', 601, '2026-06-20'::date, '2026-06-23'::date, 1, 0, 'Démo — Séjour long', 'séjour 06'),
  ('demo.client07@maison-aurel.test', 'Chambre Premium [DÉMO]', 602, '2026-07-10'::date, '2026-07-12'::date, 2, 0, 'Démo — Séjour gourmand', 'séjour 07'),
  ('demo.client08@maison-aurel.test', 'Chambre avec Balcon [DÉMO]', 603, '2026-07-20'::date, '2026-07-23'::date, 2, 0, NULL, 'séjour 08'),
  ('demo.client09@maison-aurel.test', 'Chambre avec Terrasse [DÉMO]', 604, '2026-08-08'::date, '2026-08-11'::date, 2, 0, 'Démo — Parenthèse en suite', 'séjour 09'),
  ('demo.client10@maison-aurel.test', 'Suite Prestige [DÉMO]', 605, '2026-08-18'::date, '2026-08-22'::date, 2, 1, 'Démo — Escapade bien-être', 'séjour 10'),
  ('demo.client11@maison-aurel.test', 'Chambre Executive [DÉMO]', 601, '2026-09-05'::date, '2026-09-07'::date, 2, 0, NULL, 'séjour 11'),
  ('demo.client12@maison-aurel.test', 'Chambre Premium [DÉMO]', 602, '2026-09-18'::date, '2026-09-21'::date, 2, 0, 'Démo — Séjour gourmand', 'séjour 12')
) AS x(email, libelle_categorie, num_chambre, date_arrivee, date_depart, nb_adultes, nb_enfants, libelle_forfait, reference)
JOIN client cl ON cl.email = x.email
JOIN categorie_chambre c ON c.libelle = x.libelle_categorie
CROSS JOIN (
  SELECT e.id_employe
  FROM employe e JOIN role ro USING (id_role)
  WHERE ro.code_role = 'reservation'
  ORDER BY e.id_employe LIMIT 1
) emp
LEFT JOIN forfait f ON f.libelle = x.libelle_forfait
WHERE NOT EXISTS (
  SELECT 1 FROM reservation existing
  WHERE existing.remarques = '[DEMO-SEED-V1] ' || x.reference
);

INSERT INTO sejour
  (num_reservation, id_employe_arrivee, date_checkin)
SELECT r.num_reservation, reception.id_employe, r.date_arrivee + TIME '15:00'
FROM reservation r
CROSS JOIN (
  SELECT e.id_employe
  FROM employe e JOIN role ro USING (id_role)
  WHERE ro.code_role = 'reception'
  ORDER BY e.id_employe LIMIT 1
) reception
WHERE r.remarques LIKE '[DEMO-SEED-V1] %'
  AND NOT EXISTS (SELECT 1 FROM sejour s WHERE s.num_reservation = r.num_reservation);

WITH demo_stays AS (
  SELECT s.num_sejour, s.date_checkin::date AS checkin_day,
         row_number() OVER (ORDER BY s.num_sejour) AS sequence
  FROM sejour s
  JOIN reservation r USING (num_reservation)
  WHERE r.remarques LIKE '[DEMO-SEED-V1] %'
), chosen_services AS (
  SELECT d.*,
         CASE (d.sequence - 1) % 4
           WHEN 0 THEN 'Démo — Petit-déjeuner'
           WHEN 1 THEN 'Démo — Soin du visage 50 min'
           WHEN 2 THEN 'Démo — Brunch parisien'
           ELSE 'Démo — Nettoyage à sec express'
         END AS service_name
  FROM demo_stays d
)
INSERT INTO consommer (num_sejour, id_service, date_heure, quantite, prix_applique, statut)
SELECT d.num_sejour, svc.id_service, d.checkin_day + TIME '16:00',
       1, svc.prix_unitaire, 'livree'
FROM chosen_services d
JOIN service svc ON svc.libelle = d.service_name
WHERE NOT EXISTS (
  SELECT 1 FROM consommer c
  WHERE c.num_sejour = d.num_sejour
    AND c.id_service = svc.id_service
    AND c.date_heure = d.checkin_day + TIME '16:00'
);

UPDATE sejour s
SET id_employe_depart = reception.id_employe,
    date_checkout = r.date_depart + TIME '11:00'
FROM reservation r
CROSS JOIN (
  SELECT e.id_employe
  FROM employe e JOIN role ro USING (id_role)
  WHERE ro.code_role = 'reception'
  ORDER BY e.id_employe LIMIT 1
) reception
WHERE s.num_reservation = r.num_reservation
  AND r.remarques LIKE '[DEMO-SEED-V1] %'
  AND s.date_checkout IS NULL;

DO $$
DECLARE stay_id INTEGER;
BEGIN
  FOR stay_id IN
    SELECT s.num_sejour
    FROM sejour s
    JOIN reservation r USING (num_reservation)
    LEFT JOIN facture f USING (num_sejour)
    WHERE r.remarques LIKE '[DEMO-SEED-V1] %'
      AND f.num_facture IS NULL
  LOOP
    PERFORM f_generer_facture(stay_id);
  END LOOP;
END $$;

INSERT INTO paiement
  (num_reservation, id_employe, date_paiement, montant, type_paiement, mode_paiement)
SELECT r.num_reservation, emp.id_employe, r.date_arrivee - INTERVAL '30 days',
       ROUND(r.montant_prevu * h.taux_acompte / 100, 2), 'acompte', 'carte'
FROM reservation r
JOIN client cl USING (id_client)
JOIN hotel h ON h.id_hotel = (SELECT id_hotel FROM categorie_chambre WHERE id_categorie = r.id_categorie)
LEFT JOIN employe emp ON emp.id_employe = (
  SELECT e.id_employe FROM employe e JOIN role ro USING (id_role)
  WHERE ro.code_role = 'reservation' ORDER BY e.id_employe LIMIT 1
)
WHERE r.remarques LIKE '[DEMO-SEED-V1] %'
  AND NOT EXISTS (SELECT 1 FROM paiement p WHERE p.num_reservation = r.num_reservation AND p.type_paiement = 'acompte');

INSERT INTO paiement
  (num_reservation, id_employe, date_paiement, montant, type_paiement, mode_paiement)
SELECT r.num_reservation, emp.id_employe, s.date_checkout,
       f.total_ttc - ROUND(r.montant_prevu * h.taux_acompte / 100, 2), 'solde', 'carte'
FROM reservation r
JOIN sejour s USING (num_reservation)
JOIN facture f USING (num_sejour)
JOIN categorie_chambre c USING (id_categorie)
JOIN hotel h USING (id_hotel)
CROSS JOIN (
  SELECT e.id_employe
  FROM employe e JOIN role r USING (id_role)
  WHERE r.code_role = 'finance'
  ORDER BY e.id_employe LIMIT 1
) emp
WHERE r.remarques LIKE '[DEMO-SEED-V1] %'
  AND NOT EXISTS (SELECT 1 FROM paiement p WHERE p.num_reservation = r.num_reservation AND p.type_paiement = 'solde');

WITH ranked_stays AS (
  SELECT s.num_sejour, r.date_depart,
         row_number() OVER (ORDER BY s.num_sejour) AS sequence
  FROM sejour s
  JOIN reservation r USING (num_reservation)
  WHERE r.remarques LIKE '[DEMO-SEED-V1] %'
)
INSERT INTO avis (num_sejour, note, commentaire, date_avis)
SELECT num_sejour, 4 + (sequence % 2),
       '[DÉMO] Avis de démonstration pour valider le parcours client.',
       date_depart + 1
FROM ranked_stays
WHERE sequence <= 10
  AND NOT EXISTS (SELECT 1 FROM avis a WHERE a.num_sejour = ranked_stays.num_sejour);

INSERT INTO reclamation (id_client, id_employe, type_concerne, message, statut)
SELECT cl.id_client,
       CASE WHEN x.statut = 'ouverte' THEN NULL ELSE reception.id_employe END,
       x.type_concerne, x.message, x.statut
FROM (VALUES
  ('demo.client01@maison-aurel.test', 'chambre', '[DÉMO] Exemple : demande de vérification du réglage de la chambre.', 'resolue'),
  ('demo.client02@maison-aurel.test', 'restaurant', '[DÉMO] Exemple : question sur la composition du petit-déjeuner.', 'en_cours'),
  ('demo.client03@maison-aurel.test', 'spa', '[DÉMO] Exemple : demande de précision sur l’horaire du soin.', 'resolue'),
  ('demo.client04@maison-aurel.test', 'blanchisserie', '[DÉMO] Exemple : suivi d’une demande de pressing.', 'ouverte'),
  ('demo.client05@maison-aurel.test', 'chambre', '[DÉMO] Exemple : signalement d’un équipement à contrôler.', 'en_cours'),
  ('demo.client06@maison-aurel.test', 'reception', '[DÉMO] Exemple : demande d’information avant l’arrivée.', 'resolue'),
  ('demo.client07@maison-aurel.test', 'restaurant', '[DÉMO] Exemple : question sur une prestation de restauration.', 'ouverte'),
  ('demo.client08@maison-aurel.test', 'spa', '[DÉMO] Exemple : demande de confirmation d’une prestation.', 'resolue'),
  ('demo.client09@maison-aurel.test', 'chambre', '[DÉMO] Exemple : demande d’assistance pendant le séjour.', 'resolue'),
  ('demo.client10@maison-aurel.test', 'autre', '[DÉMO] Exemple : retour général après un séjour.', 'resolue')
) AS x(email, type_concerne, message, statut)
JOIN client cl ON cl.email = x.email
CROSS JOIN (
  SELECT e.id_employe
  FROM employe e JOIN role ro USING (id_role)
  WHERE ro.code_role = 'reception'
  ORDER BY e.id_employe LIMIT 1
) reception
WHERE NOT EXISTS (
  SELECT 1 FROM reclamation existing
  WHERE existing.id_client = cl.id_client AND existing.message = x.message
);

COMMIT;

SELECT 'categorie_chambre' AS table_name, COUNT(*) AS demo_rows
FROM categorie_chambre WHERE libelle LIKE '%[DÉMO]%'
UNION ALL SELECT 'chambre', COUNT(*) FROM chambre WHERE num_chambre BETWEEN 601 AND 605
UNION ALL SELECT 'client', COUNT(*) FROM client WHERE email LIKE 'demo.client%@maison-aurel.test'
UNION ALL SELECT 'reservation', COUNT(*) FROM reservation WHERE remarques LIKE '[DEMO-SEED-V1] %'
UNION ALL SELECT 'sejour', COUNT(*) FROM sejour s JOIN reservation r USING (num_reservation) WHERE r.remarques LIKE '[DEMO-SEED-V1] %'
UNION ALL SELECT 'facture', COUNT(*) FROM facture f JOIN sejour s USING (num_sejour) JOIN reservation r USING (num_reservation) WHERE r.remarques LIKE '[DEMO-SEED-V1] %';
