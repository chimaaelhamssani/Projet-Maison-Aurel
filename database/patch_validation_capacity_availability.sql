-- Targeted repair for a migrated validation copy only.
-- Replaces no data and refuses to run against the active database.
BEGIN;

DO $$
BEGIN
  IF current_database() !~ '^maison_aurel_validation_' THEN
    RAISE EXCEPTION 'Refusing capacity patch outside maison_aurel_validation_*';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM reservation a
    JOIN reservation b
      ON a.num_reservation < b.num_reservation
     AND a.num_chambre = b.num_chambre
     AND daterange(a.date_arrivee,a.date_depart,'[)')
         && daterange(b.date_arrivee,b.date_depart,'[)')
    WHERE a.num_chambre IS NOT NULL
      AND a.statut IN ('en_attente','confirmee','en_cours')
      AND b.statut IN ('en_attente','confirmee','en_cours')
  ) THEN
    RAISE EXCEPTION 'Active room overlap detected; constraint left unchanged';
  END IF;
END $$;

ALTER TABLE reservation
  DROP CONSTRAINT IF EXISTS reservation_num_chambre_daterange_excl;
ALTER TABLE reservation
  DROP CONSTRAINT IF EXISTS reservation_num_chambre_active_daterange_excl;
ALTER TABLE reservation
  ADD CONSTRAINT reservation_num_chambre_active_daterange_excl
  EXCLUDE USING gist (
    num_chambre WITH =,
    daterange(date_arrivee,date_depart,'[)') WITH &&
  )
  WHERE (statut IN ('en_attente','confirmee','en_cours'));

CREATE OR REPLACE FUNCTION f_chambres_disponibles(
  p_arrivee DATE,
  p_depart DATE,
  p_personnes INTEGER DEFAULT 1
)
RETURNS TABLE (
  num_chambre INTEGER,
  categorie VARCHAR,
  etage SMALLINT,
  capacite SMALLINT,
  prix_total NUMERIC
)
LANGUAGE sql
STABLE
AS $$
  WITH capacite_chambre AS (
    SELECT c.id_categorie,
           COUNT(ch.num_chambre)::BIGINT AS chambres_utilisables,
           f_prix_nuitees(c.id_categorie,p_arrivee,p_depart) AS prix
    FROM categorie_chambre c
    JOIN chambre ch USING (id_categorie)
    WHERE ch.etat IN ('prete','occupee')
      AND c.capacite >= p_personnes
    GROUP BY c.id_categorie
  ),
  reservations_actives AS (
    SELECT r.id_categorie, COUNT(*)::BIGINT AS reservations
    FROM reservation r
    WHERE r.statut IN ('en_attente','confirmee','en_cours')
      AND r.date_arrivee < p_depart
      AND r.date_depart > p_arrivee
    GROUP BY r.id_categorie
  )
  SELECT ch.num_chambre,c.libelle,ch.etage,c.capacite,cc.prix
  FROM chambre ch
  JOIN categorie_chambre c USING (id_categorie)
  JOIN capacite_chambre cc USING (id_categorie)
  LEFT JOIN reservations_actives ra USING (id_categorie)
  WHERE ch.etat = 'prete'
    AND COALESCE(ra.reservations,0) < cc.chambres_utilisables
    AND NOT EXISTS (
      SELECT 1 FROM reservation r
      WHERE r.num_chambre = ch.num_chambre
        AND r.statut IN ('en_attente','confirmee','en_cours')
        AND r.date_arrivee < p_depart
        AND r.date_depart > p_arrivee
    )
  ORDER BY c.libelle,ch.num_chambre
$$;

CREATE OR REPLACE FUNCTION trg_controle_reservation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_capacite INTEGER;
  v_hotel INTEGER;
  v_chambres INTEGER;
  v_occupees INTEGER;
  v_nuitees NUMERIC(10,2);
  v_forfait NUMERIC(10,2);
  v_remise NUMERIC(10,2) := 0;
  v_points INTEGER := 0;
  v_recalculer BOOLEAN;
  v_verifier_chambre BOOLEAN;
  v_offre offre%ROWTYPE;
BEGIN
  IF NEW.statut = 'annulee' THEN
    RETURN NEW;
  END IF;

  SELECT c.capacite,c.id_hotel INTO v_capacite,v_hotel
  FROM categorie_chambre c WHERE c.id_categorie=NEW.id_categorie
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Catégorie de chambre introuvable';
  END IF;
  IF NEW.nb_adultes+NEW.nb_enfants>v_capacite THEN
    RAISE EXCEPTION 'Capacité dépassée : % personnes maximum',v_capacite;
  END IF;

  IF TG_OP='INSERT' THEN
    v_recalculer:=TRUE;
    v_verifier_chambre:=TRUE;
  ELSE
    v_recalculer:=
      (NEW.date_arrivee,NEW.date_depart,NEW.id_categorie,NEW.id_client,
       NEW.id_forfait,NEW.id_offre)
      IS DISTINCT FROM
      (OLD.date_arrivee,OLD.date_depart,OLD.id_categorie,OLD.id_client,
       OLD.id_forfait,OLD.id_offre);
    v_verifier_chambre:=
      (NEW.num_chambre,NEW.id_categorie)
      IS DISTINCT FROM
      (OLD.num_chambre,OLD.id_categorie);
  END IF;

  IF v_verifier_chambre AND NEW.num_chambre IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM chambre
    WHERE num_chambre=NEW.num_chambre
      AND id_categorie=NEW.id_categorie
      AND etat='prete'
  ) THEN
    RAISE EXCEPTION 'La chambre n''est pas prête ou appartient à une autre catégorie';
  END IF;

  IF v_recalculer THEN
    SELECT COUNT(*) INTO v_chambres
    FROM chambre
    WHERE id_categorie=NEW.id_categorie
      AND etat IN ('prete','occupee');

    SELECT COALESCE(MAX(occupees),0) INTO v_occupees
    FROM (
      SELECT COUNT(r.num_reservation) AS occupees
      FROM generate_series(
        NEW.date_arrivee::timestamp,
        NEW.date_depart::timestamp-interval '1 day',
        interval '1 day'
      ) n(nuit)
      LEFT JOIN reservation r
        ON r.id_categorie=NEW.id_categorie
       AND r.statut IN ('en_attente','confirmee','en_cours')
       AND r.num_reservation<>NEW.num_reservation
       AND n.nuit::date>=r.date_arrivee
       AND n.nuit::date<r.date_depart
      GROUP BY n.nuit
    ) q;
    IF v_occupees>=v_chambres THEN
      RAISE EXCEPTION 'Aucune chambre de cette catégorie disponible sur la période';
    END IF;

    v_nuitees:=f_prix_nuitees(NEW.id_categorie,NEW.date_arrivee,NEW.date_depart);
    IF NEW.id_offre IS NOT NULL THEN
      SELECT o.* INTO v_offre
      FROM offre o
      WHERE o.id_offre=NEW.id_offre
        AND o.id_hotel=v_hotel
        AND current_date BETWEEN o.date_debut AND o.date_fin
        AND NEW.date_arrivee>=o.date_debut
        AND NEW.date_depart-1<=o.date_fin
        AND NEW.date_depart-NEW.date_arrivee>=o.nuits_minimum;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Offre non valide pour cet hôtel, cette période ou cette durée';
      END IF;
      SELECT COALESCE(points,0)::INTEGER INTO v_points
      FROM v_fidelite_client WHERE id_client=NEW.id_client;
      IF v_points<v_offre.points_requis THEN
        RAISE EXCEPTION 'Le client ne possède pas les points requis pour cette offre';
      END IF;
      v_remise:=ROUND(v_nuitees*v_offre.taux_remise/100,2);
    END IF;

    SELECT COALESCE(prix,0) INTO v_forfait
    FROM forfait WHERE id_forfait=NEW.id_forfait;
    v_forfait:=COALESCE(v_forfait,0);
    NEW.montant_remise:=v_remise;
    NEW.montant_prevu:=v_nuitees-v_remise+v_forfait;
  END IF;
  RETURN NEW;
END $$;

COMMIT;
