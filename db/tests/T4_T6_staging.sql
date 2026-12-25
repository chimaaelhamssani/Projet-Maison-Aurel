BEGIN;

-- T4: acompte à 30 %, confirmation automatique, second acompte refusé.
DO $$
DECLARE
  v_client INTEGER;
  v_category INTEGER;
  v_reservation INTEGER;
  v_amount NUMERIC(10,2);
  v_rate NUMERIC(4,2);
BEGIN
  SELECT id_client INTO v_client
  FROM client WHERE id_compte IS NOT NULL ORDER BY id_client LIMIT 1;
  SELECT c.id_categorie INTO v_category
  FROM f_chambres_disponibles(current_date+100,current_date+102,1) f
  JOIN categorie_chambre c ON c.libelle=f.categorie
  LIMIT 1;
  IF v_category IS NULL THEN
    RAISE NOTICE 'T4: aucune catégorie disponible pour la période de test';
    RETURN;
  END IF;

  INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,
    nb_adultes,nb_enfants,statut)
  VALUES(v_client,v_category,current_date+100,current_date+102,1,0,'en_attente')
  RETURNING num_reservation INTO v_reservation;

  SELECT r.montant_prevu*h.taux_acompte/100
  INTO v_amount
  FROM reservation r JOIN categorie_chambre c USING(id_categorie)
  JOIN hotel h USING(id_hotel)
  WHERE r.num_reservation=v_reservation;
  INSERT INTO paiement(num_reservation,montant,type_paiement,mode_paiement)
  VALUES(v_reservation,v_amount,'acompte','especes');

  IF (SELECT statut FROM reservation WHERE num_reservation=v_reservation)
     <> 'confirmee' THEN
    RAISE EXCEPTION 'T4: acompte attendu mais réservation non confirmée';
  END IF;

  BEGIN
    INSERT INTO paiement(num_reservation,montant,type_paiement,mode_paiement)
    VALUES(v_reservation,v_amount,'acompte','especes');
    RAISE EXCEPTION 'T4: deuxième acompte accepté';
  EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'PASS T4: acompte unique et confirmation automatique';
  END;
END $$;

-- T6: consommations restaurant/spa et blanchisserie express.
DO $$
DECLARE
  v_stay INTEGER;
  v_restaurant INTEGER;
  v_spa INTEGER;
  v_laundry INTEGER;
  v_order UUID := gen_random_uuid();
  v_price NUMERIC(10,2);
  v_base_price NUMERIC(10,2);
BEGIN
  SELECT num_sejour INTO v_stay
  FROM sejour WHERE date_checkout IS NULL ORDER BY num_sejour LIMIT 1;
  SELECT id_service INTO v_restaurant
  FROM service WHERE type_service='restaurant' AND disponible ORDER BY id_service LIMIT 1;
  SELECT id_service INTO v_spa
  FROM service WHERE type_service='spa' AND disponible ORDER BY id_service LIMIT 1;
  SELECT id_service INTO v_laundry
  FROM service WHERE type_service='blanchisserie' AND disponible ORDER BY id_service LIMIT 1;

  IF v_stay IS NULL OR v_restaurant IS NULL OR v_spa IS NULL OR v_laundry IS NULL THEN
    RAISE NOTICE 'T6: séjour ou services requis indisponibles';
    RETURN;
  END IF;

  INSERT INTO consommer(num_sejour,id_service,quantite,type_flux)
  VALUES(v_stay,v_restaurant,1,'consommation'),
        (v_stay,v_spa,1,'consommation');
  INSERT INTO consommer(num_sejour,id_service,quantite,type_flux,id_commande,
                        article,express)
  VALUES(v_stay,v_laundry,1,'blanchisserie',v_order,'Chemise',true);

  SELECT prix_unitaire INTO v_base_price
  FROM service WHERE id_service=v_laundry;
  SELECT prix_applique INTO v_price
  FROM consommer
  WHERE num_sejour=v_stay AND id_service=v_laundry AND id_commande=v_order;
  IF v_price IS NULL OR v_price <> v_base_price*1.5 THEN
    RAISE EXCEPTION 'T6: ligne blanchisserie ou majoration express invalide';
  END IF;
  RAISE NOTICE 'PASS T6: restaurant, spa et blanchisserie express enregistrés';
END $$;

ROLLBACK;
