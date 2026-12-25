-- Maison Aurel - migration additive pour les réservations de repas et la blanchisserie.
-- Les données existantes sont conservées. Les contraintes existantes sont remplacées
-- uniquement pour autoriser les nouveaux statuts de blanchisserie.

BEGIN;

CREATE TABLE IF NOT EXISTS public.article_lavage (
  id_article integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code character varying(40) UNIQUE NOT NULL,
  libelle character varying(120) NOT NULL,
  actif boolean NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS public.tarif_lavage (
  id_article integer NOT NULL REFERENCES public.article_lavage(id_article),
  id_service integer NOT NULL REFERENCES public.service(id_service),
  prix numeric(8,2) NOT NULL CHECK (prix >= 0),
  express_supplement numeric(8,2) NOT NULL DEFAULT 0 CHECK (express_supplement >= 0),
  PRIMARY KEY (id_article, id_service)
);

CREATE TABLE IF NOT EXISTS public.demande_lavage (
  id_commande uuid PRIMARY KEY,
  num_sejour integer NOT NULL REFERENCES public.sejour(num_sejour),
  id_client integer NOT NULL REFERENCES public.client(id_client),
  date_collecte timestamp,
  date_retour timestamp,
  num_chambre integer,
  instructions character varying(1500),
  express boolean NOT NULL DEFAULT false,
  statut character varying(15) NOT NULL DEFAULT 'demandee',
  total_pieces integer NOT NULL DEFAULT 0 CHECK (total_pieces >= 0),
  total_prix numeric(10,2) NOT NULL DEFAULT 0 CHECK (total_prix >= 0),
  date_demande timestamp NOT NULL DEFAULT now(),
  date_modification timestamp NOT NULL DEFAULT now(),
  CONSTRAINT demande_lavage_statut_check CHECK (
    statut IN ('demandee','collectee','en_cours','prete','livree','annulee')
  ),
  CONSTRAINT demande_lavage_dates_check CHECK (
    date_collecte IS NULL OR date_retour IS NULL OR date_retour > date_collecte
  )
);

ALTER TABLE public.consommer
  ADD COLUMN IF NOT EXISTS id_article_lavage integer;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname='consommer_id_article_lavage_fkey'
      AND conrelid='public.consommer'::regclass
  ) THEN
    ALTER TABLE public.consommer
      ADD CONSTRAINT consommer_id_article_lavage_fkey
      FOREIGN KEY (id_article_lavage) REFERENCES public.article_lavage(id_article);
  END IF;
END $$;

INSERT INTO public.demande_lavage(
  id_commande,num_sejour,id_client,date_collecte,date_retour,num_chambre,
  instructions,express,statut,total_pieces,total_prix,date_demande,date_modification)
SELECT c.id_commande,sj.num_sejour,r.id_client,NULL,NULL,r.num_chambre,NULL,
       bool_or(c.express),
       CASE
         WHEN bool_or(c.statut='annulee') THEN 'annulee'
         WHEN bool_or(c.statut='livree') THEN 'livree'
         WHEN bool_or(c.statut='prete') THEN 'prete'
         WHEN bool_or(c.statut IN ('lavage','sechage','repassage')) THEN 'en_cours'
         WHEN bool_or(c.statut='recue') THEN 'collectee'
         ELSE 'demandee'
       END,
       sum(c.quantite),
       sum(c.quantite*c.prix_applique),
       min(c.date_heure),
       min(c.date_heure)
FROM public.consommer c
JOIN public.sejour sj USING(num_sejour)
JOIN public.reservation r USING(num_reservation)
WHERE c.type_flux='blanchisserie' AND c.id_commande IS NOT NULL
GROUP BY c.id_commande,sj.num_sejour,r.id_client,r.num_chambre
ON CONFLICT(id_commande) DO NOTHING;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname='consommer_id_commande_fkey'
      AND conrelid='public.consommer'::regclass
  ) THEN
    ALTER TABLE public.consommer
      ADD CONSTRAINT consommer_id_commande_fkey
      FOREIGN KEY (id_commande) REFERENCES public.demande_lavage(id_commande);
  END IF;
END $$;

ALTER TABLE public.consommer DROP CONSTRAINT IF EXISTS ck_consommer_statut_flux;
ALTER TABLE public.consommer ADD CONSTRAINT ck_consommer_statut_flux CHECK (
  ((type_flux='consommation' AND statut IN ('demandee','en_cours','livree','annulee'))
   OR (type_flux='demande_service' AND statut IN ('demandee','confirmee','refusee','en_cours','realisee','annulee'))
   OR (type_flux='blanchisserie' AND statut IN (
      'demandee','recue','collectee','lavage','sechage','repassage','en_cours','prete','livree','annulee'
   ))
  )
);

INSERT INTO public.article_lavage(code,libelle)
VALUES
  ('chemise','Chemise'),
  ('pantalon','Pantalon'),
  ('costume','Costume'),
  ('robe','Robe'),
  ('veste','Veste'),
  ('linge_de_corps','Linge de corps')
ON CONFLICT(code) DO NOTHING;

UPDATE public.service SET libelle='Lavage (pièce)' WHERE id_service=6;
UPDATE public.service SET libelle='Repassage (pièce)' WHERE id_service=5;
UPDATE public.service SET libelle='Nettoyage à sec (pièce)' WHERE id_service=14;

INSERT INTO public.tarif_lavage(id_article,id_service,prix,express_supplement)
SELECT a.id_article,s.id_service,t.prix,t.express
FROM (VALUES
  ('chemise','Lavage (pièce)',5.00,2.00),
  ('chemise','Repassage (pièce)',7.00,2.00),
  ('chemise','Nettoyage à sec (pièce)',12.00,3.00),
  ('pantalon','Lavage (pièce)',6.00,2.00),
  ('pantalon','Repassage (pièce)',8.00,2.00),
  ('pantalon','Nettoyage à sec (pièce)',14.00,3.00),
  ('costume','Lavage (pièce)',10.00,3.00),
  ('costume','Repassage (pièce)',12.00,3.00),
  ('costume','Nettoyage à sec (pièce)',18.00,4.00),
  ('robe','Lavage (pièce)',8.00,2.00),
  ('robe','Repassage (pièce)',10.00,2.00),
  ('robe','Nettoyage à sec (pièce)',16.00,4.00),
  ('veste','Lavage (pièce)',9.00,2.00),
  ('veste','Repassage (pièce)',11.00,2.00),
  ('veste','Nettoyage à sec (pièce)',17.00,4.00),
  ('linge_de_corps','Lavage (pièce)',4.00,1.50),
  ('linge_de_corps','Repassage (pièce)',5.00,1.50),
  ('linge_de_corps','Nettoyage à sec (pièce)',9.00,2.50)
) AS t(article_code,service_libelle,prix,express)
JOIN public.article_lavage a ON a.code=t.article_code
JOIN public.service s ON s.libelle=t.service_libelle AND s.type_service='blanchisserie'
ON CONFLICT(id_article,id_service) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.restaurant_parametre (
  lieu character varying(20) PRIMARY KEY,
  heure_ouverture time NOT NULL,
  heure_fermeture time NOT NULL,
  capacite integer NOT NULL CHECK (capacite > 0),
  duree_minutes integer NOT NULL CHECK (duree_minutes > 0),
  actif boolean NOT NULL DEFAULT true,
  CONSTRAINT restaurant_parametre_lieu_check CHECK (lieu IN ('restaurant','bar','chambre'))
);

INSERT INTO public.restaurant_parametre(lieu,heure_ouverture,heure_fermeture,capacite,duree_minutes)
VALUES
  ('restaurant','12:00','22:30',40,120),
  ('bar','12:00','23:00',20,90),
  ('chambre','07:00','22:30',1,60)
ON CONFLICT(lieu) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.reservation_restaurant (
  id_reservation_restaurant integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id_client integer NOT NULL REFERENCES public.client(id_client),
  num_sejour integer REFERENCES public.sejour(num_sejour),
  lieu character varying(20) NOT NULL,
  date_reservation date NOT NULL,
  heure_reservation time NOT NULL,
  nb_personnes smallint NOT NULL CHECK (nb_personnes BETWEEN 1 AND 12),
  allergies character varying(600),
  remarques character varying(1500),
  statut character varying(15) NOT NULL DEFAULT 'demandee',
  total_precommande numeric(10,2) NOT NULL DEFAULT 0 CHECK (total_precommande >= 0),
  date_creation timestamp NOT NULL DEFAULT now(),
  date_modification timestamp NOT NULL DEFAULT now(),
  CONSTRAINT reservation_restaurant_lieu_check CHECK (lieu IN ('restaurant','bar','chambre')),
  CONSTRAINT reservation_restaurant_statut_check CHECK (
    statut IN ('demandee','confirmee','annulee','terminee')
  )
);

CREATE TABLE IF NOT EXISTS public.reservation_restaurant_article (
  id_reservation_restaurant_article integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id_reservation_restaurant integer NOT NULL REFERENCES public.reservation_restaurant(id_reservation_restaurant),
  id_carte_item integer NOT NULL REFERENCES public.carte_item(id_item),
  quantite smallint NOT NULL CHECK (quantite > 0),
  prix_applique numeric(8,2) NOT NULL CHECK (prix_applique >= 0),
  total numeric(10,2) NOT NULL CHECK (total >= 0),
  actif boolean NOT NULL DEFAULT true
);

CREATE INDEX IF NOT EXISTS idx_reservation_restaurant_client_date
  ON public.reservation_restaurant(id_client,date_reservation);
CREATE INDEX IF NOT EXISTS idx_reservation_restaurant_lieu_date
  ON public.reservation_restaurant(lieu,date_reservation,heure_reservation);
CREATE INDEX IF NOT EXISTS idx_demande_lavage_sejour
  ON public.demande_lavage(num_sejour);
CREATE INDEX IF NOT EXISTS idx_demande_lavage_client
  ON public.demande_lavage(id_client);

COMMIT;
