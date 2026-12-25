-- Jeu d'activité neutre MAISON AUREL.
-- 24 réservations démonstratives, sans fixtures Playwright ni données de validation technique.
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;

BEGIN;

DO $$
DECLARE
  v_hotel INTEGER;
  v_client INTEGER;
  v_category INTEGER;
  v_employee INTEGER;
  v_reservation INTEGER;
  i INTEGER;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;
  SELECT id_categorie INTO STRICT v_category
  FROM public.categorie_chambre
  WHERE id_hotel=v_hotel
  ORDER BY id_categorie LIMIT 1;
  SELECT e.id_employe INTO v_employee
  FROM public.employe e JOIN public.role r USING(id_role)
  WHERE r.code_role='reservation'
  ORDER BY e.id_employe LIMIT 1;

  INSERT INTO public.compte(email,mot_de_passe,email_verifie,statut)
  VALUES(
    'demo.activity@maison-aurel.test',
    crypt('Activity2026!',gen_salt('bf',12)),
    true,'actif'
  )
  ON CONFLICT(email) DO UPDATE
    SET mot_de_passe=EXCLUDED.mot_de_passe,email_verifie=true,statut='actif';

  SELECT id_compte INTO STRICT v_reservation
  FROM public.compte WHERE email='demo.activity@maison-aurel.test';

  INSERT INTO public.client(id_compte,civilite,nom,prenom,email,telephone,pays,statut_compte)
  SELECT v_reservation,'Mme','Martin','Alice','demo.activity@maison-aurel.test',
         '+33 6 70 00 01 01','France','actif'
  WHERE NOT EXISTS (
    SELECT 1 FROM public.client WHERE email='demo.activity@maison-aurel.test'
  );

  SELECT id_client INTO STRICT v_client
  FROM public.client WHERE email='demo.activity@maison-aurel.test';

  FOR i IN 1..24 LOOP
    IF NOT EXISTS (
      SELECT 1 FROM public.reservation
      WHERE id_client=v_client AND remarques='DEMO_ACTIVITY|'||i::text
    ) THEN
      INSERT INTO public.reservation(
        id_client,id_categorie,id_employe,date_arrivee,date_depart,
        nb_adultes,nb_enfants,statut,montant_prevu,remarques
      )
      VALUES(
        v_client,v_category,v_employee,
        current_date+(i*7),current_date+(i*7)+2,
        1,0,
        'en_attente',
        0,'DEMO_ACTIVITY|'||i::text
      );
    END IF;
  END LOOP;
END $$;

COMMIT;
