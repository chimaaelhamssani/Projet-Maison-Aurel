BEGIN;

DO $$
DECLARE
  v_client INTEGER;
  v_category INTEGER;
  v_reservation INTEGER;
  v_dirty_room INTEGER;
  v_wrong_room INTEGER;
  v_ready_room INTEGER;
  v_employe INTEGER;
BEGIN
  SELECT id_client INTO v_client
  FROM client WHERE id_compte IS NOT NULL ORDER BY id_client LIMIT 1;
  SELECT id_categorie INTO v_category
  FROM categorie_chambre WHERE libelle='Chambre Supérieure';
  SELECT id_employe INTO v_employe
  FROM employe WHERE id_employe IS NOT NULL ORDER BY id_employe LIMIT 1;

  INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,
    nb_adultes,nb_enfants,statut)
  VALUES(v_client,v_category,current_date+50,current_date+52,2,0,'en_attente')
  RETURNING num_reservation INTO v_reservation;
  INSERT INTO paiement(num_reservation,montant,type_paiement,mode_paiement)
  SELECT v_reservation,ROUND(r.montant_prevu*h.taux_acompte/100,2),'acompte','especes'
  FROM reservation r
  JOIN categorie_chambre c USING(id_categorie)
  JOIN hotel h USING(id_hotel)
  WHERE r.num_reservation=v_reservation;

  SELECT num_chambre INTO v_dirty_room
  FROM chambre WHERE id_categorie<>v_category OR etat='sale'
  ORDER BY num_chambre LIMIT 1;
  IF v_dirty_room IS NOT NULL THEN
    BEGIN
      UPDATE reservation SET num_chambre=v_dirty_room
      WHERE num_reservation=v_reservation;
      RAISE EXCEPTION 'T5: chambre sale ou mauvaise catégorie acceptée';
    EXCEPTION WHEN raise_exception THEN
      RAISE NOTICE 'PASS T5: chambre sale ou mauvaise catégorie refusée';
    END;
  END IF;

  SELECT num_chambre INTO v_ready_room
  FROM chambre
  WHERE id_categorie=v_category AND etat='prete'
  ORDER BY num_chambre LIMIT 1;
  IF v_ready_room IS NULL THEN
    RAISE NOTICE 'T5: aucune chambre prête disponible';
    RETURN;
  END IF;

  UPDATE reservation SET num_chambre=v_ready_room,id_employe=v_employe
  WHERE num_reservation=v_reservation;
  INSERT INTO sejour(num_reservation,id_employe_arrivee)
  VALUES(v_reservation,v_employe);
  RAISE NOTICE 'PASS T5: chambre prête de bonne catégorie acceptée';
END $$;

ROLLBACK;
