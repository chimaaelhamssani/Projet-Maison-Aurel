-- Migration proposée pour l'espace client MAISON AUREL.
-- À appliquer uniquement après validation sur la base de test.

CREATE TABLE IF NOT EXISTS public.notification_client (
  id_notification bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id_client integer NOT NULL,
  type_notification varchar(30) NOT NULL,
  titre varchar(150) NOT NULL,
  message varchar(1000) NOT NULL,
  lien varchar(255),
  lue boolean NOT NULL DEFAULT false,
  date_creation timestamptz NOT NULL DEFAULT now(),
  date_lecture timestamptz,
  entite varchar(30),
  id_entite varchar(60),
  CONSTRAINT fk_notification_client_client
    FOREIGN KEY (id_client) REFERENCES public.client(id_client) ON DELETE CASCADE,
  CONSTRAINT ck_notification_client_type
    CHECK (type_notification IN (
      'reservation','paiement','facture','sejour','restaurant','spa',
      'blanchisserie','reclamation','avis','offre','compte','systeme'
    ))
);

CREATE INDEX IF NOT EXISTS idx_notification_client_client_date
  ON public.notification_client(id_client, date_creation DESC);

CREATE INDEX IF NOT EXISTS idx_notification_client_client_lue
  ON public.notification_client(id_client, lue, date_creation DESC);
