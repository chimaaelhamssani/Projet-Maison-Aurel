-- Migration additive pour les réservations de soins spa.
-- Les demandes existantes dans consommer sont copiées, sans suppression.

BEGIN;

CREATE TABLE IF NOT EXISTS public.spa_parametre (
  id_service integer PRIMARY KEY REFERENCES public.service(id_service),
  duree_minutes smallint NOT NULL CHECK (duree_minutes > 0),
  heure_ouverture time NOT NULL,
  heure_fermeture time NOT NULL,
  capacite smallint NOT NULL CHECK (capacite > 0),
  est_exemple boolean NOT NULL DEFAULT true,
  conditions character varying(600),
  CONSTRAINT spa_parametre_horaires_check CHECK (heure_fermeture > heure_ouverture)
);

CREATE TABLE IF NOT EXISTS public.reservation_spa (
  id_reservation_spa integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id_client integer NOT NULL REFERENCES public.client(id_client),
  num_sejour integer NOT NULL REFERENCES public.sejour(num_sejour),
  id_service integer NOT NULL REFERENCES public.service(id_service),
  date_heure timestamp NOT NULL,
  nb_personnes smallint NOT NULL CHECK (nb_personnes BETWEEN 1 AND 12),
  statut character varying(15) NOT NULL DEFAULT 'demandee',
  date_creation timestamp NOT NULL DEFAULT now(),
  date_modification timestamp NOT NULL DEFAULT now(),
  CONSTRAINT reservation_spa_statut_check CHECK (
    statut IN ('demandee','confirmee','en_cours','terminee','annulee')
  )
);

INSERT INTO public.spa_parametre(
  id_service,duree_minutes,heure_ouverture,heure_fermeture,capacite,est_exemple,conditions)
SELECT
  id_service,
  CASE
    WHEN libelle ILIKE '%50 min%' THEN 50
    WHEN libelle ILIKE '%60 min%' THEN 60
    ELSE 60
  END,
  TIME '08:00',
  TIME '20:00',
  6,
  true,
  'Paramètres d’exemple à confirmer par l’hôtel.'
FROM public.service
WHERE type_service='spa' AND disponible
ON CONFLICT(id_service) DO NOTHING;

INSERT INTO public.reservation_spa(
  id_client,num_sejour,id_service,date_heure,nb_personnes,statut,date_creation,date_modification)
SELECT
  r.id_client,c.num_sejour,c.id_service,c.date_heure,c.quantite,
  CASE c.statut
    WHEN 'confirmee' THEN 'confirmee'
    WHEN 'en_cours' THEN 'en_cours'
    WHEN 'realisee' THEN 'terminee'
    WHEN 'annulee' THEN 'annulee'
    WHEN 'refusee' THEN 'annulee'
    ELSE 'demandee'
  END,
  c.date_heure,c.date_heure
FROM public.consommer c
JOIN public.sejour sj USING(num_sejour)
JOIN public.reservation r USING(num_reservation)
JOIN public.service s USING(id_service)
WHERE c.type_flux='demande_service' AND s.type_service='spa';

CREATE INDEX IF NOT EXISTS idx_reservation_spa_client
  ON public.reservation_spa(id_client,date_heure);
CREATE INDEX IF NOT EXISTS idx_reservation_spa_service_date
  ON public.reservation_spa(id_service,date_heure);

COMMIT;
