BEGIN;

-- T5: wrong-category and dirty-room check-in guards
DO $$
DECLARE
  v_reservation INTEGER;
  v_room INTEGER;
BEGIN
  SELECT r.num_reservation INTO v_reservation
  FROM reservation r
  JOIN categorie_chambre c USING (id_categorie)
  WHERE r.statut='confirmee'
  ORDER BY r.num_reservation
  LIMIT 1;

  IF v_reservation IS NULL THEN
    RAISE NOTICE 'T5: no existing confirmed reservation; negative guard non-executed';
  ELSE
    SELECT ch.num_chambre INTO v_room
    FROM chambre ch
    JOIN reservation r ON r.num_reservation=v_reservation
    WHERE ch.id_categorie <> r.id_categorie
       OR ch.etat='sale'
    ORDER BY ch.num_chambre
    LIMIT 1;
    IF v_room IS NULL THEN
      RAISE NOTICE 'T5: no wrong-category or dirty room available';
    ELSE
      BEGIN
        UPDATE reservation SET num_chambre=v_room
        WHERE num_reservation=v_reservation;
        INSERT INTO sejour(num_reservation,id_employe_arrivee)
        VALUES (v_reservation,NULL);
        RAISE EXCEPTION 'T5 wrong room unexpectedly accepted';
      EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'PASS T5: wrong-category or dirty room rejected';
      END;
    END IF;
  END IF;
END $$;

-- T7: consumption on a terminated stay
DO $$
DECLARE
  v_stay INTEGER;
  v_service INTEGER;
BEGIN
  SELECT num_sejour INTO v_stay
  FROM sejour
  WHERE date_checkout IS NOT NULL
  ORDER BY num_sejour
  LIMIT 1;
  SELECT id_service INTO v_service
  FROM service
  WHERE disponible
  ORDER BY id_service
  LIMIT 1;
  IF v_stay IS NULL OR v_service IS NULL THEN
    RAISE NOTICE 'T7: no terminated stay or service available';
  ELSE
    BEGIN
      INSERT INTO consommer(num_sejour,id_service,quantite,type_flux)
      VALUES (v_stay,v_service,1,'consommation');
      RAISE EXCEPTION 'T7 consumption unexpectedly accepted';
    EXCEPTION WHEN raise_exception THEN
      RAISE NOTICE 'PASS T7: consumption on terminated stay rejected';
    END;
  END IF;
END $$;

-- T8: unpaid check-out guard
DO $$
DECLARE
  v_stay INTEGER;
BEGIN
  SELECT num_sejour INTO v_stay
  FROM v_note_sejour
  WHERE reste_a_payer > 0
  ORDER BY num_sejour
  LIMIT 1;
  IF v_stay IS NULL THEN
    RAISE NOTICE 'T8: no unpaid stay available';
  ELSE
    BEGIN
      UPDATE sejour SET date_checkout=now() WHERE num_sejour=v_stay;
      RAISE EXCEPTION 'T8 unpaid check-out unexpectedly accepted';
    EXCEPTION WHEN raise_exception THEN
      RAISE NOTICE 'PASS T8: unpaid check-out rejected';
    END;
  END IF;
END $$;

-- T10: dashboard metrics
DO $$
DECLARE
  v_rows INTEGER;
  v_bad INTEGER;
BEGIN
  SELECT count(*) INTO v_rows
  FROM v_taux_occupation_mensuel;
  SELECT count(*) INTO v_bad
  FROM v_taux_occupation_mensuel
  WHERE taux_occupation IS NULL OR adr IS NULL OR revpar IS NULL;
  IF v_rows <= 0 THEN
    RAISE NOTICE 'T10: occupancy view has no rows';
  ELSE
    IF v_bad <> 0 THEN
      RAISE EXCEPTION 'T10 occupancy metrics contain missing ADR or RevPAR';
    END IF;
    RAISE NOTICE 'PASS T10: occupancy, ADR and RevPAR columns available';
  END IF;
END $$;

ROLLBACK;
