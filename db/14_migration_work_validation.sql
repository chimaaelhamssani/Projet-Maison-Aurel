-- Migration non destructive (COPIE VALIDATION UNIQUEMENT)
-- Base cible: maison_aurel_work_20261222_014511
-- Source: clone de maison_aurel (active protegee) + alignement vers schema cible db/01_schema.sql
-- Ne jamais appliquer sur maison_aurel (base active protegee).
BEGIN;

CREATE TABLE IF NOT EXISTS public.evenement (
    id_evenement integer NOT NULL,
    id_hotel integer NOT NULL,
    titre character varying(120) NOT NULL,
    description text NOT NULL,
    date_debut date,
    date_fin date,
    capacite integer,
    image_url character varying(300),
    actif boolean DEFAULT true NOT NULL
);
-- Alignement entre les anciennes colonnes (09/11) et les colonnes du schema v8.
ALTER TABLE public.evenement
  ADD COLUMN IF NOT EXISTS id_hotel integer,
  ADD COLUMN IF NOT EXISTS date_debut date,
  ADD COLUMN IF NOT EXISTS date_fin date,
  ADD COLUMN IF NOT EXISTS capacite integer,
  ADD COLUMN IF NOT EXISTS actif boolean;
DO $$ BEGIN
  UPDATE public.evenement SET id_hotel=COALESCE(id_hotel,1);
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='evenement' AND column_name='date_evenement'
  ) THEN
    EXECUTE 'UPDATE public.evenement SET date_debut=COALESCE(date_debut,date_evenement), date_fin=COALESCE(date_fin,date_evenement)';
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='evenement' AND column_name='publie'
  ) THEN
    EXECUTE 'UPDATE public.evenement SET actif=COALESCE(actif,publie)';
  END IF;
  UPDATE public.evenement SET date_fin=COALESCE(date_fin,date_debut), actif=COALESCE(actif,true);
END $$;
ALTER TABLE public.evenement
  ALTER COLUMN id_hotel SET NOT NULL,
  ALTER COLUMN date_debut SET NOT NULL,
  ALTER COLUMN actif SET NOT NULL,
  ALTER COLUMN actif SET DEFAULT true;
CREATE SEQUENCE IF NOT EXISTS public.evenement_id_evenement_seq AS integer START WITH 1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;
DO $$ BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='evenement'
      AND column_name='id_evenement' AND is_identity='NO'
  ) THEN
    ALTER SEQUENCE public.evenement_id_evenement_seq OWNED BY public.evenement.id_evenement;
    ALTER TABLE public.evenement ALTER COLUMN id_evenement SET DEFAULT nextval('public.evenement_id_evenement_seq'::regclass);
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='evenement_pkey') THEN
    ALTER TABLE ONLY public.evenement ADD CONSTRAINT evenement_pkey PRIMARY KEY (id_evenement);
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='evenement_id_hotel_fkey') THEN
    ALTER TABLE ONLY public.evenement ADD CONSTRAINT evenement_id_hotel_fkey FOREIGN KEY (id_hotel) REFERENCES public.hotel(id_hotel);
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.faq (
    id_faq integer NOT NULL,
    question text NOT NULL,
    reponse text NOT NULL,
    categorie character varying(60),
    ordre_affichage integer DEFAULT 0 NOT NULL,
    actif boolean DEFAULT true NOT NULL
);
ALTER TABLE public.faq
  ADD COLUMN IF NOT EXISTS categorie character varying(60),
  ADD COLUMN IF NOT EXISTS ordre_affichage integer;
DO $$ BEGIN
  UPDATE public.faq SET categorie=COALESCE(categorie,'general');
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='faq' AND column_name='ordre'
  ) THEN
    EXECUTE 'UPDATE public.faq SET ordre_affichage=COALESCE(ordre_affichage,ordre)';
  END IF;
  UPDATE public.faq SET ordre_affichage=COALESCE(ordre_affichage,0);
END $$;
ALTER TABLE public.faq
  ALTER COLUMN categorie SET DEFAULT 'general',
  ALTER COLUMN ordre_affichage SET DEFAULT 0,
  ALTER COLUMN ordre_affichage SET NOT NULL;
CREATE SEQUENCE IF NOT EXISTS public.faq_id_faq_seq AS integer START WITH 1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;
DO $$ BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='faq'
      AND column_name='id_faq' AND is_identity='NO'
  ) THEN
    ALTER SEQUENCE public.faq_id_faq_seq OWNED BY public.faq.id_faq;
    ALTER TABLE public.faq ALTER COLUMN id_faq SET DEFAULT nextval('public.faq_id_faq_seq'::regclass);
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='faq_pkey') THEN
    ALTER TABLE ONLY public.faq ADD CONSTRAINT faq_pkey PRIMARY KEY (id_faq);
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS public.otp_request (
    id_otp_request bigint NOT NULL,
    email character varying(120) NOT NULL,
    usage_code character varying(20) NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL
);
CREATE SEQUENCE IF NOT EXISTS public.otp_request_id_otp_request_seq START WITH 1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;
DO $$ BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='otp_request'
      AND column_name='id_otp_request' AND is_identity='NO'
  ) THEN
    ALTER SEQUENCE public.otp_request_id_otp_request_seq OWNED BY public.otp_request.id_otp_request;
    ALTER TABLE public.otp_request ALTER COLUMN id_otp_request SET DEFAULT nextval('public.otp_request_id_otp_request_seq'::regclass);
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='otp_request_pkey') THEN
    ALTER TABLE ONLY public.otp_request ADD CONSTRAINT otp_request_pkey PRIMARY KEY (id_otp_request);
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_otp_request_email_usage_time ON public.otp_request USING btree (email, usage_code, requested_at DESC);

-- Table hero_clip referencee par le code (Public/Admin). Absente de la copie active, presente en validation v8.
CREATE TABLE IF NOT EXISTS public.hero_clip (
    id_hero_clip integer NOT NULL,
    ordre integer NOT NULL,
    titre character varying(120) NOT NULL,
    video_url character varying(300) NOT NULL,
    poster_url character varying(300),
    lien character varying(120),
    duree_s integer DEFAULT 8 NOT NULL,
    actif boolean DEFAULT true NOT NULL
);
CREATE SEQUENCE IF NOT EXISTS public.hero_clip_id_hero_clip_seq AS integer START WITH 1 INCREMENT BY 1 NO MINVALUE NO MAXVALUE CACHE 1;
DO $$ BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='hero_clip'
      AND column_name='id_hero_clip' AND is_identity='NO'
  ) THEN
    ALTER SEQUENCE public.hero_clip_id_hero_clip_seq OWNED BY public.hero_clip.id_hero_clip;
    ALTER TABLE public.hero_clip ALTER COLUMN id_hero_clip SET DEFAULT nextval('public.hero_clip_id_hero_clip_seq'::regclass);
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='hero_clip_pkey') THEN
    ALTER TABLE ONLY public.hero_clip ADD CONSTRAINT hero_clip_pkey PRIMARY KEY (id_hero_clip);
  END IF;
END $$;

-- images_used existe deja sur la copie active; conserve (pas de suppression).

ALTER TABLE public.reservation ADD COLUMN IF NOT EXISTS nb_chambres smallint NOT NULL DEFAULT 1;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='reservation_nb_chambres_check') THEN
    ALTER TABLE public.reservation ADD CONSTRAINT reservation_nb_chambres_check CHECK (nb_chambres >= 1 AND nb_chambres <= 4);
  END IF;
END $$;

-- Fonction transition reservation manquante sur copie (presente schema/v8)
CREATE OR REPLACE FUNCTION public.aurel_verifier_transition_reservation() RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.statut IS DISTINCT FROM OLD.statut THEN
    IF OLD.statut = 'en_attente' AND NEW.statut NOT IN ('confirmee','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    ELSIF OLD.statut = 'confirmee' AND NEW.statut NOT IN ('en_cours','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    ELSIF OLD.statut = 'en_cours' AND NEW.statut NOT IN ('terminee','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    ELSIF OLD.statut IN ('terminee','annulee') THEN
      RAISE EXCEPTION 'Transition reservation invalide: % -> %', OLD.statut, NEW.statut;
    END IF;
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS t_verifier_transition_reservation ON public.reservation;
CREATE TRIGGER t_verifier_transition_reservation BEFORE INSERT OR UPDATE OF statut ON public.reservation FOR EACH ROW EXECUTE FUNCTION public.aurel_verifier_transition_reservation();

COMMIT;
