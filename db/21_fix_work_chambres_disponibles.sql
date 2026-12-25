-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_014511
-- Compte les chambres demandées (nb_chambres), pas seulement les lignes réservation.
-- Ne jamais appliquer sur maison_aurel (base active protegee).
BEGIN;

CREATE OR REPLACE FUNCTION public.f_chambres_disponibles(
  p_arrivee date, p_depart date, p_personnes integer DEFAULT 1
) RETURNS TABLE(
  num_chambre integer,
  categorie character varying,
  etage smallint,
  capacite smallint,
  prix_total numeric
)
LANGUAGE sql STABLE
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
    SELECT r.id_categorie,
           SUM(COALESCE(r.nb_chambres,1))::BIGINT AS chambres_occupees
    FROM reservation r
    WHERE r.statut IN ('en_attente','confirmee','en_cours')
      AND r.date_arrivee < p_depart
      AND r.date_depart > p_arrivee
    GROUP BY r.id_categorie
  ),
  places_restantes AS (
    SELECT cc.id_categorie,
           GREATEST(cc.chambres_utilisables -
                    COALESCE(ra.chambres_occupees,0),0)::INTEGER AS disponibles
    FROM capacite_chambre cc
    LEFT JOIN reservations_actives ra USING (id_categorie)
  ),
  chambres_candidates AS (
    SELECT ch.num_chambre,ch.id_categorie,ch.etage,
           row_number() OVER (
             PARTITION BY ch.id_categorie ORDER BY ch.num_chambre
           ) AS rang
    FROM chambre ch
    WHERE ch.etat='prete'
      AND NOT EXISTS (
      SELECT 1 FROM reservation r
      WHERE r.num_chambre = ch.num_chambre
        AND r.statut IN ('en_attente','confirmee','en_cours')
        AND r.date_arrivee < p_depart
        AND r.date_depart > p_arrivee
      )
  )
  SELECT cc.num_chambre,c.libelle,cc.etage,c.capacite,cap.prix
  FROM chambres_candidates cc
  JOIN categorie_chambre c USING (id_categorie)
  JOIN capacite_chambre cap USING (id_categorie)
  JOIN places_restantes pr USING (id_categorie)
  WHERE cc.rang <= pr.disponibles
  ORDER BY c.libelle,cc.num_chambre
$$;

COMMIT;
