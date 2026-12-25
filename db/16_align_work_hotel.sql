-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_014511
-- Aligne hotel avec le schema cible et les champs consommés par l'API.
-- Ne jamais appliquer sur maison_aurel (base active protegee).
BEGIN;

ALTER TABLE public.hotel
  ADD COLUMN IF NOT EXISTS adresse_source character varying(300),
  ADD COLUMN IF NOT EXISTS telephone_source character varying(50),
  ADD COLUMN IF NOT EXISTS email_source character varying(120),
  ADD COLUMN IF NOT EXISTS devise character varying(10) NOT NULL DEFAULT 'EUR',
  ADD COLUMN IF NOT EXISTS heure_arrivee time without time zone NOT NULL DEFAULT '15:00',
  ADD COLUMN IF NOT EXISTS heure_depart time without time zone NOT NULL DEFAULT '12:00',
  ADD COLUMN IF NOT EXISTS instagram_url character varying(300),
  ADD COLUMN IF NOT EXISTS facebook_url character varying(300),
  ADD COLUMN IF NOT EXISTS linkedin_url character varying(300),
  ADD COLUMN IF NOT EXISTS hero_video_url character varying(300),
  ADD COLUMN IF NOT EXISTS hero_poster_url character varying(300),
  ADD COLUMN IF NOT EXISTS hero_audio_url character varying(300);

COMMIT;
