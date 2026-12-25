-- MAISON AUREL - Jeu de donnees final de demonstration
-- Idempotent: peut etre rejoue apres db/01 a db/22.
-- Les comptes sont uniquement des fixtures locales; ils ne sont pas destines a la production.

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

CREATE TABLE IF NOT EXISTS public.images_used (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  image_id varchar(100) NOT NULL,
  source_url varchar(500) NOT NULL,
  section varchar(100) NOT NULL,
  used_at timestamp without time zone NOT NULL DEFAULT now(),
  UNIQUE(image_id, section)
);

BEGIN;

-- 23 références d'images réelles de l'ancienne inventaire, sans téléchargement automatique.
INSERT INTO public.images_used(image_id,source_url,section)
VALUES
  ('dMWEdVQcBW0','https://unsplash.com/photos/green-and-white-plant-in-close-up-photography-dMWEdVQcBW0','Experiences'),
  ('UO02gAW3c0c','https://unsplash.com/photos/gray-landmark-building-UO02gAW3c0c','Guide Marais'),
  ('CKn6fbGPOpE','https://unsplash.com/photos/people-walking-on-street-near-buildings-during-daytime-CKn6fbGPOpE','Guide Montmartre'),
  ('p5IyIl4wIfU','https://unsplash.com/photos/black-and-white-restaurant-with-chairs-and-tables-p5IyIl4wIfU','Guide Saint-Germain'),
  ('F72OPQwVITo','https://unsplash.com/photos/a-man-sitting-in-a-chair-in-front-of-a-store-F72OPQwVITo','Guide Quais de Seine'),
  ('EUzxLX8p8IA','https://unsplash.com/photos/a-city-street-with-a-bunch-of-people-walking-down-it-EUzxLX8p8IA','Hero'),
  ('7GkyzWeM0eg','https://unsplash.com/photos/a-cup-of-hot-chocolate-sitting-on-top-of-a-wooden-board-7GkyzWeM0eg','Offre Noel'),
  ('JbLuAdWm4tg','https://unsplash.com/photos/black-and-white-round-container-JbLuAdWm4tg','Offre Renaissance'),
  ('hrlvr2ZlUNk','https://unsplash.com/photos/breakfast-spread-with-waffles-eggs-and-juice-hrlvr2ZlUNk','Offre Potager'),
  ('6MYm-cUJRB0','https://unsplash.com/photos/white-bed-pillow-on-white-bed-6MYm-cUJRB0','Chambre Classique'),
  ('Bj_rcSC5XfE','https://unsplash.com/photos/well-arrange-room-Bj_rcSC5XfE','Chambre Deluxe'),
  ('w84MOrTfbdw','https://unsplash.com/photos/black-bed-linen-near-white-table-w84MOrTfbdw','Chambre Superieure'),
  ('gREquCUXQLI','https://unsplash.com/photos/tidy-room-filled-with-furnitures-gREquCUXQLI','Suite Junior'),
  ('Fc7hOSm1LhI','https://unsplash.com/photos/city-building-illustration-during-day-time-Fc7hOSm1LhI','Suite Aurel'),
  ('S2Eql9vHN3o','https://unsplash.com/photos/a-person-cutting-up-vegetables-on-a-cutting-board-S2Eql9vHN3o','Restaurant'),
  ('5aJVJvJ9rG8','https://unsplash.com/photos/a-pile-of-different-types-of-vegetables-on-a-white-surface-5aJVJvJ9rG8','Restaurant'),
  ('xBFTjrMIC0c','https://unsplash.com/photos/three-clear-glass-cups-with-juice-xBFTjrMIC0c','Restaurant'),
  ('sqkXyyj4WdE','https://unsplash.com/photos/a-bunch-of-croissants-that-are-on-a-table-sqkXyyj4WdE','Restaurant'),
  ('xX0MKVVhHR4','https://unsplash.com/photos/a-large-indoor-swimming-pool-in-a-house-xX0MKVVhHR4','Spa'),
  ('ZrsbryXFiG0','https://unsplash.com/photos/a-bathroom-with-a-black-and-white-tiled-wall-ZrsbryXFiG0','Spa'),
  ('1CYTR8rLeN0','https://unsplash.com/photos/a-large-ship-in-a-body-of-water-1CYTR8rLeN0','Rooftop'),
  ('e_oMPKSoKMA','https://unsplash.com/photos/tomatoes-growing-on-a-plant-in-a-greenhouse-e_oMPKSoKMA','Rooftop'),
  ('y-XZf_TNRms','https://unsplash.com/photos/chef-chopping-vegetables-in-restaurant-kitchen-y-XZf_TNRms','Experiences')
ON CONFLICT(image_id,section) DO UPDATE
  SET source_url=EXCLUDED.source_url;

DO $$
DECLARE
  v_hotel INTEGER;
  v_role_reception INTEGER;
  v_role_laundry INTEGER;
  v_employee_reception INTEGER;
  v_employee_laundry INTEGER;
  v_category INTEGER;
  v_service INTEGER;
  v_account INTEGER;
  v_client INTEGER;
  v_reservation INTEGER;
  v_stay INTEGER;
  v_amount NUMERIC(10,2);
  rec RECORD;
  i INTEGER;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;
  SELECT id_role INTO STRICT v_role_reception FROM public.role WHERE code_role='reception';
  SELECT id_role INTO STRICT v_role_laundry FROM public.role WHERE code_role='laundry';
  SELECT id_categorie INTO STRICT v_category FROM public.categorie_chambre
    WHERE id_hotel=v_hotel ORDER BY id_categorie LIMIT 1;
  SELECT id_service INTO STRICT v_service FROM public.service
    WHERE id_hotel=v_hotel AND disponible ORDER BY id_service LIMIT 1;

  SELECT e.id_employe INTO v_employee_reception
  FROM public.employe e JOIN public.role r USING(id_role)
  WHERE r.code_role='reception' ORDER BY e.id_employe LIMIT 1;

  SELECT e.id_employe INTO v_employee_laundry
  FROM public.employe e JOIN public.role r USING(id_role)
  WHERE r.code_role='laundry' ORDER BY e.id_employe LIMIT 1;

  IF v_employee_reception IS NULL THEN
    RAISE EXCEPTION 'Employee reception requis';
  END IF;
  IF v_employee_laundry IS NULL THEN
    RAISE EXCEPTION 'Employee blanchisserie requis';
  END IF;

  -- Donnees reelles copiees depuis la base ancienne sauvegardee.
  UPDATE public.hotel
  SET nom='MAISON AUREL',
      adresse='12 rue des Lumières',
      ville='75004 Paris',
      telephone='+33 1 99 00 00 00',
      email='reservation@maison-aurel.fr',
      taxe_sejour=5.00,
      taux_tva=10.00,
      taux_acompte=30.00,
      delai_annulation_heures=48
  WHERE id_hotel=v_hotel;

  INSERT INTO public.categorie_chambre(id_hotel,libelle,description,capacite,superficie,type_lit,prix_base,image,image_url)
  VALUES
    (v_hotel,'Chambre Classique','Chambre calme sur cour, salle de bain en marbre blanc.',2,22,'Lit double 160 cm',180.00,'images/room1.jpg','/images/room1.jpg'),
    (v_hotel,'Chambre Supérieure','Plus d''espace, un vrai bureau et une grande fenêtre sur rue.',2,28,'Lit King 180 cm',240.00,'images/room2.jpg','/images/room2.jpg'),
    (v_hotel,'Chambre Deluxe','Coin salon, baignoire sur pieds, vue sur jardin.',3,35,'Lit King + canapé-lit',320.00,'images/room3.jpg','/images/room3.jpg'),
    (v_hotel,'Suite Junior','Chambre et salon ouverts, dressing et terrasse.',3,45,'Lit King 200 cm',420.00,'images/room-junior.jpg','/images/room-junior.jpg'),
    (v_hotel,'Suite Aurel','Deux chambres, terrasse privée et accès direct au spa.',4,70,'Lit King + lit double',690.00,'images/room-aurel.jpg','/images/room-aurel.jpg')
  ON CONFLICT (id_hotel,libelle) DO UPDATE
    SET description=EXCLUDED.description,
        capacite=EXCLUDED.capacite,
        superficie=EXCLUDED.superficie,
        type_lit=EXCLUDED.type_lit,
        prix_base=EXCLUDED.prix_base,
        image=EXCLUDED.image,
        image_url=EXCLUDED.image_url;

  -- 24 chambres réelles de l'ancien catalogue.
  INSERT INTO public.chambre(num_chambre,id_categorie,etage,etat,image_url)
  SELECT n.num_chambre,c.id_categorie,n.etage,n.etat,
         CASE c.libelle
           WHEN 'Chambre Classique' THEN '/images/room1.jpg'
           WHEN 'Chambre Supérieure' THEN '/images/room2.jpg'
           WHEN 'Chambre Deluxe' THEN '/images/room3.jpg'
           WHEN 'Suite Junior' THEN '/images/room-junior.jpg'
           WHEN 'Suite Aurel' THEN '/images/room-aurel.jpg'
         END
  FROM (VALUES
    (101,'Chambre Classique',1,'sale'),(102,'Chambre Classique',1,'occupee'),
    (103,'Chambre Classique',1,'prete'),(104,'Chambre Classique',1,'prete'),
    (105,'Chambre Classique',1,'prete'),(106,'Chambre Classique',1,'prete'),
    (201,'Chambre Supérieure',2,'sale'),(202,'Chambre Supérieure',2,'prete'),
    (203,'Chambre Supérieure',2,'prete'),(204,'Chambre Supérieure',2,'prete'),
    (205,'Chambre Supérieure',2,'prete'),(301,'Chambre Deluxe',3,'sale'),
    (302,'Chambre Deluxe',3,'prete'),(303,'Chambre Deluxe',3,'prete'),
    (304,'Chambre Deluxe',3,'prete'),(401,'Suite Junior',4,'sale'),
    (402,'Suite Junior',4,'prete'),(403,'Suite Junior',4,'prete'),
    (501,'Suite Aurel',5,'prete')
  ) AS n(num_chambre,libelle,etage,etat)
  JOIN public.categorie_chambre c ON c.id_hotel=v_hotel AND c.libelle=n.libelle
  ON CONFLICT(num_chambre) DO NOTHING;

  INSERT INTO public.saison(libelle,date_debut,date_fin)
  VALUES
    ('Été 2026',DATE '2026-07-01',DATE '2026-08-31'),
    ('Fêtes 2026-2027',DATE '2026-12-20',DATE '2027-01-05')
  ON CONFLICT(libelle) DO NOTHING;

  INSERT INTO public.tarifer(id_categorie,id_saison,prix_nuit)
  SELECT c.id_categorie,s.id_saison,t.prix_nuit
  FROM (
    VALUES
      ('Chambre Classique','Été 2026',210.00),
      ('Chambre Classique','Fêtes 2026-2027',230.00),
      ('Chambre Supérieure','Été 2026',280.00),
      ('Chambre Supérieure','Fêtes 2026-2027',300.00),
      ('Chambre Deluxe','Été 2026',370.00),
      ('Chambre Deluxe','Fêtes 2026-2027',390.00),
      ('Suite Junior','Été 2026',480.00),
      ('Suite Junior','Fêtes 2026-2027',480.00),
      ('Suite Aurel','Été 2026',780.00),
      ('Suite Aurel','Fêtes 2026-2027',850.00)
  ) AS t(libelle,saison,prix_nuit)
  JOIN public.categorie_chambre c ON c.id_hotel=v_hotel AND c.libelle=t.libelle
  JOIN public.saison s ON s.libelle=t.saison
  ON CONFLICT(id_categorie,id_saison) DO UPDATE
    SET prix_nuit=EXCLUDED.prix_nuit;

  INSERT INTO public.service(id_hotel,libelle,type_service,prix_unitaire,disponible)
  SELECT v_hotel,t.libelle,t.type_service,t.prix_unitaire,true
  FROM (VALUES
    ('Petit-déjeuner','restaurant',22.00),
    ('Dîner trois plats','restaurant',86.00),
    ('Soin du corps 60 min','spa',120.00),
    ('Accès spa','spa',40.00),
    ('Pressing (pièce)','blanchisserie',7.00),
    ('Repassage express (pièce)','blanchisserie',5.00),
    ('Room service','chambre',18.00),
    ('Transfert aéroport','reception',75.00)
  ) AS t(libelle,type_service,prix_unitaire)
  WHERE NOT EXISTS (
    SELECT 1 FROM public.service s
    WHERE s.id_hotel=v_hotel AND s.libelle=t.libelle
  );

  INSERT INTO public.offre(id_hotel,code_offre,titre,description,taux_remise,date_debut,date_fin,nuits_minimum,points_requis,image,image_url)
  VALUES
    (v_hotel,'LINGE5','Blanchisserie express offerte','Cinq pièces dès 5 nuits.',0.00,DATE '2026-01-01',DATE '2027-12-31',5,0,'images/laundry.jpg','/images/laundry.jpg'),
    (v_hotel,'NOEL26','Les marchés de Noël','Chocolat chaud et départ tardif.',0.00,DATE '2026-11-25',DATE '2027-01-05',1,0,'images/offer-hiver.jpg','/images/offer-hiver.jpg'),
    (v_hotel,'RENAISSANCE','Rituel Renaissance','Remise dès deux nuits.',15.00,DATE '2026-01-01',DATE '2027-12-31',2,0,'images/exp-renaissance.jpg','/images/exp-renaissance.jpg')
  ON CONFLICT(code_offre) DO UPDATE
    SET titre=EXCLUDED.titre,
        description=EXCLUDED.description,
        taux_remise=EXCLUDED.taux_remise,
        date_debut=EXCLUDED.date_debut,
        date_fin=EXCLUDED.date_fin,
        nuits_minimum=EXCLUDED.nuits_minimum,
        points_requis=EXCLUDED.points_requis,
        image=EXCLUDED.image,
        image_url=EXCLUDED.image_url;

  -- 15 comptes clients finaux et 15 fiches clients finaux.
  FOR i IN 1..15 LOOP
    INSERT INTO public.compte(email, mot_de_passe, email_verifie, statut)
    VALUES (
      'final.client' || i::text || '@maison-aurel.test',
      crypt('FinalClient2026!', gen_salt('bf', 10)),
      true,
      'actif'
    )
    ON CONFLICT(email) DO UPDATE
      SET email_verifie=EXCLUDED.email_verifie,
          statut=EXCLUDED.statut;

    SELECT id_compte INTO STRICT v_account
    FROM public.compte
    WHERE email='final.client' || i::text || '@maison-aurel.test';

    INSERT INTO public.client(
      id_compte,civilite,nom,prenom,email,telephone,pays,date_naissance,
      adresse,statut_compte
    )
    VALUES (
      v_account,
      CASE WHEN i % 2=0 THEN 'Mme' ELSE 'M.' END,
      'Aurel' || i::text,
      'Client' || i::text,
      'final.client' || i::text || '@maison-aurel.test',
      '+33 6 70 00 01 ' || lpad(i::text,2,'0'),
      'France',
      DATE '1980-01-01' + (i * 180),
      i::text || ' rue de Paris, 75004 Paris',
      'actif'
    )
    ON CONFLICT(email) DO UPDATE
      SET id_compte=EXCLUDED.id_compte,
          statut_compte='actif';
  END LOOP;

  -- 12 profils clients reels importes depuis les comptes @demo de l'ancienne base.
  FOR rec IN
    SELECT * FROM (VALUES
      ('camille.marchand@demo.maison-aurel.test','Mme','Marchand','Camille','+33 6 00 00 01 01','France'),
      ('noah.laurent@demo.maison-aurel.test','M.','Laurent','Noah','+33 6 12 00 02 02','France'),
      ('lina.bensalem@demo.maison-aurel.test','Mme','Bensalem','Lina','+32 470 00 03 03','Belgique'),
      ('adam.mercier@demo.maison-aurel.test','M.','Mercier','Adam','+41 79 000 04 04','Suisse'),
      ('ines.belkacem@demo.maison-aurel.test','Mme','Belkacem','Ines','+212 655 000 105','Maroc'),
      ('gabriel.petit@demo.maison-aurel.test','M.','Petit','Gabriel','+33 6 12 00 06 06','France'),
      ('sarah.moreau@demo.maison-aurel.test','Mme','Moreau','Sarah','+1 416 555 0107','Canada'),
      ('elias.roux@demo.maison-aurel.test','M.','Roux','Elias','+33 6 12 00 08 08','France'),
      ('lea.benali@demo.maison-aurel.test','Mme','Benali','Lea','+34 600 00 09 09','Espagne'),
      ('louis.garnier@demo.maison-aurel.test','M.','Garnier','Louis','+33 6 12 00 10 10','France'),
      ('maya.benjelloun@demo.maison-aurel.test','Mme','Benjelloun','Maya','+39 333 000 11 11','Italie'),
      ('hugo.martin@demo.maison-aurel.test','M.','Martin','Hugo','+33 6 12 00 12 12','France')
    ) AS t(email,civilite,nom,prenom,telephone,pays)
  LOOP
    INSERT INTO public.compte(email,mot_de_passe,email_verifie,statut)
    VALUES(rec.email,crypt('DemoClient2026!',gen_salt('bf',10)),true,'actif')
    ON CONFLICT(email) DO UPDATE
      SET email_verifie=EXCLUDED.email_verifie,statut=EXCLUDED.statut;

    SELECT id_compte INTO STRICT v_account
    FROM public.compte WHERE email=rec.email;

    INSERT INTO public.client(id_compte,civilite,nom,prenom,email,telephone,pays,statut_compte)
    VALUES(v_account,rec.civilite,rec.nom,rec.prenom,rec.email,rec.telephone,rec.pays,'actif')
    ON CONFLICT(email) DO UPDATE
      SET id_compte=EXCLUDED.id_compte,
          civilite=EXCLUDED.civilite,
          nom=EXCLUDED.nom,
          prenom=EXCLUDED.prenom,
          telephone=EXCLUDED.telephone,
          pays=EXCLUDED.pays,
          statut_compte='actif';
  END LOOP;

  -- 15 reservations finales, liees aux clients reels, avec un marqueur stable.
  FOR i IN 1..15 LOOP
    SELECT c.id_client INTO STRICT v_client
    FROM public.client c
    WHERE c.email='final.client' || i::text || '@maison-aurel.test';

    SELECT r.num_reservation INTO v_reservation
    FROM public.reservation r
    WHERE r.remarques='DONNEES_FINALES_20261222_' || i::text;

    IF v_reservation IS NULL THEN
      INSERT INTO public.reservation(
        id_client,id_categorie,num_chambre,id_employe,date_arrivee,date_depart,
        nb_adultes,nb_enfants,statut,montant_prevu,remarques,nb_chambres
      )
      VALUES (
        v_client,v_category,NULL,v_employee_reception,
        current_date + (i * 30),current_date + (i * 30) + 2,
        1,i % 2,'en_attente',0,
        'DONNEES_FINALES_20261222_' || i::text,1
      )
      RETURNING num_reservation INTO v_reservation;
    END IF;
  END LOOP;

  -- 15 options de confort liees aux clients finaux.
  FOR i IN 1..15 LOOP
    SELECT c.id_client INTO STRICT v_client
    FROM public.client c
    WHERE c.email='final.client' || i::text || '@maison-aurel.test';

    INSERT INTO public.client_option(
      id_client,code_option,id_categorie,valeur_texte,valeur_booleenne,actif
    )
    VALUES (
      v_client,
      'favori',
      v_category,
      NULL,
      NULL,
      true
    )
    ON CONFLICT DO NOTHING;
  END LOOP;

  -- 15 consommations de services uniquement sur les 15 premiers sejours existants
  -- ou sur ceux crees par les fixtures historiques.
  FOR rec IN
    SELECT s.num_sejour
    FROM public.sejour s
    WHERE s.date_checkout IS NULL
    ORDER BY s.num_sejour
    LIMIT 15
  LOOP
    INSERT INTO public.consommer(
      num_sejour,id_service,date_heure,quantite,prix_applique,statut,type_flux
    )
    SELECT rec.num_sejour,v_service,current_date::timestamp + time '19:00',
           1,NULL,'livree','consommation'
    WHERE NOT EXISTS (
      SELECT 1 FROM public.consommer c
      WHERE c.num_sejour=rec.num_sejour
        AND c.type_flux='consommation'
        AND c.date_heure::date=current_date
        AND c.id_service=v_service
    );
  END LOOP;

  -- 15 reclamations finales liees aux clients finaux.
  FOR i IN 1..15 LOOP
    SELECT c.id_client INTO STRICT v_client
    FROM public.client c
    WHERE c.email='final.client' || i::text || '@maison-aurel.test';

    INSERT INTO public.reclamation(
      id_client,type_concerne,message,statut,type_interaction,consentement
    )
    SELECT v_client,'service',
           'Demande finale de demonstration ' || i::text ||
           ' : confirmation des services reserves pour le sejour.',
           'ouverte','reclamation',true
    WHERE NOT EXISTS (
      SELECT 1 FROM public.reclamation r
      WHERE r.id_client=v_client
        AND r.message LIKE 'Demande finale de demonstration %'
    );
  END LOOP;

  -- 15 shifts finaux realistes pour les equipes reception/blanchisserie.
  FOR i IN 1..15 LOOP
    INSERT INTO public.planning_shift(
      id_employe,jour,heure_debut,heure_fin,poste,statut,absence
    )
    SELECT
      CASE i % 2 WHEN 0 THEN v_employee_reception ELSE v_employee_laundry END,
      DATE '2027-01-01' + i,
      CASE i % 2 WHEN 0 THEN TIME '07:00' ELSE TIME '09:00' END,
      CASE i % 2 WHEN 0 THEN TIME '15:00' ELSE TIME '17:00' END,
      CASE i % 2 WHEN 0 THEN 'reception' ELSE 'blanchisserie' END,
      'planifie',
      false
    WHERE NOT EXISTS (
      SELECT 1 FROM public.planning_shift p
      WHERE p.id_employe=CASE i % 2 WHEN 0 THEN v_employee_reception ELSE v_employee_laundry END
        AND p.jour=DATE '2027-01-01' + i
    );
  END LOOP;

END $$;

COMMIT;
