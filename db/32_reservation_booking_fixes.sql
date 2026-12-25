-- Migration additive pour les reservations restaurant et spa.
-- A executer sur la base configuree par backend/src/main/resources/application.properties
-- (maison_aurel_propre_20261222_2245 par defaut). Aucune reservation n'est supprimee.

BEGIN;

ALTER TABLE public.reservation_restaurant
  ADD COLUMN IF NOT EXISTS id_offre integer REFERENCES public.offre(id_offre);

ALTER TABLE public.reservation_spa
  ALTER COLUMN num_sejour DROP NOT NULL,
  ADD COLUMN IF NOT EXISTS id_offre integer REFERENCES public.offre(id_offre),
  ADD COLUMN IF NOT EXISTS montant_brut numeric(10,2) NOT NULL DEFAULT 0 CHECK (montant_brut >= 0),
  ADD COLUMN IF NOT EXISTS montant_remise numeric(10,2) NOT NULL DEFAULT 0 CHECK (montant_remise >= 0);

COMMIT;
