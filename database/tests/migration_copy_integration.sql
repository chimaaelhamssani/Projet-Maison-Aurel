-- Tests d'integration de la migration, exclusivement sur une copie de base.
-- Les INSERT/UPDATE de scénario sont annulés à la fin de la transaction.
BEGIN;

DO $$
DECLARE
  v_client INTEGER;
  v_category INTEGER;
  v_employee INTEGER;
  v_capacity_category INTEGER;
  v_capacity INTEGER;
  v_capacity_index INTEGER;
  v_laundry_service INTEGER;
  v_restaurant_service INTEGER;
  v_room INTEGER;
  v_reservation INTEGER;
  v_stay INTEGER;
  v_deposit NUMERIC(10,2);
  v_balance NUMERIC(10,2);
  v_invoice facture%ROWTYPE;
  v_charge consommer%ROWTYPE;
  v_refund_id INTEGER;
  v_offer INTEGER;
  v_request_time TIMESTAMP;
  v_shift BIGINT;
  v_conflict_rejected BOOLEAN;
  v_capacity_rejected BOOLEAN;
  v_before_audit BIGINT;
BEGIN
  IF (SELECT count(*) FROM information_schema.tables
      WHERE table_schema = 'public' AND table_type = 'BASE TABLE') <> 27 THEN
    RAISE EXCEPTION 'Expected 27 base tables after migration';
  END IF;
  IF (SELECT count(*) FROM role_permission) <> 42 THEN
    RAISE EXCEPTION 'Expected 42 seeded role permissions';
  END IF;
  IF (SELECT count(*) FROM information_schema.views
      WHERE table_schema = 'public') <> 7 THEN
    RAISE EXCEPTION 'Expected seven shared business views after migration';
  END IF;

  SELECT id_client INTO v_client
  FROM client WHERE id_compte IS NOT NULL ORDER BY id_client LIMIT 1;
  SELECT ch.id_categorie INTO v_category
  FROM f_chambres_disponibles(current_date + 10, current_date + 12, 2) f
  JOIN chambre ch USING (num_chambre)
  GROUP BY ch.id_categorie
  HAVING count(*) >= 2
  ORDER BY ch.id_categorie
  LIMIT 1;
  SELECT id_employe INTO v_employee FROM employe ORDER BY id_employe LIMIT 1;
  SELECT id_service INTO v_laundry_service
  FROM service
  WHERE type_service = 'blanchisserie' AND disponible
  ORDER BY id_service LIMIT 1;
  SELECT id_service INTO v_restaurant_service
  FROM service
  WHERE type_service = 'restaurant' AND disponible
  ORDER BY id_service LIMIT 1;
  IF v_client IS NULL OR v_category IS NULL OR v_employee IS NULL
     OR v_laundry_service IS NULL OR v_restaurant_service IS NULL THEN
    RAISE EXCEPTION 'Demo data does not contain required integration records or two available rooms';
  END IF;

  INSERT INTO client_option(id_client, code_option, id_categorie)
  VALUES (v_client, 'favori', v_category);
  BEGIN
    INSERT INTO client_option(id_client, code_option, id_categorie)
    VALUES (v_client, 'favori', v_category);
    RAISE EXCEPTION 'Duplicate favorite unexpectedly accepted';
  EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'PASS: duplicate favorite rejected';
  END;
  INSERT INTO client_option(id_client, code_option, valeur_texte)
  VALUES (v_client, 'type_oreiller', 'Ferme');

  INSERT INTO offre(id_hotel, code_offre, titre, description, taux_remise,
                    date_debut, date_fin, nuits_minimum, points_requis)
  SELECT id_hotel, 'MIG' || upper(substr(md5(clock_timestamp()::text), 1, 10)),
         'Offre test migration', 'Offre limitée au scénario transactionnel', 10,
         current_date, current_date + 60, 2, 0
  FROM hotel
  RETURNING id_offre INTO v_offer;
  IF NOT EXISTS (
    SELECT 1 FROM f_offres_eligibles(
      v_client, v_category, current_date + 10, current_date + 12
    ) WHERE id_offre = v_offer
  ) THEN
    RAISE EXCEPTION 'Eligible offer was not returned';
  END IF;

  INSERT INTO reservation(id_client, id_categorie, id_offre, date_arrivee, date_depart,
                          nb_adultes, nb_enfants, statut)
  VALUES (v_client, v_category, v_offer, current_date + 10, current_date + 12,
          1, 1, 'en_attente')
  RETURNING num_reservation INTO v_reservation;
  IF (SELECT montant_remise FROM reservation WHERE num_reservation = v_reservation) <= 0 THEN
    RAISE EXCEPTION 'Eligible offer discount was not applied';
  END IF;
  SELECT round(montant_prevu * taux_acompte / 100, 2)
    INTO v_deposit
  FROM reservation r
  JOIN categorie_chambre c USING (id_categorie)
  JOIN hotel h USING (id_hotel)
  WHERE r.num_reservation = v_reservation;
  INSERT INTO paiement(num_reservation, montant, type_paiement, mode_paiement)
  VALUES (v_reservation, v_deposit, 'acompte', 'carte');
  IF (SELECT statut FROM reservation WHERE num_reservation = v_reservation) <> 'confirmee' THEN
    RAISE EXCEPTION 'Deposit did not confirm reservation';
  END IF;

  SELECT f.num_chambre INTO v_room
  FROM f_chambres_disponibles(current_date + 10, current_date + 12, 2) f
  JOIN chambre ch USING (num_chambre)
  WHERE ch.id_categorie = v_category
  ORDER BY f.num_chambre
  LIMIT 1;
  IF v_room IS NULL THEN RAISE EXCEPTION 'No ready room for integration test'; END IF;
  UPDATE reservation SET num_chambre = v_room WHERE num_reservation = v_reservation;
  INSERT INTO sejour(num_reservation, id_employe_arrivee)
  VALUES (v_reservation, v_employee) RETURNING num_sejour INTO v_stay;
  IF NOT EXISTS (
    SELECT 1
    FROM f_chambres_disponibles(current_date + 10, current_date + 12, 2) f
    JOIN chambre ch USING (num_chambre)
    WHERE ch.id_categorie = v_category
  ) THEN
    RAISE EXCEPTION 'Check-in double-counted the occupied room against the active reservation';
  END IF;

  INSERT INTO consommer(num_sejour, id_service, quantite, type_flux, id_commande,
                        article, express)
  VALUES (v_stay, v_laundry_service, 1, 'blanchisserie',
          '11111111-1111-4111-8111-111111111111', 'Chemise', TRUE)
  RETURNING * INTO v_charge;
  IF v_charge.statut <> 'recue' OR v_charge.prix_applique <= 0 THEN
    RAISE EXCEPTION 'Laundry workflow initial state or price invalid';
  END IF;
  UPDATE consommer SET statut = 'lavage'
  WHERE num_sejour = v_stay AND id_service = v_laundry_service;
  UPDATE consommer SET statut = 'sechage'
  WHERE num_sejour = v_stay AND id_service = v_laundry_service;
  UPDATE consommer SET statut = 'repassage'
  WHERE num_sejour = v_stay AND id_service = v_laundry_service;
  UPDATE consommer SET statut = 'prete'
  WHERE num_sejour = v_stay AND id_service = v_laundry_service;
  UPDATE consommer SET statut = 'livree'
  WHERE num_sejour = v_stay AND id_service = v_laundry_service;

  INSERT INTO consommer(num_sejour,id_service,quantite,type_flux)
  VALUES (v_stay,v_restaurant_service,1,'demande_service')
  RETURNING date_heure INTO v_request_time;
  IF (SELECT montant_services FROM v_note_sejour WHERE num_sejour=v_stay)
     <> (SELECT prix_applique FROM consommer
         WHERE num_sejour=v_stay AND id_service=v_laundry_service) THEN
    RAISE EXCEPTION 'An unfinished service request should not be billed';
  END IF;
  UPDATE consommer SET statut='confirmee'
  WHERE num_sejour=v_stay AND id_service=v_restaurant_service AND date_heure=v_request_time;
  UPDATE consommer SET statut='en_cours'
  WHERE num_sejour=v_stay AND id_service=v_restaurant_service AND date_heure=v_request_time;
  UPDATE consommer SET statut='realisee'
  WHERE num_sejour=v_stay AND id_service=v_restaurant_service AND date_heure=v_request_time;

  SELECT reste_a_payer INTO v_balance FROM v_note_sejour WHERE num_sejour = v_stay;
  INSERT INTO paiement(num_reservation, montant, type_paiement, mode_paiement)
  VALUES (v_reservation, v_balance, 'solde', 'carte');
  UPDATE sejour SET date_checkout = clock_timestamp(), id_employe_depart = v_employee
  WHERE num_sejour = v_stay;
  SELECT * INTO v_invoice FROM f_generer_facture(v_stay);
  IF v_invoice.num_sejour <> v_stay OR v_invoice.montant_services <= 0 THEN
    RAISE EXCEPTION 'Invoice does not include delivered laundry';
  END IF;
  IF v_invoice.montant_services <>
     (SELECT SUM(quantite*prix_applique) FROM consommer WHERE num_sejour=v_stay) THEN
    RAISE EXCEPTION 'Invoice does not include the completed service request';
  END IF;
  IF (SELECT reste_a_payer FROM v_note_sejour WHERE num_sejour = v_stay) <> 0 THEN
    RAISE EXCEPTION 'Balance should be zero after settlement';
  END IF;
  IF (SELECT statut FROM reservation WHERE num_reservation = v_reservation) <> 'terminee' THEN
    RAISE EXCEPTION 'Check-out did not complete the reservation';
  END IF;
  IF NOT EXISTS (
    SELECT 1
    FROM f_chambres_disponibles(current_date + 10, current_date + 12, 2) f
    JOIN chambre ch USING (num_chambre)
    WHERE ch.id_categorie = v_category
  ) THEN
    RAISE EXCEPTION 'A completed reservation still blocks available room capacity';
  END IF;
  RAISE NOTICE 'PASS: reservation, deposit, check-in capacity, service, settlement, invoice and post-checkout availability';

  SELECT id_categorie, count(*)::INTEGER
    INTO v_capacity_category, v_capacity
  FROM chambre
  WHERE etat IN ('prete','occupee')
  GROUP BY id_categorie
  HAVING count(*) >= 2
  ORDER BY id_categorie
  LIMIT 1;
  IF v_capacity_category IS NULL THEN
    RAISE EXCEPTION 'No category with two usable rooms for capacity test';
  END IF;
  FOR v_capacity_index IN 1..v_capacity LOOP
    INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,nb_adultes,statut)
    VALUES (v_client,v_capacity_category,current_date+2000,current_date+2002,1,'en_attente');
  END LOOP;
  v_capacity_rejected := FALSE;
  BEGIN
    INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,nb_adultes,statut)
    VALUES (v_client,v_capacity_category,current_date+2000,current_date+2002,1,'en_attente');
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'Aucune chambre de cette catégorie disponible sur la période' THEN
      RAISE;
    END IF;
    v_capacity_rejected := TRUE;
  END;
  IF NOT v_capacity_rejected THEN
    RAISE EXCEPTION 'Reservation beyond usable room capacity was accepted';
  END IF;
  RAISE NOTICE 'PASS: capacity reservations fill usable rooms exactly and reject the next booking';

  INSERT INTO reservation(id_client, id_categorie, date_arrivee, date_depart,
                          nb_adultes, statut)
  VALUES (v_client, v_category, current_date + 20, current_date + 22, 1, 'en_attente')
  RETURNING num_reservation INTO v_reservation;
  SELECT round(montant_prevu * taux_acompte / 100, 2)
    INTO v_deposit
  FROM reservation r JOIN categorie_chambre c USING (id_categorie)
  JOIN hotel h USING (id_hotel) WHERE r.num_reservation = v_reservation;
  INSERT INTO paiement(num_reservation, montant, type_paiement, mode_paiement)
  VALUES (v_reservation, v_deposit, 'acompte', 'carte')
  RETURNING id_paiement INTO v_refund_id;
  UPDATE reservation
  SET statut = 'annulee', annule_par = 'hotel', motif_annulation = 'Test transactionnel'
  WHERE num_reservation = v_reservation;
  IF NOT EXISTS (
    SELECT 1 FROM v_remboursements_en_attente
    JOIN reservation r USING (num_reservation)
    WHERE v_remboursements_en_attente.num_reservation = v_reservation
      AND id_paiement_origine = v_refund_id
      AND montant = v_deposit
      AND date_limite_remboursement <= r.date_annulation + interval '4 days'
  ) THEN
    RAISE EXCEPTION 'Hotel cancellation did not create an eligible refund within four days';
  END IF;
  UPDATE paiement SET statut_remboursement = 'effectue'
  WHERE num_reservation = v_reservation AND type_paiement = 'remboursement';
  RAISE NOTICE 'PASS: hotel cancellation, refund source, deadline and completion status';

  INSERT INTO planning_shift(id_employe,jour,heure_debut,heure_fin,poste,absence,
                             motif_absence,id_employe_remplacant)
  VALUES (2,current_date+5,'09:00','17:00','Direction',TRUE,'Absence test',3)
  RETURNING id_shift INTO v_shift;
  IF NOT EXISTS (
    SELECT 1 FROM planning_shift
    WHERE id_shift=v_shift AND absence AND id_employe_remplacant=3
  ) THEN
    RAISE EXCEPTION 'Shift replacement was not saved';
  END IF;
  v_conflict_rejected := FALSE;
  BEGIN
    INSERT INTO planning_shift(id_employe,jour,heure_debut,heure_fin,poste)
    VALUES (3,current_date+5,'10:00','12:00','Direction');
  EXCEPTION WHEN raise_exception THEN
    v_conflict_rejected := TRUE;
  END;
  IF NOT v_conflict_rejected THEN
    RAISE EXCEPTION 'Overlapping replacement shift unexpectedly accepted';
  END IF;
  RAISE NOTICE 'PASS: shift absence, same-department replacement and overlap prevention';

  SELECT count(*) INTO v_before_audit FROM journal_audit;
  INSERT INTO reclamation(id_client, type_concerne, message)
  VALUES (v_client, 'autre', 'Réclamation générée pour test transactionnel');
  IF (SELECT count(*) FROM journal_audit) <= v_before_audit THEN
    RAISE EXCEPTION 'Sensitive changes were not written to audit journal';
  END IF;
  RAISE NOTICE 'PASS: complaint persistence and audit trigger';

  BEGIN
    INSERT INTO client_option(id_client, code_option, id_categorie, valeur_texte)
    VALUES (v_client, 'favori', v_category, 'invalid');
    RAISE EXCEPTION 'Invalid favorite shape unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS: invalid client option rejected';
  END;
END $$;

ROLLBACK;
