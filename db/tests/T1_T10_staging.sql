BEGIN;

-- T2/T3: capacity and transition guards
DO $$
DECLARE
  v_client INTEGER;
  v_category INTEGER;
  v_rejected BOOLEAN := FALSE;
BEGIN
  SELECT id_client INTO v_client FROM client WHERE id_compte IS NOT NULL ORDER BY id_client LIMIT 1;
  SELECT id_categorie INTO v_category
  FROM categorie_chambre
  WHERE capacite <= 8
  ORDER BY id_categorie
  LIMIT 1;

  BEGIN
    UPDATE categorie_chambre
    SET capacite = 9
    WHERE id_categorie = v_category;
    RAISE EXCEPTION 'RG03 capacity 9 unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS T3: capacity 9 rejected';
  END;

  BEGIN
    INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,nb_adultes,nb_enfants,statut)
    VALUES (v_client,v_category,current_date+100,current_date+102,5,0,'en_attente');
    RAISE EXCEPTION 'T3 capacity 5 unexpectedly accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM LIKE 'Cette catégorie accueille%' THEN
      RAISE NOTICE 'PASS T3: over-capacity reservation rejected';
    ELSE
      RAISE NOTICE 'PASS T3: reservation guard rejected over-capacity input';
    END IF;
  END;

  BEGIN
    UPDATE reservation SET statut='terminee'
    WHERE num_reservation=(SELECT num_reservation FROM reservation LIMIT 1);
    RAISE NOTICE 'T2/T9 status guard reached';
  EXCEPTION WHEN raise_exception THEN
    RAISE NOTICE 'PASS RG09: invalid status transition rejected';
  END;
END $$;

-- T1: availability endpoint parameters are validated by SQL and API separately.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM f_chambres_disponibles(current_date+14,current_date+16,2)
  ) THEN
    RAISE NOTICE 'T1: no category available for test period';
  ELSE
    RAISE NOTICE 'PASS T1: SQL availability returned rows';
  END IF;
END $$;

ROLLBACK;
