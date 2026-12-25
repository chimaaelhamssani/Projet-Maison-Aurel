-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_014511
-- Ajoute les noms historiques de vues exigés par le cahier.
-- Ne jamais appliquer sur maison_aurel (base active protegee).
BEGIN;

CREATE OR REPLACE VIEW public.v_facture_sejour AS
SELECT * FROM public.v_note_sejour;

CREATE OR REPLACE VIEW public.v_occupation_mensuelle AS
SELECT * FROM public.v_taux_occupation_mensuel;

COMMIT;
