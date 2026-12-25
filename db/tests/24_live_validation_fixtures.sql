-- Fixtures de test live uniquement.
-- Ne pas inclure dans db/23_seed_final_project_data.sql.

BEGIN;

DO $$
DECLARE
  v_hotel INTEGER;
  v_category INTEGER;
  v_employee INTEGER;
  v_client INTEGER;
  v_room INTEGER;
  v_reservation INTEGER;
  v_stay INTEGER;
  v_amount NUMERIC(10,2);
BEGIN
  SELECT id_hotel INTO STRICT v_hotel FROM public.hotel ORDER BY id_hotel LIMIT 1;
  SELECT id_categorie INTO STRICT v_category
  FROM public.categorie_chambre
  WHERE id_hotel=v_hotel AND libelle='Chambre Classique';
  SELECT e.id_employe INTO STRICT v_employee
  FROM public.employe e JOIN public.role r USING(id_role)
  WHERE r.code_role='reception' ORDER BY e.id_employe LIMIT 1;
  SELECT c.id_client INTO STRICT v_client
  FROM public.client c
  WHERE c.email='demo.client@maison-aurel.test';

  -- Séjour clôturé « Séjour de validation ».
  SELECT r.num_reservation INTO v_reservation
  FROM public.reservation r
  WHERE r.id_client=v_client AND r.remarques='Séjour de validation';
  IF v_reservation IS NULL THEN
    INSERT INTO public.reservation(
      id_client,id_categorie,num_chambre,id_employe,date_arrivee,date_depart,
      nb_adultes,nb_enfants,statut,montant_prevu,remarques,nb_chambres
    )
    VALUES(v_client,v_category,NULL,v_employee,current_date-30,current_date-28,
           2,0,'en_attente',0,'Séjour de validation',1)
    RETURNING num_reservation INTO v_reservation;

    SELECT montant_prevu INTO STRICT v_amount
    FROM public.reservation WHERE num_reservation=v_reservation;
    INSERT INTO public.paiement(
      num_reservation,id_employe,date_paiement,montant,type_paiement,mode_paiement
    )
    VALUES(v_reservation,v_employee,(current_date-30)::timestamp+time '10:00',
           round(v_amount*0.30,2),'acompte','virement');

    SELECT num_chambre INTO STRICT v_room
    FROM public.chambre
    WHERE id_categorie=v_category AND etat='prete'
    ORDER BY num_chambre LIMIT 1;
    UPDATE public.reservation
    SET num_chambre=v_room,statut='confirmee'
    WHERE num_reservation=v_reservation;

    INSERT INTO public.sejour(
      num_reservation,id_employe_arrivee,
      date_checkin
    )
    VALUES(v_reservation,v_employee,
           (current_date-30)::timestamp+time '15:00')
    RETURNING num_sejour INTO v_stay;

    SELECT reste_a_payer INTO v_amount
    FROM public.v_reste_a_payer
    WHERE num_sejour=v_stay;
    IF v_amount>0 THEN
      INSERT INTO public.paiement(
        num_reservation,id_employe,date_paiement,montant,type_paiement,mode_paiement
      )
      VALUES(v_reservation,v_employee,(current_date-28)::timestamp+time '10:00',
             v_amount,'solde','virement');
    END IF;

    UPDATE public.sejour
    SET date_checkout=(current_date-28)::timestamp+time '11:00',
        id_employe_depart=v_employee
    WHERE num_sejour=v_stay;

    INSERT INTO public.avis(num_sejour,note,commentaire,date_avis)
    VALUES(v_stay,5,'Séjour de validation complet et satisfaisant.',current_date-27)
    ON CONFLICT(num_sejour) DO NOTHING;
    PERFORM public.f_generer_facture(v_stay);
  END IF;

  -- Séjour actif pour le formulaire de blanchisserie live.
  SELECT r.num_reservation INTO v_reservation
  FROM public.reservation r
  WHERE r.id_client=v_client AND r.remarques='Séjour actif de validation';
  IF v_reservation IS NULL THEN
    INSERT INTO public.reservation(
      id_client,id_categorie,num_chambre,id_employe,date_arrivee,date_depart,
      nb_adultes,nb_enfants,statut,montant_prevu,remarques,nb_chambres
    )
    VALUES(v_client,v_category,NULL,v_employee,current_date-1,current_date+2,
           2,0,'en_attente',0,'Séjour actif de validation',1)
    RETURNING num_reservation INTO v_reservation;

    SELECT montant_prevu INTO STRICT v_amount
    FROM public.reservation WHERE num_reservation=v_reservation;
    INSERT INTO public.paiement(
      num_reservation,id_employe,date_paiement,montant,type_paiement,mode_paiement
    )
    VALUES(v_reservation,v_employee,(current_date-1)::timestamp+time '10:00',
           round(v_amount*0.30,2),'acompte','virement');

    SELECT num_chambre INTO STRICT v_room
    FROM public.chambre
    WHERE id_categorie=v_category AND etat='prete'
    ORDER BY num_chambre LIMIT 1;
    UPDATE public.reservation
    SET num_chambre=v_room,statut='confirmee'
    WHERE num_reservation=v_reservation;

    INSERT INTO public.sejour(
      num_reservation,id_employe_arrivee,date_checkin
    )
    VALUES(v_reservation,v_employee,(current_date-1)::timestamp+time '15:00');
  END IF;

  INSERT INTO public.reclamation(
    id_client,type_concerne,message,statut,type_interaction,consentement
  )
  SELECT v_client,'chambre','demande d''information sur le séjour',
         'ouverte','reclamation',true
  WHERE NOT EXISTS (
    SELECT 1 FROM public.reclamation r
    WHERE r.id_client=v_client
      AND r.message='demande d''information sur le séjour'
  );
END $$;

COMMIT;
