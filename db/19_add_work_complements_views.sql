-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_014511
-- Ajoute les noms de vues exigés par le cahier des charges.
-- Ne jamais appliquer sur maison_aurel (base active protegee).
BEGIN;

CREATE OR REPLACE VIEW public.v_reste_a_payer AS
SELECT num_sejour, num_reservation, montant_nuitees, montant_services,
       taxe_sejour, total_ttc, deja_paye, reste_a_payer
FROM public.v_note_sejour;

CREATE OR REPLACE VIEW public.v_ca_par_service AS
SELECT id_service, libelle, type_service, chiffre_affaires
FROM public.v_ca_service;

COMMIT;
