-- Migration additive staging - catalogue public de blanchisserie.
-- Ne supprime ni ne remplace aucune donnée. Les tarifs absents restent à confirmer.
BEGIN;

ALTER TABLE public.article_lavage
  ADD COLUMN IF NOT EXISTS categorie character varying(80),
  ADD COLUMN IF NOT EXISTS details character varying(300);

INSERT INTO public.article_lavage(code, libelle, categorie, details)
VALUES
  ('chemise','Chemise','Chemises et hauts','Vêtement classique'),
  ('chemisier','Chemisier','Chemises et hauts','Vêtement léger'),
  ('t-shirt','T-shirt','Chemises et hauts','Maille jersey'),
  ('polo','Polo','Chemises et hauts','Col polo'),
  ('debardeur','Débardeur','Chemises et hauts','Sans manches'),
  ('sweatshirt','Sweatshirt','Chemises et hauts','Maille coton'),
  ('pantalon','Pantalon','Pantalons et bas','Pantalon classique'),
  ('jean','Jean','Pantalons et bas','Denim'),
  ('short','Short','Pantalons et bas','Short'),
  ('jupe','Jupe','Pantalons et bas','Jupe'),
  ('legging','Legging','Pantalons et bas','Maille extensible'),
  ('veste','Veste','Vestes et costumes','Veste'),
  ('blazer','Blazer','Vestes et costumes','Blazer'),
  ('costume','Costume complet','Vestes et costumes','Pièce supérieure et bas'),
  ('gilet','Gilet','Vestes et costumes','Gilet'),
  ('manteau','Manteau','Vestes et costumes','Manteau'),
  ('impermeable','Imperméable','Vestes et costumes','Imperméable'),
  ('robe','Robe','Robes et tenues','Robe'),
  ('robe-soiree','Robe de soirée','Robes et tenues','Tenue de soirée'),
  ('robe-cocktail','Robe de cocktail','Robes et tenues','Tenue cocktail'),
  ('ensemble','Ensemble','Robes et tenues','Plusieurs pièces coordonnées'),
  ('tenue-traditionnelle','Tenue traditionnelle','Robes et tenues','Tenue traditionnelle'),
  ('pull','Pull','Maille et délicats','Maille'),
  ('cardigan','Cardigan','Maille et délicats','Maille boutonnée'),
  ('gilet-laine','Gilet en laine','Maille et délicats','Laine'),
  ('cachemire','Cachemire','Maille et délicats','Fibre délicate'),
  ('soie','Soie','Maille et délicats','Fibre délicate'),
  ('pyjama','Pyjama','Linge personnel','Tenue de nuit'),
  ('chemise-nuit','Chemise de nuit','Linge personnel','Tenue de nuit'),
  ('sous-vetement','Sous-vêtement','Linge personnel','Linge personnel'),
  ('chaussettes','Chaussettes','Linge personnel','Chaussettes'),
  ('foulard','Foulard','Linge personnel','Accessoire'),
  ('echarpe','Écharpe','Linge personnel','Accessoire'),
  ('cravate','Cravate','Linge personnel','Accessoire')
ON CONFLICT(code) DO UPDATE SET
  libelle=EXCLUDED.libelle,
  categorie=EXCLUDED.categorie,
  details=EXCLUDED.details;

ALTER TABLE public.demande_lavage
  ADD COLUMN IF NOT EXISTS reference_lavage character varying(20),
  ADD COLUMN IF NOT EXISTS preference_retour character varying(20),
  ADD COLUMN IF NOT EXISTS instructions character varying(1500);

ALTER TABLE public.consommer
  ADD COLUMN IF NOT EXISTS traitement_lavage character varying(40),
  ADD COLUMN IF NOT EXISTS preference_retour character varying(20),
  ADD COLUMN IF NOT EXISTS instructions_article character varying(1500);

CREATE UNIQUE INDEX IF NOT EXISTS demande_lavage_reference_uq
  ON public.demande_lavage(reference_lavage)
  WHERE reference_lavage IS NOT NULL;

CREATE SEQUENCE IF NOT EXISTS public.demande_lavage_reference_seq;

CREATE OR REPLACE FUNCTION public.assign_demande_lavage_reference()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.reference_lavage IS NULL THEN
    NEW.reference_lavage := 'BL-' || to_char(current_date,'YYYY') || '-' ||
      lpad(nextval('public.demande_lavage_reference_seq')::text, 3, '0');
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS t_demande_lavage_reference ON public.demande_lavage;
CREATE TRIGGER t_demande_lavage_reference
BEFORE INSERT ON public.demande_lavage
FOR EACH ROW EXECUTE FUNCTION public.assign_demande_lavage_reference();

UPDATE public.demande_lavage d
SET reference_lavage='BL-' || to_char(d.date_demande,'YYYY') || '-' ||
  lpad(nextval('public.demande_lavage_reference_seq')::text,3,'0')
WHERE d.reference_lavage IS NULL;

COMMIT;
