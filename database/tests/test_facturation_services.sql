\set ON_ERROR_STOP on

BEGIN;

DO $$
DECLARE
  v_client INTEGER;
  v_employe INTEGER;
  v_compte INTEGER;
  v_chambre INTEGER;
  v_categorie INTEGER;
  v_service INTEGER;
  v_arrivee DATE;
  v_depart DATE;
  v_reservation INTEGER;
  v_reservation_conflit INTEGER;
  v_sejour INTEGER;
  v_acompte NUMERIC(10,2);
  v_acompte_conflit NUMERIC(10,2);
  v_attendu NUMERIC(10,2);
  v_affiche NUMERIC(10,2);
  v_total NUMERIC(10,2);
  v_facture public.facture%ROWTYPE;
BEGIN
  IF current_database() NOT LIKE 'maison_aurel_stage%' THEN
    RAISE EXCEPTION 'Ce test transactionnel est réservé à une base staging Maison Aurel.';
  END IF;

  IF public.f_service_facturable('consommation', 'demandee')
     OR public.f_service_facturable('consommation', 'en_cours')
     OR public.f_service_facturable('demande_service', 'confirmee')
     OR public.f_service_facturable('demande_service', 'refusee')
     OR public.f_service_facturable('blanchisserie', 'prete') THEN
    RAISE EXCEPTION 'Une prestation non effectuée est marquée comme facturable.';
  END IF;

  IF NOT public.f_service_facturable('consommation', 'livree')
     OR NOT public.f_service_facturable('demande_service', 'realisee')
     OR NOT public.f_service_facturable('blanchisserie', 'livree') THEN
    RAISE EXCEPTION 'Une prestation effectuée devrait être facturable.';
  END IF;

  IF EXISTS (SELECT 1 FROM public.client WHERE type_client IS DISTINCT FROM 'STANDARD') THEN
    RAISE EXCEPTION 'Les clients préexistants n''ont pas reçu le type STANDARD.';
  END IF;

  SELECT cl.id_client INTO v_client
  FROM public.client cl
  WHERE cl.statut_compte = 'actif'
  ORDER BY cl.id_client
  LIMIT 1;

  SELECT e.id_employe, e.id_compte INTO v_employe, v_compte
  FROM public.employe e
  ORDER BY e.id_employe
  LIMIT 1;

  IF v_client IS NULL OR v_employe IS NULL OR v_compte IS NULL THEN
    RAISE EXCEPTION 'Le staging ne contient pas les références client/employé requises pour ce test.';
  END IF;

  SELECT ch.num_chambre, ch.id_categorie, periode.arrivee, periode.depart
    INTO v_chambre, v_categorie, v_arrivee, v_depart
  FROM public.saison saison
  JOIN public.tarifer tarif USING (id_saison)
  CROSS JOIN LATERAL (
    SELECT GREATEST(saison.date_debut, current_date + 1) AS arrivee
  ) debut
  CROSS JOIN LATERAL (
    SELECT debut.arrivee, debut.arrivee + 2 AS depart
  ) periode
  JOIN LATERAL public.f_chambres_disponibles(periode.arrivee, periode.depart, 1) libre
    ON TRUE
  JOIN public.chambre ch
    ON ch.num_chambre = libre.num_chambre
   AND ch.id_categorie = tarif.id_categorie
  WHERE periode.depart <= saison.date_fin
    AND ch.etat = 'prete'
    AND (
      SELECT COUNT(*)
      FROM public.chambre chambre_prete
      WHERE chambre_prete.id_categorie = ch.id_categorie
        AND chambre_prete.etat = 'prete'
    ) >= 2
  ORDER BY periode.arrivee, ch.num_chambre
  LIMIT 1;

  SELECT s.id_service INTO v_service
  FROM public.service s
  WHERE s.disponible AND s.prix_unitaire > 0
  ORDER BY s.id_service
  LIMIT 1;

  IF v_chambre IS NULL OR v_service IS NULL THEN
    RAISE EXCEPTION 'Aucune chambre saisonnière disponible ou aucun service tarifé dans le staging.';
  END IF;

  PERFORM set_config('aurel.id_compte', v_compte::TEXT, TRUE);

  INSERT INTO public.reservation (
    id_client, id_categorie, date_arrivee, date_depart,
    nb_adultes, nb_enfants, nb_chambres, statut
  )
  VALUES (
    v_client, v_categorie, v_arrivee, v_depart,
    1, 0, 1, 'en_attente'
  )
  RETURNING num_reservation INTO v_reservation;

  SELECT ROUND(r.montant_prevu * h.taux_acompte / 100, 2)
    INTO v_acompte
  FROM public.reservation r
  JOIN public.categorie_chambre c USING (id_categorie)
  JOIN public.hotel h USING (id_hotel)
  WHERE r.num_reservation = v_reservation;

  INSERT INTO public.paiement (
    num_reservation, id_employe, montant, type_paiement, mode_paiement
  )
  VALUES (v_reservation, v_employe, v_acompte, 'acompte', 'especes');

  UPDATE public.reservation
  SET num_chambre = v_chambre
  WHERE num_reservation = v_reservation;

  INSERT INTO public.reservation (
    id_client, id_categorie, date_arrivee, date_depart,
    nb_adultes, nb_enfants, nb_chambres, statut
  )
  VALUES (
    v_client, v_categorie, v_arrivee, v_depart,
    1, 0, 1, 'en_attente'
  )
  RETURNING num_reservation INTO v_reservation_conflit;

  SELECT ROUND(r.montant_prevu * h.taux_acompte / 100, 2)
    INTO v_acompte_conflit
  FROM public.reservation r
  JOIN public.categorie_chambre c USING (id_categorie)
  JOIN public.hotel h USING (id_hotel)
  WHERE r.num_reservation = v_reservation_conflit;

  INSERT INTO public.paiement (
    num_reservation, id_employe, montant, type_paiement, mode_paiement
  )
  VALUES (v_reservation_conflit, v_employe, v_acompte_conflit, 'acompte', 'especes');

  BEGIN
    UPDATE public.reservation
    SET num_chambre = v_chambre
    WHERE num_reservation = v_reservation_conflit;

    RAISE EXCEPTION 'Une chambre a ete affectee a deux reservations qui se chevauchent.';
  EXCEPTION
    WHEN exclusion_violation THEN
      RAISE NOTICE 'PASS: la contrainte refuse une seconde affectation chevauchante.';
  END;

  INSERT INTO public.sejour (num_reservation, id_employe_arrivee)
  VALUES (v_reservation, v_employe)
  RETURNING num_sejour INTO v_sejour;

  INSERT INTO public.consommer (num_sejour, id_service, quantite, type_flux, statut)
  VALUES (v_sejour, v_service, 1, 'consommation', 'demandee');

  INSERT INTO public.consommer (num_sejour, id_service, quantite, type_flux, statut)
  VALUES (v_sejour, v_service, 1, 'consommation', 'livree');

  SELECT COALESCE(SUM(cons.quantite * cons.prix_applique), 0)
    INTO v_attendu
  FROM public.consommer cons
  WHERE cons.num_sejour = v_sejour
    AND public.f_service_facturable(cons.type_flux, cons.statut);

  SELECT montant_services INTO v_affiche
  FROM public.v_note_sejour
  WHERE num_sejour = v_sejour;

  IF v_affiche IS DISTINCT FROM v_attendu OR v_attendu <= 0 THEN
    RAISE EXCEPTION 'Le solde de séjour inclut une prestation non effectuée ou omet une prestation livrée.';
  END IF;

  SELECT r.montant_prevu
      + v_attendu
      + h.taxe_sejour * (r.nb_adultes + r.nb_enfants)
        * (r.date_depart - r.date_arrivee)
    INTO v_total
  FROM public.reservation r
  JOIN public.categorie_chambre c USING (id_categorie)
  JOIN public.hotel h USING (id_hotel)
  WHERE r.num_reservation = v_reservation;

  INSERT INTO public.paiement (
    num_reservation, id_employe, montant, type_paiement, mode_paiement
  )
  VALUES (v_reservation, v_employe, v_total - v_acompte, 'solde', 'especes');

  UPDATE public.sejour
  SET date_checkout = clock_timestamp(), id_employe_depart = v_employe
  WHERE num_sejour = v_sejour;

  SELECT * INTO v_facture
  FROM public.f_generer_facture(v_sejour);

  IF v_facture.montant_services IS DISTINCT FROM v_attendu THEN
    RAISE EXCEPTION 'La facture finale inclut une prestation non effectuée ou omet une prestation livrée.';
  END IF;

  RAISE NOTICE 'PASS: solde, validation du check-out et facture excluent la consommation demandee.';
END
$$;

ROLLBACK;
