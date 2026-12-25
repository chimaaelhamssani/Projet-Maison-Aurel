-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_014511
-- Corrige le calcul d'occupation sans réservation: une nuit libre vaut 0.
-- Ne jamais appliquer sur maison_aurel (base active protegee).
BEGIN;

CREATE OR REPLACE FUNCTION public.trg_controle_reservation()
 RETURNS trigger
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
  v_nb_chambres INTEGER := 1;
BEGIN
  IF NEW.statut = 'annulee' THEN
    RETURN NEW;
  END IF;

  v_nb_chambres := COALESCE(NEW.nb_chambres, 1);
  IF v_nb_chambres < 1 OR v_nb_chambres > 4 THEN
    RAISE EXCEPTION 'Une reservation peut concerner entre 1 et 4 chambres maximum';
  END IF;

  SELECT c.capacite, c.id_hotel INTO v_capacite, v_hotel
  FROM categorie_chambre c
  WHERE c.id_categorie = NEW.id_categorie
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Categorie de chambre introuvable';
  END IF;
  IF (NEW.nb_adultes + NEW.nb_enfants) > (v_capacite * v_nb_chambres) THEN
    RAISE EXCEPTION 'Capacite depassee : % personnes maximum', (v_capacite * v_nb_chambres);
  END IF;
  IF v_nb_chambres > 1 AND NEW.num_chambre IS NOT NULL THEN
    RAISE EXCEPTION 'Une reservation multi-chambres ne peut pas etre affectee a une seule chambre physique avant le check-in';
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_recalculer := TRUE;
    v_verifier_chambre := TRUE;
  ELSE
    v_recalculer :=
      (NEW.date_arrivee, NEW.date_depart, NEW.id_categorie, NEW.id_client,
       NEW.id_forfait, NEW.id_offre, COALESCE(NEW.nb_chambres,1))
      IS DISTINCT FROM
      (OLD.date_arrivee, OLD.date_depart, OLD.id_categorie, OLD.id_client,
       OLD.id_forfait, OLD.id_offre, COALESCE(OLD.nb_chambres,1));
    v_verifier_chambre :=
      (NEW.num_chambre, NEW.id_categorie)
      IS DISTINCT FROM
      (OLD.num_chambre, OLD.id_categorie);
  END IF;

  IF v_verifier_chambre AND NEW.num_chambre IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM chambre
    WHERE num_chambre = NEW.num_chambre
      AND id_categorie = NEW.id_categorie
      AND etat = 'prete'
  ) THEN
    RAISE EXCEPTION 'La chambre n''est pas prete ou appartient a une autre categorie';
  END IF;

  IF v_recalculer THEN
    SELECT COUNT(*) INTO v_chambres
    FROM chambre
    WHERE id_categorie = NEW.id_categorie AND etat IN ('prete', 'occupee');

    SELECT COALESCE(MAX(occupees), 0) INTO v_occupees
    FROM (
      SELECT SUM(COALESCE(r.nb_chambres,0)) AS occupees
      FROM generate_series(
        NEW.date_arrivee::timestamp,
        NEW.date_depart::timestamp - interval '1 day',
        interval '1 day'
      ) n(nuit)
      LEFT JOIN reservation r
        ON r.id_categorie = NEW.id_categorie
       AND r.statut IN ('en_attente','confirmee','en_cours')
       AND r.num_reservation <> NEW.num_reservation
       AND n.nuit::date >= r.date_arrivee
       AND n.nuit::date < r.date_depart
      GROUP BY n.nuit
    ) q;
    IF (v_occupees + v_nb_chambres) > v_chambres THEN
      RAISE EXCEPTION 'Pas assez de chambres disponibles pour cette categorie sur la periode';
    END IF;

    v_nuitees := f_prix_nuitees(NEW.id_categorie, NEW.date_arrivee, NEW.date_depart) * v_nb_chambres;
    IF NEW.id_offre IS NOT NULL THEN
      SELECT o.* INTO v_offre
      FROM offre o
      WHERE o.id_offre = NEW.id_offre
        AND o.id_hotel = v_hotel
        AND current_date BETWEEN o.date_debut AND o.date_fin
        AND NEW.date_arrivee >= o.date_debut
        AND NEW.date_depart - 1 <= o.date_fin
        AND NEW.date_depart - NEW.date_arrivee >= o.nuits_minimum;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Offre non valide pour cet hotel, cette periode ou cette duree';
      END IF;
      SELECT COALESCE(points, 0)::INTEGER INTO v_points
      FROM v_fidelite_client WHERE id_client = NEW.id_client;
      IF v_points < v_offre.points_requis THEN
        RAISE EXCEPTION 'Le client ne possede pas les points requis pour cette offre';
      END IF;
      v_remise := ROUND(v_nuitees * v_offre.taux_remise / 100, 2);
    END IF;

    SELECT COALESCE(prix, 0) INTO v_forfait
    FROM forfait WHERE id_forfait = NEW.id_forfait;
    v_forfait := COALESCE(v_forfait, 0) * v_nb_chambres;
    NEW.montant_remise := v_remise;
    NEW.montant_prevu := v_nuitees - v_remise + v_forfait;
  END IF;
  RETURN NEW;
END;
$$;

COMMIT;
