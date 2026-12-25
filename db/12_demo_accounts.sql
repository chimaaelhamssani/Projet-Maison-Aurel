-- =============================================================================
-- MAISON AUREL — Comptes de démonstration (LOCAL / VALIDATION UNIQUEMENT)
-- Fichier : db/12_demo_accounts.sql
-- ATTENTION : À supprimer ou changer tous les mots de passe avant mise en prod !
-- Script idempotent : crée les comptes ou réinitialise leur mot de passe (BCrypt).
-- =============================================================================
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

BEGIN;

DO $$
DECLARE
  v_hotel INTEGER;
  v_id_compte INTEGER;
  v_id_employe INTEGER;
  v_id_role INTEGER;
  rec RECORD;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;

  -- 1) Compte client de démonstration (§3 bis)
  INSERT INTO public.compte(email, mot_de_passe, email_verifie, statut)
  VALUES ('demo.client@maison-aurel.test', crypt('Test1234!', gen_salt('bf', 12)), true, 'actif')
  ON CONFLICT (email) DO UPDATE
    SET mot_de_passe = crypt('Test1234!', gen_salt('bf', 12)),
        email_verifie = true,
        statut = 'actif'
  RETURNING id_compte INTO v_id_compte;

  INSERT INTO public.client(id_compte, civilite, nom, prenom, email, telephone, pays, date_naissance, adresse, statut_compte)
  VALUES (v_id_compte, 'M.', 'Alaoui', 'Amine', 'demo.client@maison-aurel.test', '+212600000001', 'Maroc', '1990-05-15', '12 Avenue Mohammed V, Casablanca', 'actif')
  ON CONFLICT (email) DO UPDATE
    SET id_compte = EXCLUDED.id_compte,
        statut_compte = 'actif';

  -- 2) 8 comptes employés de démonstration (§3 bis)
  FOR rec IN
    SELECT * FROM (VALUES
      ('demo.reservation@maison-aurel.test',   'Test1234!', 'reservation',  'Lahlou',    'Hiba',    '+212600000107'),
      ('demo.reception@maison-aurel.test',     'Test1234!', 'reception',    'Cherkaoui', 'Youssef', '+212600000102'),
      ('demo.housekeeping@maison-aurel.test',  'Test1234!', 'housekeeping', 'Idrissi',   'Salma',   '+212600000103'),
      ('demo.blanchisserie@maison-aurel.test', 'Test1234!', 'laundry',      'Tazi',       'Karim',   '+212600000104'),
      ('demo.services@maison-aurel.test',      'Test1234!', 'fnb',          'Fassi',     'Nadia',   '+212600000105'),
      ('demo.finance@maison-aurel.test',      'Test1234!', 'finance',      'Berrada',    'Omar',    '+212600000106'),
      ('demo.direction@maison-aurel.test',     'Test1234!', 'dg',            'Bennani',   'Sara',    '+212600000101'),
      ('demo.operations@maison-aurel.test',    'Test1234!', 'operations',  'Rahali',    'Mouna',   '+212600000108'),
      ('demo.admin@maison-aurel.test',         'Test1234!', 'admin',         'Alaoui',    'Amine',   '+212600000100')
    ) AS t(email, pass, code_role, nom, prenom, tel)
  LOOP
    SELECT id_role INTO STRICT v_id_role FROM public.role WHERE code_role = rec.code_role;

    INSERT INTO public.compte(email, mot_de_passe, email_verifie, statut)
    VALUES (rec.email, crypt(rec.pass, gen_salt('bf', 12)), true, 'actif')
    ON CONFLICT (email) DO UPDATE
      SET mot_de_passe = crypt(rec.pass, gen_salt('bf', 12)),
          email_verifie = true,
          statut = 'actif'
    RETURNING id_compte INTO v_id_compte;

    SELECT id_employe INTO v_id_employe
    FROM public.employe_compte
    WHERE id_compte = v_id_compte
    LIMIT 1;

    IF v_id_employe IS NULL THEN
      SELECT id_employe INTO v_id_employe
      FROM public.employe
      WHERE id_compte = v_id_compte
      LIMIT 1;
    END IF;

    IF v_id_employe IS NULL THEN
      INSERT INTO public.employe(id_compte, id_role, id_hotel, nom, prenom, telephone, date_embauche)
      VALUES (v_id_compte, v_id_role, v_hotel, rec.nom, rec.prenom, rec.tel, current_date - 180)
      RETURNING id_employe INTO v_id_employe;
    ELSE
      UPDATE public.employe
      SET id_role = v_id_role, id_hotel = v_hotel, nom = rec.nom, prenom = rec.prenom, telephone = rec.tel
      WHERE id_employe = v_id_employe;
    END IF;

    INSERT INTO public.employe_compte(id_employe, id_compte, principal)
    VALUES (v_id_employe, v_id_compte, true)
    ON CONFLICT (id_employe, id_compte) DO UPDATE SET principal = true;
  END LOOP;
END $$;

COMMIT;
