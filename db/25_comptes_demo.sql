-- Comptes de demonstration locaux: un compte par client et employe.
-- Rejouable; les mots de passe sont remises a leurs valeurs de demonstration.
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

BEGIN;

DO $$
DECLARE
  rec RECORD;
  v_id_compte INTEGER;
  v_id_role INTEGER;
  v_id_hotel INTEGER;
  v_id_employe INTEGER;
BEGIN
  SELECT id_hotel INTO STRICT v_id_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;

  -- Clients de demonstration, noms distincts.
  FOR rec IN
    SELECT * FROM (VALUES
      ('demo.client1@maison-aurel.test','M.','Dupont','Lucas','Test1234!'),
      ('demo.client2@maison-aurel.test','Mme','Bernard','Emma','Test1234!'),
      ('demo.client3@maison-aurel.test','M.','Martin','Hugo','Test1234!'),
      ('demo.client4@maison-aurel.test','Mme','Petit','Lina','Test1234!'),
      ('demo.client5@maison-aurel.test','M.','Robert','Noah','Test1234!')
    ) AS t(email,civilite,nom,prenom,pass)
  LOOP
    INSERT INTO public.compte(email,mot_de_passe,email_verifie,statut)
    VALUES(rec.email,crypt(rec.pass,gen_salt('bf',12)),true,'actif')
    ON CONFLICT(email) DO UPDATE
      SET mot_de_passe=crypt(rec.pass,gen_salt('bf',12)),
          email_verifie=true,statut='actif';
    SELECT id_compte INTO STRICT v_id_compte
    FROM public.compte WHERE email=rec.email;
    INSERT INTO public.client(id_compte,civilite,nom,prenom,email,telephone,pays,statut_compte)
    VALUES(v_id_compte,rec.civilite,rec.nom,rec.prenom,rec.email,'+33 6 70 00 10 10','France','actif')
    ON CONFLICT(email) DO UPDATE
      SET id_compte=EXCLUDED.id_compte,civilite=EXCLUDED.civilite,
          nom=EXCLUDED.nom,prenom=EXCLUDED.prenom,telephone=EXCLUDED.telephone,
          pays=EXCLUDED.pays,statut_compte='actif';
  END LOOP;

  -- Employes de demonstration, un role et un compte par personne.
  FOR rec IN
    SELECT * FROM (VALUES
      ('demo.admin@maison-aurel.test','Test1234!','admin','Alaoui','Amine'),
      ('demo.reservation@maison-aurel.test','Test1234!','reservation','Lahlou','Hiba'),
      ('demo.reception@maison-aurel.test','Test1234!','reception','Cherkaoui','Youssef'),
      ('demo.housekeeping@maison-aurel.test','Test1234!','housekeeping','Idrissi','Salma'),
      ('demo.blanchisserie@maison-aurel.test','Test1234!','laundry','Tazi','Karim'),
      ('demo.services@maison-aurel.test','Test1234!','fnb','Fassi','Nadia'),
      ('demo.finance@maison-aurel.test','Test1234!','finance','Berrada','Omar'),
      ('demo.direction@maison-aurel.test','Test1234!','dg','Bennani','Sara'),
      ('demo.operations@maison-aurel.test','Test1234!','operations','Rahali','Mouna')
    ) AS t(email,pass,code_role,nom,prenom)
  LOOP
    SELECT id_role INTO STRICT v_id_role
    FROM public.role WHERE code_role=rec.code_role;
    INSERT INTO public.compte(email,mot_de_passe,email_verifie,statut)
    VALUES(rec.email,crypt(rec.pass,gen_salt('bf',12)),true,'actif')
    ON CONFLICT(email) DO UPDATE
      SET mot_de_passe=crypt(rec.pass,gen_salt('bf',12)),
          email_verifie=true,statut='actif';
    SELECT id_compte INTO STRICT v_id_compte
    FROM public.compte WHERE email=rec.email;
    SELECT id_employe INTO v_id_employe
    FROM public.employe WHERE id_compte=v_id_compte LIMIT 1;
    IF v_id_employe IS NULL THEN
      INSERT INTO public.employe(id_compte,id_role,id_hotel,nom,prenom,telephone,date_embauche)
      VALUES(v_id_compte,v_id_role,v_id_hotel,rec.nom,rec.prenom,'+33 1 99 00 00 00',current_date)
      RETURNING id_employe INTO v_id_employe;
    ELSE
      UPDATE public.employe
      SET id_role=v_id_role,id_hotel=v_id_hotel,nom=rec.nom,prenom=rec.prenom
      WHERE id_employe=v_id_employe;
    END IF;
    INSERT INTO public.employe_compte(id_employe,id_compte,principal)
    VALUES(v_id_employe,v_id_compte,true)
    ON CONFLICT(id_employe,id_compte) DO UPDATE SET principal=true;
  END LOOP;
END $$;

COMMIT;
