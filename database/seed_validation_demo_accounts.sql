-- Validation database only. Hashes are generated from AUREL_VALIDATION_DEMO_PASSWORD.
-- Run with psql against the local validation copy; never run on the active database.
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
    RAISE EXCEPTION 'Refusing demo-account seed outside maison_aurel_validation_*';
  END IF;
END $$;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

CREATE TEMP TABLE demo_account_seed (
  code_role VARCHAR(20) PRIMARY KEY,
  email VARCHAR(120) NOT NULL UNIQUE,
  password_hash VARCHAR(100) NOT NULL,
  prenom VARCHAR(60) NOT NULL,
  nom VARCHAR(60) NOT NULL
) ON COMMIT DROP;

INSERT INTO demo_account_seed VALUES
  ('admin',        'karim.idrissi@demo.maison-aurel.test',   crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Karim',  'Idrissi'),
  ('dg',           'helene.dubois@demo.maison-aurel.test',   crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Helene', 'Dubois'),
  ('operations',   'nadia.amrani@demo.maison-aurel.test',    crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Nadia',  'Amrani'),
  ('reception',    'lucas.petit@demo.maison-aurel.test',     crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Lucas',  'Petit'),
  ('reservation',  'sara.elfassi@demo.maison-aurel.test',    crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Sara',   'El Fassi'),
  ('housekeeping', 'maria.garcia@demo.maison-aurel.test',    crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Maria',  'Garcia'),
  ('laundry',      'rachid.benali@demo.maison-aurel.test',   crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Rachid', 'Benali'),
  ('fnb',          'thomas.leroy@demo.maison-aurel.test',    crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Thomas', 'Leroy'),
  ('finance',      'hind.ziani@demo.maison-aurel.test',      crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Hind',   'Ziani'),
  ('client',       'camille.marchand@demo.maison-aurel.test',crypt(:'validation_demo_password', gen_salt('bf', 12)), 'Camille','Marchand');

DO $$
DECLARE
  changed INTEGER;
BEGIN
  IF (SELECT COUNT(*) FROM role r JOIN demo_account_seed d USING (code_role)
      WHERE d.code_role <> 'client') <> 9 THEN
    RAISE EXCEPTION 'Expected all nine configured employee roles';
  END IF;
  IF (SELECT COUNT(*) FROM employe e JOIN role r USING (id_role)
      JOIN demo_account_seed d USING (code_role)
      WHERE d.code_role <> 'client') <> 9 THEN
    RAISE EXCEPTION 'Expected one seeded employee for each configured employee role';
  END IF;
  IF (SELECT COUNT(*) FROM client WHERE email IN (
      'demo.client01@maison-aurel.test',
      'camille.marchand@demo.maison-aurel.test')) <> 1 THEN
    RAISE EXCEPTION 'Expected the existing validation demo client';
  END IF;

  UPDATE compte c
  SET email=d.email, mot_de_passe=d.password_hash,
      email_verifie=TRUE, statut='actif'
  FROM employe e
  JOIN role r USING (id_role)
  JOIN demo_account_seed d USING (code_role)
  WHERE d.code_role <> 'client'
    AND c.id_compte=e.id_compte;
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 9 THEN
    RAISE EXCEPTION 'Expected to update 9 employee accounts, updated %', changed;
  END IF;

  UPDATE compte c
  SET email=d.email, mot_de_passe=d.password_hash,
      email_verifie=TRUE, statut='actif'
  FROM client cl
  JOIN demo_account_seed d ON d.code_role='client'
  WHERE c.id_compte=cl.id_compte
    AND cl.email IN ('demo.client01@maison-aurel.test', d.email);
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 1 THEN
    RAISE EXCEPTION 'Expected to update the validation demo client account, updated %', changed;
  END IF;

  UPDATE client cl
  SET email=d.email, prenom=d.prenom, nom=d.nom,
      civilite='Mme', telephone='+33 6 00 00 01 01', pays='France'
  FROM demo_account_seed d
  WHERE d.code_role='client'
    AND cl.id_compte IS NOT NULL
    AND cl.email IN ('demo.client01@maison-aurel.test', d.email);
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 1 THEN
    RAISE EXCEPTION 'Expected to update the validation demo client profile, updated %', changed;
  END IF;
END $$;

COMMIT;
