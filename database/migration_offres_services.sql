BEGIN;

ALTER TABLE public.offre
  ADD COLUMN IF NOT EXISTS type_offre varchar(20) NOT NULL DEFAULT 'chambre'
    CHECK (type_offre IN ('chambre', 'spa', 'restaurant_bar', 'blanchisserie'));

ALTER TABLE public.reservation_spa
  ADD COLUMN IF NOT EXISTS id_offre integer REFERENCES public.offre(id_offre),
  ADD COLUMN IF NOT EXISTS montant_brut numeric(10,2) NOT NULL DEFAULT 0 CHECK (montant_brut >= 0),
  ADD COLUMN IF NOT EXISTS montant_remise numeric(10,2) NOT NULL DEFAULT 0 CHECK (montant_remise >= 0);

ALTER TABLE public.reservation_restaurant
  ADD COLUMN IF NOT EXISTS id_offre integer REFERENCES public.offre(id_offre),
  ADD COLUMN IF NOT EXISTS id_service_precommande integer REFERENCES public.service(id_service),
  ADD COLUMN IF NOT EXISTS quantite_precommande smallint NOT NULL DEFAULT 0 CHECK (quantite_precommande >= 0),
  ADD COLUMN IF NOT EXISTS montant_brut numeric(10,2) NOT NULL DEFAULT 0 CHECK (montant_brut >= 0),
  ADD COLUMN IF NOT EXISTS montant_remise numeric(10,2) NOT NULL DEFAULT 0 CHECK (montant_remise >= 0);

ALTER TABLE public.demande_lavage
  ADD COLUMN IF NOT EXISTS id_offre integer REFERENCES public.offre(id_offre),
  ADD COLUMN IF NOT EXISTS montant_remise numeric(10,2) NOT NULL DEFAULT 0 CHECK (montant_remise >= 0);

ALTER TABLE public.consommer
  ADD COLUMN IF NOT EXISTS id_offre integer REFERENCES public.offre(id_offre),
  ADD COLUMN IF NOT EXISTS id_reservation_spa integer REFERENCES public.reservation_spa(id_reservation_spa),
  ADD COLUMN IF NOT EXISTS id_reservation_restaurant integer
    REFERENCES public.reservation_restaurant(id_reservation_restaurant);

UPDATE public.offre
SET code_offre = CASE code_offre
      WHEN 'DEMO_PRESTIGE' THEN 'PRESTIGE27'
      WHEN 'DEMO_GOURMAND' THEN 'SAVEURS27'
      WHEN 'DEMO_BIENETRE' THEN 'BIENETREDECOUV27'
      WHEN 'DEMO_SUITE' THEN 'SUITEDECOUVERTE27'
      WHEN 'DEMO_BALCON' THEN 'BALCON27'
      WHEN 'DEMO_TERRASSE' THEN 'TERRASSE27'
      WHEN 'DEMO_LONG' THEN 'LONGSEJOUR27'
      ELSE code_offre
    END
WHERE code_offre LIKE 'DEMO\_%' ESCAPE '\';

UPDATE public.offre
SET type_offre = CASE code_offre
      WHEN 'SAVEURS27' THEN 'restaurant_bar'
      WHEN 'FIDELITE_500' THEN 'restaurant_bar'
      WHEN 'FIDELITE_1200' THEN 'spa'
      WHEN 'LINGE5' THEN 'blanchisserie'
      ELSE 'chambre'
    END
WHERE type_offre IS DISTINCT FROM CASE code_offre
      WHEN 'SAVEURS27' THEN 'restaurant_bar'
      WHEN 'FIDELITE_500' THEN 'restaurant_bar'
      WHEN 'FIDELITE_1200' THEN 'spa'
      WHEN 'LINGE5' THEN 'blanchisserie'
      ELSE 'chambre'
    END;

COMMIT;
