BEGIN;

DO $$
DECLARE
  v_client INTEGER;
  v_category INTEGER;
  v_before INTEGER;
  v_after INTEGER;
  v_usable INTEGER;
  v_used INTEGER;
  v_candidates INTEGER;
BEGIN
  SELECT id_client INTO v_client
  FROM client WHERE id_compte IS NOT NULL ORDER BY id_client LIMIT 1;
  SELECT id_categorie INTO v_category
  FROM categorie_chambre WHERE libelle='Chambre Supérieure';

  SELECT count(*) INTO v_usable
  FROM chambre
  WHERE id_categorie=v_category AND etat IN ('prete','occupee');
  SELECT count(*) INTO v_candidates
  FROM chambre
  WHERE id_categorie=v_category AND etat='prete'
    AND NOT EXISTS (
      SELECT 1 FROM reservation r
      WHERE r.num_chambre=chambre.num_chambre
        AND r.statut IN ('en_attente','confirmee','en_cours')
        AND r.date_arrivee < current_date+302
        AND r.date_depart > current_date+300
    );
  SELECT COALESCE(SUM(COALESCE(r.nb_chambres,1)),0) INTO v_used
  FROM reservation r
  WHERE r.id_categorie=v_category
    AND r.statut IN ('en_attente','confirmee','en_cours')
    AND r.date_arrivee < current_date+302
    AND r.date_depart > current_date+300;

  SELECT count(*) INTO v_before
  FROM f_chambres_disponibles(current_date+300,current_date+302,1) f
  WHERE f.categorie='Chambre Supérieure';
  IF v_before <> LEAST(v_candidates,GREATEST(v_usable-v_used,0)) THEN
    RAISE EXCEPTION 'F01 avant: calcul attendu %, retourne %',
      LEAST(v_candidates,GREATEST(v_usable-v_used,0)),v_before;
  END IF;

  INSERT INTO reservation(id_client,id_categorie,date_arrivee,date_depart,
    nb_adultes,nb_enfants,nb_chambres,statut)
  VALUES(v_client,v_category,current_date+300,current_date+302,
    2,0,2,'en_attente');

  SELECT count(*) INTO v_after
  FROM f_chambres_disponibles(current_date+300,current_date+302,1) f
  WHERE f.categorie='Chambre Supérieure';

  v_used := v_used + 2;
  IF v_after <> LEAST(v_candidates,GREATEST(v_usable-v_used,0)) THEN
    RAISE EXCEPTION 'F01 apres: calcul attendu %, retourne %',
      LEAST(v_candidates,GREATEST(v_usable-v_used,0)),v_after;
  END IF;
  RAISE NOTICE 'PASS F01: % -> % chambres disponibles',v_before,v_after;
END $$;

ROLLBACK;
