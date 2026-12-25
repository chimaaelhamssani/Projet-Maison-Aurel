-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_1830
-- RG12: remboursement automatique à l'annulation client selon le délai paramétré.
BEGIN;

CREATE OR REPLACE FUNCTION public.aurel_creer_remboursement_annulation_client()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_delai INTEGER;
  v_source paiement%ROWTYPE;
BEGIN
  IF NEW.statut='annulee'
     AND OLD.statut IS DISTINCT FROM 'annulee'
     AND NEW.annule_par='client' THEN
    SELECT h.delai_annulation_heures INTO v_delai
    FROM reservation r
    JOIN categorie_chambre c USING(id_categorie)
    JOIN hotel h USING(id_hotel)
    WHERE r.num_reservation=NEW.num_reservation;
    IF NEW.date_annulation <= NEW.date_arrivee::timestamp - make_interval(hours=>COALESCE(v_delai,48)) THEN
      FOR v_source IN
        SELECT p.* FROM paiement p
        WHERE p.num_reservation=NEW.num_reservation
          AND p.type_paiement='acompte'
          AND NOT EXISTS (
            SELECT 1 FROM paiement remboursement
            WHERE remboursement.type_paiement='remboursement'
              AND remboursement.id_paiement_origine=p.id_paiement
          )
      LOOP
        INSERT INTO paiement(num_reservation,montant,type_paiement,mode_paiement,id_paiement_origine)
        VALUES(NEW.num_reservation,v_source.montant,'remboursement',
               CASE WHEN v_source.mode_paiement='carte_simulee' THEN 'carte'
                    ELSE v_source.mode_paiement END,
               v_source.id_paiement);
      END LOOP;
    END IF;
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS t_remboursement_annulation_client ON reservation;
CREATE TRIGGER t_remboursement_annulation_client
AFTER UPDATE OF statut ON reservation
FOR EACH ROW EXECUTE FUNCTION public.aurel_creer_remboursement_annulation_client();

COMMIT;
