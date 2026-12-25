-- Add realistic named demo employees and clients to a restored validation copy.
-- Password hashes are generated at runtime from AUREL_VALIDATION_DEMO_PASSWORD.
-- This script deliberately refuses any database outside maison_aurel_validation_*.
\set ON_ERROR_STOP on
\getenv validation_demo_password AUREL_VALIDATION_DEMO_PASSWORD
\if :{?validation_demo_password}
\else
\echo 'AUREL_VALIDATION_DEMO_PASSWORD is required.'
\quit 3
\endif
SELECT (length(:'validation_demo_password') >= 12 AND :'validation_demo_password' ~ '[0-9]')
       AS validation_password_valid
\gset
\if :validation_password_valid
\else
\echo 'Validation demo password must be at least 12 characters and contain a digit.'
\quit 3
\endif

BEGIN;

DO $$
BEGIN
  IF current_database() !~ '^maison_aurel_validation_' THEN
    RAISE EXCEPTION 'Refusing demo-user seed outside maison_aurel_validation_*';
  END IF;
  IF to_regclass('public.role_permission') IS NULL
     OR to_regclass('public.planning_shift') IS NULL THEN
    RAISE EXCEPTION 'Apply the validation-only proposal migration before this seed';
  END IF;
END $$;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

CREATE TEMP TABLE demo_staff_seed (
  code_role VARCHAR(20) NOT NULL,
  email VARCHAR(120) PRIMARY KEY,
  password_hash VARCHAR(100) NOT NULL,
  prenom VARCHAR(60) NOT NULL,
  nom VARCHAR(60) NOT NULL,
  telephone VARCHAR(20) NOT NULL,
  anciennete_jours INTEGER NOT NULL,
  poste VARCHAR(80) NOT NULL,
  heure_debut TIME NOT NULL,
  heure_fin TIME NOT NULL
) ON COMMIT DROP;

INSERT INTO demo_staff_seed VALUES
  ('admin','youssef.haddad@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Youssef','Haddad','+212 655 000 101',820,'Administration des systèmes','08:00','16:00'),
  ('admin','salma.cherkaoui@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Salma','Cherkaoui','+212 655 000 102',615,'Support informatique','09:00','17:00'),
  ('dg','samir.benjelloun@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Samir','Benjelloun','+212 655 000 103',1460,'Direction générale','09:00','17:00'),
  ('dg','leila.mansouri@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Leila','Mansouri','+212 655 000 104',940,'Coordination de direction','10:00','18:00'),
  ('operations','omar.alaoui@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Omar','Alaoui','+212 655 000 105',1120,'Supervision des opérations','07:00','15:00'),
  ('operations','ines.chraibi@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Ines','Chraibi','+212 655 000 106',530,'Coordination des services','11:00','19:00'),
  ('reception','amina.zahraoui@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Amina','Zahraoui','+212 655 000 107',700,'Accueil et check-in','07:00','15:00'),
  ('reception','mehdi.benkirane@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Mehdi','Benkirane','+212 655 000 108',410,'Accueil et check-out','15:00','23:00'),
  ('reservation','yasmine.amrani@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Yasmine','Amrani','+212 655 000 109',690,'Conseil et réservations','08:00','16:00'),
  ('reservation','bilal.rami@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Bilal','Rami','+212 655 000 110',330,'Gestion des réservations','12:00','20:00'),
  ('housekeeping','sofia.haddad@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Sofia','Haddad','+212 655 000 111',760,'Inspection des chambres','08:00','16:00'),
  ('housekeeping','aicha.elidrissi@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Aicha','El Idrissi','+212 655 000 112',385,'Préparation des chambres','09:00','17:00'),
  ('laundry','karim.saidi@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Karim','Saidi','+212 655 000 113',840,'Traitement du linge','06:00','14:00'),
  ('laundry','salma.elhachimi@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Salma','El Hachimi','+212 655 000 114',460,'Finition et repassage','14:00','22:00'),
  ('fnb','lina.moreau@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Lina','Moreau','+212 655 000 115',990,'Service petit-déjeuner','06:30','14:30'),
  ('fnb','julien.bernard@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Julien','Bernard','+212 655 000 116',570,'Restaurant et room service','14:00','22:00'),
  ('finance','amine.tazi@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Amine','Tazi','+212 655 000 117',1060,'Comptabilité et facturation','08:00','16:00'),
  ('finance','clara.martin@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Clara','Martin','+212 655 000 118',440,'Suivi des règlements','10:00','18:00');

CREATE TEMP TABLE demo_client_seed (
  old_email VARCHAR(120) NOT NULL,
  email VARCHAR(120) PRIMARY KEY,
  password_hash VARCHAR(100) NOT NULL,
  prenom VARCHAR(60) NOT NULL,
  nom VARCHAR(60) NOT NULL,
  civilite VARCHAR(5) NOT NULL,
  telephone VARCHAR(20) NOT NULL,
  pays VARCHAR(60) NOT NULL
) ON COMMIT DROP;

INSERT INTO demo_client_seed VALUES
  ('demo.client02@maison-aurel.test','noah.laurent@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Noah','Laurent','M.','+33 6 12 00 02 02','France'),
  ('demo.client03@maison-aurel.test','lina.bensalem@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Lina','Bensalem','Mme','+32 470 00 03 03','Belgique'),
  ('demo.client04@maison-aurel.test','adam.mercier@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Adam','Mercier','M.','+41 79 000 04 04','Suisse'),
  ('demo.client05@maison-aurel.test','ines.belkacem@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Ines','Belkacem','Mme','+212 655 000 105','Maroc'),
  ('demo.client06@maison-aurel.test','gabriel.petit@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Gabriel','Petit','M.','+33 6 12 00 06 06','France'),
  ('demo.client07@maison-aurel.test','sarah.moreau@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Sarah','Moreau','Mme','+1 416 555 0107','Canada'),
  ('demo.client08@maison-aurel.test','elias.roux@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Elias','Roux','M.','+33 6 12 00 08 08','France'),
  ('demo.client09@maison-aurel.test','lea.benali@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Lea','Benali','Mme','+34 600 00 09 09','Espagne'),
  ('demo.client10@maison-aurel.test','louis.garnier@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Louis','Garnier','M.','+33 6 12 00 10 10','France'),
  ('demo.client11@maison-aurel.test','maya.benjelloun@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Maya','Benjelloun','Mme','+39 333 000 11 11','Italie'),
  ('demo.client12@maison-aurel.test','hugo.martin@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)),'Hugo','Martin','M.','+33 6 12 00 12 12','France');

DO $$
DECLARE
  changed INTEGER;
BEGIN
  IF (SELECT count(*) FROM role_permission WHERE actif) < 30 THEN
    RAISE EXCEPTION 'Role permissions are not seeded; refusing to create demo users';
  END IF;
  IF (SELECT count(*) FROM demo_staff_seed s JOIN role r USING (code_role)) <> 18 THEN
    RAISE EXCEPTION 'Expected 18 additional demo employees for the nine configured roles';
  END IF;
  IF (SELECT count(*) FROM demo_client_seed d JOIN client c ON c.email=d.old_email) <> 11
     AND (SELECT count(*) FROM demo_client_seed d JOIN client c ON c.email=d.email) <> 11 THEN
    RAISE EXCEPTION 'Expected the eleven remaining seeded demo client profiles';
  END IF;

  INSERT INTO compte (email,mot_de_passe,email_verifie,statut)
  SELECT email,password_hash,TRUE,'actif' FROM demo_staff_seed
  ON CONFLICT (email) DO UPDATE
    SET mot_de_passe=EXCLUDED.mot_de_passe,email_verifie=TRUE,statut='actif';

  INSERT INTO employe
    (id_compte,id_role,id_hotel,nom,prenom,telephone,date_embauche)
  SELECT c.id_compte,r.id_role,h.id_hotel,s.nom,s.prenom,s.telephone,
         CURRENT_DATE-s.anciennete_jours
  FROM demo_staff_seed s
  JOIN compte c USING (email)
  JOIN role r USING (code_role)
  CROSS JOIN LATERAL (
    SELECT id_hotel FROM hotel ORDER BY id_hotel LIMIT 1
  ) h
  ON CONFLICT (id_compte) DO UPDATE
    SET id_role=EXCLUDED.id_role,id_hotel=EXCLUDED.id_hotel,
        nom=EXCLUDED.nom,prenom=EXCLUDED.prenom,
        telephone=EXCLUDED.telephone,date_embauche=EXCLUDED.date_embauche;

  UPDATE compte c
  SET email=d.email,mot_de_passe=d.password_hash,email_verifie=TRUE,statut='actif'
  FROM client cl,demo_client_seed d
  WHERE c.id_compte=cl.id_compte
    AND (cl.email=d.old_email OR cl.email=d.email);
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 11 THEN
    RAISE EXCEPTION 'Expected to update 11 demo client accounts, updated %',changed;
  END IF;

  UPDATE client cl
  SET email=d.email,prenom=d.prenom,nom=d.nom,civilite=d.civilite,
      telephone=d.telephone,pays=d.pays
  FROM demo_client_seed d
  WHERE cl.email=d.old_email OR cl.email=d.email;
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 11 THEN
    RAISE EXCEPTION 'Expected to update 11 demo client profiles, updated %',changed;
  END IF;

  INSERT INTO planning_shift
    (id_employe,jour,heure_debut,heure_fin,poste,absence)
  SELECT e.id_employe,CURRENT_DATE+2,s.heure_debut,s.heure_fin,s.poste,FALSE
  FROM demo_staff_seed s
  JOIN compte c USING (email)
  JOIN employe e USING (id_compte)
  WHERE NOT EXISTS (
    SELECT 1 FROM planning_shift p
    WHERE p.id_employe=e.id_employe
      AND p.jour=CURRENT_DATE+2
      AND p.heure_debut=s.heure_debut
  );
END $$;

COMMIT;
