-- Offres de fidelite et historique paye des comptes de demonstration.
-- Les points sont calcules par v_fidelite_client depuis les factures emises.
BEGIN;

DO $$
DECLARE
  v_hotel integer;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;

  INSERT INTO public.offre(
    id_hotel,code_offre,titre,description,taux_remise,date_debut,date_fin,
    image,nuits_minimum,points_requis,image_url
  ) VALUES
    (v_hotel,'FIDELITE_500','Une attention au bar','Une attention offerte au bar de la maison, dès 500 points Reward.',0,
      DATE '2026-01-01',DATE '2027-12-31','images/v3/rest-cocktail.jpg',1,500,'/images/v3/rest-cocktail.jpg'),
    (v_hotel,'FIDELITE_1200','Parenthèse au spa','Un avantage sur un soin du spa, dès 1 200 points Reward.',8,
      DATE '2026-01-01',DATE '2027-12-31','images/v3/spa-pool.jpg',1,1200,'/images/v3/spa-pool.jpg'),
    (v_hotel,'FIDELITE_2500','Séjour prolongé','Une remise sur votre prochain séjour, dès 2 500 points Reward.',12,
      DATE '2026-01-01',DATE '2027-12-31','images/room-aurel.jpg',2,2500,'/images/room-aurel.jpg'),
    (v_hotel,'FIDELITE_4000','Privilège Suite','Un avantage dédié aux suites, dès 4 000 points Reward.',15,
      DATE '2026-01-01',DATE '2027-12-31','images/room-prestige.jpg',2,4000,'/images/room-prestige.jpg')
  ON CONFLICT (code_offre) DO UPDATE SET
    id_hotel=EXCLUDED.id_hotel,titre=EXCLUDED.titre,description=EXCLUDED.description,
    taux_remise=EXCLUDED.taux_remise,date_debut=EXCLUDED.date_debut,date_fin=EXCLUDED.date_fin,
    image=EXCLUDED.image,nuits_minimum=EXCLUDED.nuits_minimum,
    points_requis=EXCLUDED.points_requis,image_url=EXCLUDED.image_url;
END $$;

DO $$
DECLARE
  rec record;
  v_client integer;
  v_hotel integer;
  v_reception integer;
  v_category integer;
  v_room integer;
  v_reservation integer;
  v_stay integer;
  v_amount numeric(10,2);
  v_balance numeric(10,2);
  v_start date;
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;
  SELECT e.id_employe INTO STRICT v_reception
  FROM public.employe e
  JOIN public.role r USING (id_role)
  JOIN public.employe_compte ec ON ec.id_employe=e.id_employe
  JOIN public.compte a ON a.id_compte=ec.id_compte
  WHERE r.code_role='reception' AND a.statut='actif'
  ORDER BY e.id_employe LIMIT 1;

  FOR rec IN
    SELECT * FROM (VALUES
      ('demo.client1@maison-aurel.test','Chambre Classique',3,1),
      ('demo.client2@maison-aurel.test','Chambre Supérieure',3,2),
      ('demo.client3@maison-aurel.test','Chambre Deluxe',3,3),
      ('demo.client4@maison-aurel.test','Suite Junior',4,4),
      ('demo.client5@maison-aurel.test','Suite Aurel',3,5)
    ) AS t(email,category,nights,sequence)
  LOOP
    SELECT id_client INTO STRICT v_client FROM public.client WHERE email=rec.email;
    PERFORM set_config('aurel.id_compte',
      (SELECT id_compte::text FROM public.client WHERE id_client=v_client),true);

    IF EXISTS (
      SELECT 1 FROM public.reservation
      WHERE remarques='LOYALTY_DEMO_20261223_' || rec.sequence::text
    ) THEN
      CONTINUE;
    END IF;

    SELECT id_categorie INTO STRICT v_category
    FROM public.categorie_chambre
    WHERE id_hotel=v_hotel AND libelle=rec.category
    ORDER BY id_categorie LIMIT 1;
    v_start := current_date - 100 - (rec.sequence * 15);

    INSERT INTO public.reservation(
      id_client,id_categorie,date_arrivee,date_depart,nb_adultes,nb_enfants,
      statut,remarques,nb_chambres
    ) VALUES (
      v_client,v_category,v_start,v_start+rec.nights,1,0,
      'en_attente','LOYALTY_DEMO_20261223_' || rec.sequence::text,1
    ) RETURNING num_reservation INTO v_reservation;

    SELECT montant_prevu INTO STRICT v_amount
    FROM public.reservation WHERE num_reservation=v_reservation;
    INSERT INTO public.paiement(
      num_reservation,id_employe,date_paiement,montant,type_paiement,mode_paiement
    ) VALUES (
      v_reservation,v_reception,(v_start::timestamp + time '10:00'),
      round(v_amount*0.30,2),'acompte','virement'
    );

    SELECT num_chambre INTO STRICT v_room
    FROM public.chambre
    WHERE id_categorie=v_category AND etat='prete'
    ORDER BY num_chambre LIMIT 1;
    UPDATE public.reservation SET num_chambre=v_room
    WHERE num_reservation=v_reservation;

    INSERT INTO public.sejour(num_reservation,id_employe_arrivee,date_checkin)
    VALUES(v_reservation,v_reception,v_start::timestamp + time '15:00')
    RETURNING num_sejour INTO v_stay;

    SELECT reste_a_payer INTO v_balance
    FROM public.v_reste_a_payer WHERE num_sejour=v_stay;
    IF coalesce(v_balance,0)>0 THEN
      INSERT INTO public.paiement(
        num_reservation,id_employe,date_paiement,montant,type_paiement,mode_paiement
      ) VALUES (
        v_reservation,v_reception,((v_start+rec.nights)::timestamp + time '10:00'),
        v_balance,'solde','virement'
      );
    END IF;

    UPDATE public.sejour
    SET date_checkout=(v_start+rec.nights)::timestamp + time '11:00',
        id_employe_depart=v_reception
    WHERE num_sejour=v_stay;
    PERFORM public.f_generer_facture(v_stay);
  END LOOP;
END $$;

COMMIT;
