-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_014511
-- Aligne la capacité des catégories avec le schéma cible (1 à 8).
-- Ne jamais appliquer sur maison_aurel (base active protegee).
BEGIN;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM public.categorie_chambre
    WHERE capacite < 1 OR capacite > 8
  ) THEN
    RAISE EXCEPTION 'Migration impossible: une categorie contient une capacite hors 1..8';
  END IF;

  ALTER TABLE public.categorie_chambre
    DROP CONSTRAINT IF EXISTS categorie_chambre_capacite_check;
  ALTER TABLE public.categorie_chambre
    ADD CONSTRAINT categorie_chambre_capacite_check
    CHECK (capacite >= 1 AND capacite <= 8);
END $$;

COMMIT;
