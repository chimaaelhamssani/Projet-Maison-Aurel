-- =============================================================================
-- MAISON AUREL — Enrichissement idempotent (>= 15 lignes par table métier)
-- Fichier : db/13_seed_enrich_15.sql
-- Respecte le schéma PostgreSQL existant (PK, FK, CHECK, UNIQUE, EXCLUDE, triggers).
-- Ne touche jamais aux données existantes ni à la table hotel (1 établissement).
-- =============================================================================
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

BEGIN;

-- 1) Rôles complémentaires (9 -> 15)
INSERT INTO public.role(code_role, libelle, departement) VALUES
  ('concierge',   'Concierge',              'Conciergerie'),
  ('maintenance', 'Agent de maintenance',   'Maintenance'),
  ('securite',    'Agent de sécurité',      'Sécurité'),
  ('rh',          'Ressources humaines',    'Ressources humaines'),
  ('achats',      'Responsable achats',     'Achats'),
  ('marketing',   'Responsable marketing',  'Marketing')
ON CONFLICT (code_role) DO NOTHING;

-- 2) Équipements (8 -> 15)
INSERT INTO public.equipement(libelle, type_equipement) VALUES
  ('Télévision 4K',      'multimédia'),
  ('Sèche-cheveux',      'salle de bain'),
  ('Peignoirs & chaussons','confort'),
  ('Douche italienne',   'salle de bain'),
  ('Balcon privé',       'espace'),
  ('Dressing',           'espace'),
  ('Salon séparé',       'espace')
ON CONFLICT (libelle) DO NOTHING;

-- 3) Catégories de chambres (10 -> 15) + chambres physiques + équipements
DO $$
DECLARE
  v_hotel INTEGER;
  rec RECORD;
  v_cat INTEGER;
  v_room INTEGER;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;

  FOR rec IN
    SELECT * FROM (VALUES
      ('Chambre Standard Simple',  'Chambre calme et lumineuse pour un voyageur seul.', 150.00, 1, 18, 'Lit simple 120 cm',           'images/room1.jpg',          701),
      ('Chambre Confort Jardin',   'Chambre reposante ouverte sur la cour arborée.',    220.00, 2, 26, 'Lit Queen 160 cm',            'images/room2.jpg',          702),
      ('Chambre Familiale',        'Espace généreux pensé pour les séjours en famille.', 390.00, 4, 46, 'Lit King + 2 lits simples',   'images/room3.jpg',          703),
      ('Suite Duplex',             'Suite sur deux niveaux avec salon et chambre haute.',540.00, 4, 62, 'Lit King + canapé-lit',       'images/room-junior.jpg',    704),
      ('Suite Familiale Aurel',    'Grande suite avec deux chambres et salon lumineux.', 750.00, 6, 82, '2 Lits King + canapé-lit',    'images/room-aurel.jpg',     705)
    ) AS t(libelle, description, prix_base, capacite, superficie, type_lit, image, num_ch)
  LOOP
    SELECT id_categorie INTO v_cat FROM public.categorie_chambre WHERE id_hotel = v_hotel AND libelle = rec.libelle;
    IF v_cat IS NULL THEN
      INSERT INTO public.categorie_chambre(id_hotel, libelle, description, capacite, superficie, type_lit, prix_base, image, image_url)
      VALUES (v_hotel, rec.libelle, rec.description, rec.capacite, rec.superficie, rec.type_lit, rec.prix_base, rec.image, '/' || rec.image)
      RETURNING id_categorie INTO v_cat;
    END IF;

    INSERT INTO public.chambre(num_chambre, id_categorie, etage, etat, image_url)
    VALUES (rec.num_ch, v_cat, 7, 'prete', '/' || rec.image)
    ON CONFLICT (num_chambre) DO NOTHING;

    INSERT INTO public.equiper(id_categorie, id_equipement, quantite)
    SELECT v_cat, e.id_equipement, 1
    FROM public.equipement e
    WHERE e.libelle IN ('Wi-Fi', 'Climatisation', 'Coffre-fort')
    ON CONFLICT DO NOTHING;
  END LOOP;
END $$;

-- 4) Saisons non chevauchantes (2 -> 15) + tarifs associés
DO $$
DECLARE
  rec RECORD;
  v_saison INTEGER;
BEGIN
  FOR rec IN
    SELECT * FROM (VALUES
      ('Hiver 2025',          DATE '2025-01-10', DATE '2025-02-28', 1.05),
      ('Printemps 2025',      DATE '2025-04-01', DATE '2025-05-31', 1.12),
      ('Été 2025',            DATE '2025-07-01', DATE '2025-08-31', 1.25),
      ('Automne 2025',        DATE '2025-10-01', DATE '2025-11-15', 1.08),
      ('Fêtes 2025-2026',     DATE '2025-12-20', DATE '2026-01-05', 1.30),
      ('Printemps 2026',      DATE '2026-04-01', DATE '2026-05-31', 1.12),
      ('Automne 2026',        DATE '2026-10-01', DATE '2026-11-15', 1.08),
      ('Printemps 2027',      DATE '2027-04-01', DATE '2027-05-31', 1.15),
      ('Été 2027',            DATE '2027-07-01', DATE '2027-08-31', 1.28),
      ('Automne 2027',        DATE '2027-10-01', DATE '2027-11-15', 1.10),
      ('Fêtes 2027-2028',     DATE '2027-12-20', DATE '2028-01-05', 1.35),
      ('Printemps 2028',      DATE '2028-04-01', DATE '2028-05-31', 1.15),
      ('Été 2028',            DATE '2028-07-01', DATE '2028-08-31', 1.28)
    ) AS t(libelle, d1, d2, mult)
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM public.saison
      WHERE libelle = rec.libelle
         OR daterange(date_debut, date_fin, '[]') && daterange(rec.d1, rec.d2, '[]')
    ) THEN
      INSERT INTO public.saison(libelle, date_debut, date_fin)
      VALUES (rec.libelle, rec.d1, rec.d2)
      RETURNING id_saison INTO v_saison;

      INSERT INTO public.tarifer(id_categorie, id_saison, prix_nuit)
      SELECT c.id_categorie, v_saison, ROUND(c.prix_base * rec.mult, 2)
      FROM public.categorie_chambre c
      WHERE c.id_categorie <= 5
      ON CONFLICT DO NOTHING;
    END IF;
  END LOOP;
END $$;

-- 5) Forfaits (6 -> 15) + comprendre (12 -> 21+)
DO $$
DECLARE
  v_hotel INTEGER;
  rec RECORD;
  v_forfait INTEGER;
  v_svc INTEGER;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;
  SELECT id_service INTO v_svc FROM public.service WHERE disponible ORDER BY id_service LIMIT 1;

  FOR rec IN
    SELECT * FROM (VALUES
      ('Week-end Parisien',       'Deux petits-déjeuners et accès spa pour une pause urbaine.', 140.00),
      ('Détente Absolue',         'Soin du corps et accès spa illimité pour deux.',              195.00),
      ('Escapade Romantique',     'Dîner trois plats et accueil attentionné en chambre.',       220.00),
      ('Voyage d''Affaires',      'Petit-déjeuner express et pressing inclus.',                  85.00),
      ('Découverte Gastronomique','Brunch parisien et dîner signature.',                        175.00),
      ('Soin & Sérénité',         'Soin du visage et moment de détente au spa.',                165.00),
      ('Famille Heureuse',        'Petits-déjeuners et room service pensés pour la famille.',   160.00),
      ('Séjour Culturel',         'Accueil tardif et transfert aéroport inclus.',               145.00),
      ('Parenthèse Prestige',     'Expérience complète restaurant, spa et blanchisserie.',      260.00)
    ) AS t(libelle, description, prix)
  LOOP
    SELECT id_forfait INTO v_forfait FROM public.forfait WHERE id_hotel = v_hotel AND libelle = rec.libelle;
    IF v_forfait IS NULL THEN
      INSERT INTO public.forfait(id_hotel, libelle, description, prix, image_url)
      VALUES (v_hotel, rec.libelle, rec.description, rec.prix, '/images/offer-spa.jpg')
      RETURNING id_forfait INTO v_forfait;
    END IF;
    IF v_svc IS NOT NULL THEN
      INSERT INTO public.comprendre(id_forfait, id_service, quantite_incluse)
      VALUES (v_forfait, v_svc, 1)
      ON CONFLICT DO NOTHING;
    END IF;
  END LOOP;
END $$;

-- 6) Offres promotionnelles actives (10 -> 15)
DO $$
DECLARE
  v_hotel INTEGER;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;

  INSERT INTO public.offre(id_hotel, code_offre, titre, description, taux_remise, date_debut, date_fin, nuits_minimum, points_requis, image, image_url)
  VALUES
    (v_hotel, 'BIENETRE27', 'Pause Bien-Être',    'Prolongez votre séjour avec une remise sur les nuitées dès 2 nuits.', 10.00, DATE '2026-12-01', DATE '2027-12-31', 2, 0, 'images/v4/spa-treatment-home.jpg', '/images/v4/spa-treatment-home.jpg'),
    (v_hotel, 'GOURMAND27', 'Saison Gourmande',   'Un séjour pensé autour de la table dès 3 nuits.',                     12.00, DATE '2026-12-01', DATE '2027-12-31', 3, 0, 'images/menu-carte.jpg',    '/images/menu-carte.jpg'),
    (v_hotel, 'SUITE27',    'Privilège Suite',    'Avantage exclusif sur les séjours de 4 nuits ou plus.',             15.00, DATE '2026-12-01', DATE '2027-12-31', 4, 0, 'images/room-prestige.jpg', '/images/room-prestige.jpg'),
    (v_hotel, 'WEEKEND27',  'Douceur de Week-end','Tarif préférentiel pour une escapade de 2 nuits.',                   8.00, DATE '2026-12-01', DATE '2027-12-31', 2, 0, 'images/menu-petitdej.jpg', '/images/menu-petitdej.jpg'),
    (v_hotel, 'LONGSEJ27',  'Long Séjour Aurel',  'Remise exceptionnelle pour tout séjour de 5 nuits minimum.',        18.00, DATE '2026-12-01', DATE '2027-12-31', 5, 0, 'images/room-aurel.jpg', '/images/room-aurel.jpg')
  ON CONFLICT (code_offre) DO NOTHING;
END $$;

-- 7) Événements (6 -> 15)
INSERT INTO public.evenement(titre, date_evenement, description, image_url, image_alt, publie) VALUES
  ('Brunch des saveurs d''hiver',     DATE '2027-01-24', 'Un brunch généreux mettant à l''honneur les produits de saison.',        'images/evt1.jpg', 'Table de brunch à Maison Aurel', true),
  ('Soirée jazz au salon',            DATE '2027-02-06', 'Concert acoustique intimiste dans le grand salon.',                      'images/evt2.jpg', 'Soirée jazz au salon',           true),
  ('Atelier pâtisserie de saison',    DATE '2027-02-27', 'Rencontre avec notre chef pâtissier autour des desserts d''hiver.',       'images/evt3.jpg', 'Atelier pâtisserie',             true),
  ('Dégustation de thés rares',       DATE '2027-03-13', 'Découverte guidée de thés d''exception dans le salon de thé.',          'images/evt4.jpg', 'Dégustation de thés',            true),
  ('Rencontre autour du vin naturel', DATE '2027-04-03', 'Sélection de domaines indépendants commentée par notre sommelier.',      'images/evt5.jpg', 'Dégustation de vins',            true),
  ('Dimanche bien-être au spa',       DATE '2027-04-18', 'Parcours sensoriel et ateliers de relaxation tout l''après-midi.',       'images/evt6.jpg', 'Après-midi bien-être au spa',    true),
  ('Dîner des producteurs locaux',    DATE '2027-05-15', 'Menu dégustation conçu avec les maraîchers partenaires.',                'images/menu-carte.jpg', 'Dîner gastronomique',      true),
  ('Cocktail d''été sur la terrasse', DATE '2027-06-05', 'Créations fraîches de notre barman face aux toits de la ville.',         'images/menu-cocktails.jpg', 'Cocktails sur la terrasse',true),
  ('Soirée acoustique du solstice',   DATE '2027-06-21', 'Musique douce et lanternes pour célébrer l''arrivée de l''été.',         'images/hero-rooftop.jpg', 'Terrasse en soirée',       true)
ON CONFLICT (titre, date_evenement) DO NOTHING;

-- 8) FAQ (6 -> 15)
INSERT INTO public.faq(question, reponse, ordre, actif) VALUES
  ('Proposez-vous un service de blanchisserie express ?', 'Oui, la blanchisserie fonctionne en service standard ou express (+50 %) et est facturée directement sur la note du séjour à la livraison.', 7, true),
  ('Le spa est-il accessible aux clients de l''hôtel ?', 'Oui, notre espace spa et nos soins sont accessibles sur réservation depuis votre espace client ou auprès de la réception.', 8, true),
  ('Les tarifs varient-ils selon la saison ?', 'Oui, certaines périodes disposent d''un tarif saisonnier spécifique. Le prix exact est affiché avant toute confirmation.', 9, true),
  ('Comment obtenir des points de fidélité ?', 'Les points de fidélité sont attribués automatiquement sur les séjours terminés et facturés.', 10, true),
  ('Puis-je ajouter un petit-déjeuner ou un dîner à mon séjour ?', 'Oui, vous pouvez réserver une prestation depuis votre espace client ou demander son ajout à la réception pendant votre séjour.', 11, true),
  ('Quels moyens de paiement acceptez-vous ?', 'Les règlements sont acceptés par carte bancaire, espèces ou virement. Le solde doit être réglé avant le check-out.', 12, true),
  ('La taxe de séjour est-elle comprise dans le prix des nuitées ?', 'Non, la taxe de séjour est calculée en supplément selon le nombre de personnes et de nuits.', 13, true),
  ('Puis-je supprimer mon compte client ?', 'Oui, la suppression logique de votre compte est disponible depuis votre profil tout en conservant vos factures historiques.', 14, true),
  ('Disposez-vous d''un service de transfert aéroport ?', 'Oui, un transfert aéroport peut être réservé via notre conciergerie ou lors de la création de votre demande de service.', 15, true)
ON CONFLICT (question) DO NOTHING;

-- 9) Clients additionnels (pour atteindre >= 15 clients avec demo.client)
DO $$
DECLARE
  rec RECORD;
  v_id_compte INTEGER;
BEGIN
  FOR rec IN
    SELECT * FROM (VALUES
      ('client2@maison-aurel.test',  'Mme', 'Bennani',   'Sara',    '+212610000002', 'Maroc',  '1991-03-10'),
      ('client3@maison-aurel.test',  'M.',  'Cherkaoui', 'Youssef', '+212610000003', 'Maroc',  '1988-07-22'),
      ('client4@maison-aurel.test',  'Mme', 'Idrissi',   'Salma',   '+212610000004', 'Maroc',  '1994-11-05'),
      ('client5@maison-aurel.test',  'M.',  'Tazi',      'Karim',   '+212610000005', 'Maroc',  '1985-01-19'),
      ('client6@maison-aurel.test',  'Mme', 'Fassi',     'Nadia',   '+212610000006', 'France', '1992-09-14'),
      ('client7@maison-aurel.test',  'M.',  'Berrada',   'Omar',    '+212610000007', 'Maroc',  '1987-04-30'),
      ('client8@maison-aurel.test',  'Mme', 'Lahlou',    'Hiba',    '+212610000008', 'Maroc',  '1996-06-12'),
      ('client9@maison-aurel.test',  'M.',  'Chraibi',   'Mehdi',   '+212610000009', 'Maroc',  '1989-12-01'),
      ('client10@maison-aurel.test', 'Mme', 'Amrani',    'Imane',   '+212610000010', 'France', '1993-02-25'),
      ('client11@maison-aurel.test', 'M.',  'Ouazzani',  'Rachid',  '+212610000011', 'Maroc',  '1984-08-08'),
      ('client12@maison-aurel.test', 'Mme', 'Kettani',   'Lina',    '+212610000012', 'Maroc',  '1995-10-17'),
      ('client13@maison-aurel.test', 'M.',  'Sefrioui',  'Anas',    '+212610000013', 'Maroc',  '1990-05-03'),
      ('client14@maison-aurel.test', 'Mme', 'Benjelloun','Meryem',  '+212610000014', 'Maroc',  '1991-09-29'),
      ('client15@maison-aurel.test', 'M.',  'Naciri',    'Hamza',   '+212610000015', 'Maroc',  '1986-03-14')
    ) AS t(email, civ, nom, prenom, tel, pays, dn)
  LOOP
    INSERT INTO public.compte(email, mot_de_passe, email_verifie, statut)
    VALUES (rec.email, crypt(encode(gen_random_bytes(24), 'hex'), gen_salt('bf', 10)), true, 'actif')
    ON CONFLICT (email) DO NOTHING;

    SELECT id_compte INTO STRICT v_id_compte FROM public.compte WHERE email = rec.email;

    INSERT INTO public.client(id_compte, civilite, nom, prenom, email, telephone, pays, date_naissance, statut_compte)
    VALUES (v_id_compte, rec.civ, rec.nom, rec.prenom, rec.email, rec.tel, rec.pays, rec.dn::date, 'actif')
    ON CONFLICT (email) DO NOTHING;
  END LOOP;
END $$;

-- 10) Employés additionnels pour couvrir les 15 rôles (>= 15 employés)
DO $$
DECLARE
  v_hotel INTEGER;
  v_id_compte INTEGER;
  v_id_employe INTEGER;
  v_id_role INTEGER;
  rec RECORD;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;

  FOR rec IN
    SELECT * FROM (VALUES
      ('concierge.staff@maison-aurel.test',   'concierge',   'Chraibi',    'Mehdi',  '+212600000201'),
      ('maintenance.staff@maison-aurel.test', 'maintenance', 'Amrani',     'Tariq',  '+212600000202'),
      ('securite.staff@maison-aurel.test',    'securite',    'Ouazzani',   'Rachid', '+212600000203'),
      ('rh.staff@maison-aurel.test',          'rh',          'Kettani',    'Lina',   '+212600000204'),
      ('achats.staff@maison-aurel.test',      'achats',      'Sefrioui',   'Anas',   '+212600000205'),
      ('marketing.staff@maison-aurel.test',   'marketing',   'Benjelloun', 'Meryem', '+212600000206')
    ) AS t(email, code_role, nom, prenom, tel)
  LOOP
    SELECT id_role INTO STRICT v_id_role FROM public.role WHERE code_role = rec.code_role;

    INSERT INTO public.compte(email, mot_de_passe, email_verifie, statut)
    VALUES (rec.email, crypt(encode(gen_random_bytes(24), 'hex'), gen_salt('bf', 10)), true, 'actif')
    ON CONFLICT (email) DO NOTHING;

    SELECT id_compte INTO STRICT v_id_compte FROM public.compte WHERE email = rec.email;

    SELECT id_employe INTO v_id_employe FROM public.employe WHERE id_compte = v_id_compte LIMIT 1;
    IF v_id_employe IS NULL THEN
      INSERT INTO public.employe(id_compte, id_role, id_hotel, nom, prenom, telephone, date_embauche)
      VALUES (v_id_compte, v_id_role, v_hotel, rec.nom, rec.prenom, rec.tel, current_date - 120)
      RETURNING id_employe INTO v_id_employe;
    END IF;

    INSERT INTO public.employe_compte(id_employe, id_compte, principal)
    VALUES (v_id_employe, v_id_compte, true)
    ON CONFLICT DO NOTHING;
  END LOOP;
END $$;

-- 11) Planning shifts (>= 15 shifts non chevauchants autour du 2026-12-21)
DO $$
DECLARE
  emp RECORD;
  v_idx INTEGER := 0;
BEGIN
  FOR emp IN
    SELECT e.id_employe, r.code_role
    FROM public.employe e
    JOIN public.role r USING (id_role)
    ORDER BY e.id_employe
    LIMIT 15
  LOOP
    v_idx := v_idx + 1;
    IF NOT EXISTS (
      SELECT 1 FROM public.planning_shift
      WHERE id_employe = emp.id_employe AND jour = DATE '2026-12-21' + v_idx
    ) THEN
      INSERT INTO public.planning_shift(id_employe, jour, heure_debut, heure_fin, poste)
      VALUES (emp.id_employe, DATE '2026-12-21' + v_idx, TIME '08:00', TIME '16:00', emp.code_role);
    END IF;
  END LOOP;
END $$;

-- 12) Préférences et favoris clients (>= 15 lignes dans client_option)
INSERT INTO public.client_option(id_client, code_option, id_categorie, valeur_texte, valeur_booleenne, actif)
SELECT c.id_client, 'favori', 1 + ((c.id_client - 1) % 5), NULL, NULL, true
FROM public.client c
WHERE NOT EXISTS (
  SELECT 1 FROM public.client_option o
  WHERE o.id_client = c.id_client AND o.code_option = 'favori' AND o.actif
)
LIMIT 15;

INSERT INTO public.client_option(id_client, code_option, id_categorie, valeur_texte, valeur_booleenne, actif)
SELECT c.id_client, 'type_oreiller', NULL, 'Ferme', NULL, true
FROM public.client c
WHERE NOT EXISTS (
  SELECT 1 FROM public.client_option o
  WHERE o.id_client = c.id_client AND o.code_option = 'type_oreiller' AND o.actif
)
LIMIT 5;

-- 13) Réclamations, remarques et messages de contact (>= 15 lignes dans reclamation)
INSERT INTO public.reclamation(id_client, type_concerne, message, type_interaction, nom_contact, email_contact, statut)
SELECT NULL, 'autre', 'Demande de renseignements n° ' || g || ' sur les disponibilités de saison.', 'contact',
       'Visiteur ' || g, 'contact' || g || '@maison-aurel.test', 'ouverte'
FROM generate_series(1, 15) g
WHERE NOT EXISTS (
  SELECT 1 FROM public.reclamation WHERE email_contact = 'contact' || g || '@maison-aurel.test'
);

-- 14) Historique OTP (codes expirés & utilisés — aucun secret en clair ; timestamps anciens pour ne pas bloquer le rate limit)
INSERT INTO public.code_otp(id_compte, code_hache, usage_code, date_expiration, nb_tentatives, utilise)
SELECT c.id_compte, encode(digest('expired-seed-' || c.id_compte || '-' || g, 'sha256'), 'hex'),
       'inscription', (now() - interval '3 days')::timestamp, 0, true
FROM (SELECT id_compte, row_number() OVER (ORDER BY id_compte) AS g FROM public.compte LIMIT 15) c
WHERE (SELECT count(*) FROM public.code_otp) < 15;

INSERT INTO public.otp_request(email, usage_code, requested_at)
SELECT c.email, 'inscription', now() - interval '3 days'
FROM (SELECT email FROM public.compte ORDER BY id_compte LIMIT 15) c
WHERE (SELECT count(*) FROM public.otp_request) < 15;

-- 15) Hero clips d'archive inactifs (7 actifs conservés + 8 inactifs => 15 lignes sans changer le tour actif)
INSERT INTO public.hero_clip(ordre, titre, video_url, poster_url, lien, duree_s, actif)
SELECT 100 + g, 'Archive ambiance ' || g, '/media/hero.mp4', '/media/hero-poster.jpg', 'index.html', 6, false
FROM generate_series(1, 8) g
WHERE NOT EXISTS (SELECT 1 FROM public.hero_clip WHERE titre = 'Archive ambiance ' || g);

COMMIT;
