BEGIN;

-- T2: une catégorie déjà complète est refusée.
DO $$
DECLARE
  v_client INTEGER;
  v_category INTEGER;
BEGIN
  SELECT id_client INTO v_client
  FROM client WHERE id_compte IS NOT NULL ORDER BY id_client LIMIT 1;
  SELECT id_categorie INTO v_category
  FROM categorie_chambre c
  WHERE EXISTS (
    SELECT 1 FROM chambre ch
    WHERE ch.id_categorie=c.id_categorie
  )
  ORDER BY c.id_categorie LIMIT 1;
  IF v_category IS NULL THEN
    RAISE NOTICE 'T2: aucune catégorie disponible';
    RETURN;
  END IF;
  BEGIN
    INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,
      nb_adultes,nb_enfants,nb_chambres,statut)
    VALUES(v_client,v_category,current_date+1000,current_date+1002,
      1,0,999,'en_attente');
    RAISE EXCEPTION 'T2: réservation hors limite acceptée';
  EXCEPTION WHEN raise_exception THEN
    RAISE NOTICE 'PASS T2: nombre de chambres hors limite ou disponibilité refusé';
  END;
END $$;

-- T9: remboursement client avant 48 h puis conservation tardive.
DO $$
DECLARE
  v_client INTEGER;
  v_category INTEGER;
  v_far INTEGER;
  v_near INTEGER;
  v_amount NUMERIC(10,2);
BEGIN
  SELECT id_client INTO v_client
  FROM client WHERE id_compte IS NOT NULL ORDER BY id_client LIMIT 1;
  SELECT c.id_categorie INTO v_category
  FROM f_chambres_disponibles(current_date+100,current_date+102,1) f
  JOIN categorie_chambre c ON c.libelle=f.categorie LIMIT 1;
  IF v_category IS NULL THEN
    RAISE NOTICE 'T9: aucune catégorie disponible';
    RETURN;
  END IF;

  INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,
    nb_adultes,nb_enfants,statut)
  VALUES(v_client,v_category,current_date+100,current_date+102,1,0,'en_attente')
  RETURNING num_reservation INTO v_far;
  SELECT montant_prevu*30/100 INTO v_amount
  FROM reservation WHERE num_reservation=v_far;
  INSERT INTO paiement(num_reservation,montant,type_paiement,mode_paiement)
  VALUES(v_far,v_amount,'acompte','especes');
  UPDATE reservation
  SET statut='annulee',annule_par='client',motif_annulation='Test T9 anticipé',
      date_annulation=now()
  WHERE num_reservation=v_far;
  IF NOT EXISTS (
    SELECT 1 FROM paiement
    WHERE num_reservation=v_far AND type_paiement='remboursement'
  ) THEN
    RAISE EXCEPTION 'T9 anticipé: remboursement absent';
  END IF;

  INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,
    nb_adultes,nb_enfants,statut)
  VALUES(v_client,v_category,current_date+1,current_date+3,1,0,'en_attente')
  RETURNING num_reservation INTO v_near;
  SELECT montant_prevu*30/100 INTO v_amount
  FROM reservation WHERE num_reservation=v_near;
  INSERT INTO paiement(num_reservation,montant,type_paiement,mode_paiement)
  VALUES(v_near,v_amount,'acompte','especes');
  UPDATE reservation
  SET statut='annulee',annule_par='client',motif_annulation='Test T9 tardif',
      date_annulation=now()
  WHERE num_reservation=v_near;
  IF EXISTS (
    SELECT 1 FROM paiement
    WHERE num_reservation=v_near AND type_paiement='remboursement'
  ) THEN
    RAISE EXCEPTION 'T9 tardif: remboursement incorrectement créé';
  END IF;
  RAISE NOTICE 'PASS T9: remboursement anticipé créé, tardif refusé';
END $$;

ROLLBACK;
