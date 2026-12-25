-- Catalogue complet de blanchisserie : additif, idempotent, sans suppression.
BEGIN;

ALTER TABLE public.article_lavage
  ADD COLUMN IF NOT EXISTS categorie character varying(80),
  ADD COLUMN IF NOT EXISTS details character varying(300);

INSERT INTO public.article_lavage(code,libelle,categorie) VALUES
('chemise','Chemise','Chemises et hauts'),('chemisier','Chemisier','Chemises et hauts'),
('t-shirt','T-shirt','Chemises et hauts'),('polo','Polo','Chemises et hauts'),
('debardeur','Débardeur','Chemises et hauts'),('sweatshirt','Sweatshirt','Chemises et hauts'),
('pantalon','Pantalon','Pantalons et bas'),('jean','Jean','Pantalons et bas'),
('short','Short','Pantalons et bas'),('jupe','Jupe','Pantalons et bas'),
('legging','Legging','Pantalons et bas'),('veste','Veste','Vestes et costumes'),
('blazer','Blazer','Vestes et costumes'),('costume','Costume complet','Vestes et costumes'),
('gilet','Gilet','Vestes et costumes'),('manteau','Manteau','Vestes et costumes'),
('impermeable','Imperméable','Vestes et costumes'),('robe','Robe','Robes et tenues'),
('robe-soiree','Robe de soirée','Robes et tenues'),('robe-cocktail','Robe de cocktail','Robes et tenues'),
('ensemble','Ensemble','Robes et tenues'),('tenue-traditionnelle','Tenue traditionnelle','Robes et tenues'),
('pull','Pull','Maille et délicats'),('cardigan','Cardigan','Maille et délicats'),
('gilet-laine','Gilet en laine','Maille et délicats'),('cachemire','Cachemire','Maille et délicats'),
('soie','Soie','Maille et délicats'),('pyjama','Pyjama','Linge personnel'),
('chemise-nuit','Chemise de nuit','Linge personnel'),('sous-vetement','Sous-vêtement','Linge personnel'),
('chaussettes','Chaussettes','Linge personnel'),('foulard','Foulard','Linge personnel'),
('echarpe','Écharpe','Linge personnel'),('cravate','Cravate','Linge personnel'),
('lingerie','Lingerie fine','Linge personnel')
ON CONFLICT(code) DO UPDATE SET
  libelle=EXCLUDED.libelle, categorie=EXCLUDED.categorie, actif=true;

INSERT INTO public.service(id_service,id_hotel,libelle,type_service,prix_unitaire,disponible,image_url)
SELECT nextval('public.service_id_service_seq'),1,'Lavage et repassage (pièce)','blanchisserie',9.00,true,
       'https://images.unsplash.com/photo-1758279744970-b32360a5e907?auto=format&fit=crop&w=1400&q=80'
WHERE NOT EXISTS (
  SELECT 1 FROM public.service WHERE type_service='blanchisserie' AND libelle='Lavage et repassage (pièce)'
);

-- Tarifs de démonstration : base par catégorie + supplément de traitement.
INSERT INTO public.tarif_lavage(id_article,id_service,prix,express_supplement)
SELECT a.id_article, s.id_service,
  CASE a.categorie
    WHEN 'Chemises et hauts' THEN 5.00
    WHEN 'Pantalons et bas' THEN 6.00
    WHEN 'Vestes et costumes' THEN 9.00
    WHEN 'Robes et tenues' THEN 8.00
    WHEN 'Maille et délicats' THEN 6.00
    ELSE 4.00
  END
  + CASE s.libelle
      WHEN 'Lavage (pièce)' THEN 0.00
      WHEN 'Repassage (pièce)' THEN 2.00
      WHEN 'Lavage et repassage (pièce)' THEN 4.00
      WHEN 'Nettoyage à sec (pièce)' THEN 7.00
      ELSE 0.00
    END,
  CASE WHEN s.libelle='Nettoyage à sec (pièce)' THEN 3.00 ELSE 2.00 END
FROM public.article_lavage a
CROSS JOIN public.service s
WHERE a.actif AND s.disponible AND s.type_service='blanchisserie'
  AND s.libelle IN ('Lavage (pièce)','Repassage (pièce)','Lavage et repassage (pièce)','Nettoyage à sec (pièce)')
ON CONFLICT(id_article,id_service) DO NOTHING;

-- Garantit le tarif demandé sans toucher aux autres tarifs existants.
UPDATE public.tarif_lavage t SET prix=5.00
FROM public.article_lavage a, public.service s
WHERE t.id_article=a.id_article AND t.id_service=s.id_service
  AND a.code='chemise' AND s.libelle='Lavage (pièce)';

-- Le prix est toujours relu dans tarif_lavage pour un article identifié.
CREATE OR REPLACE FUNCTION public.trg_consommation()
RETURNS trigger LANGUAGE plpgsql AS $function$
DECLARE
  v_type_service VARCHAR(20);
  v_prix NUMERIC(8,2);
  v_tarif NUMERIC(8,2);
BEGIN
  IF NOT EXISTS (SELECT 1 FROM sejour WHERE num_sejour=NEW.num_sejour AND date_checkout IS NULL) THEN
    RAISE EXCEPTION 'Séjour clôturé ou inexistant : consommation refusée';
  END IF;
  SELECT type_service, prix_unitaire INTO v_type_service, v_prix
  FROM service WHERE id_service=NEW.id_service AND disponible;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Service indisponible ou introuvable';
  END IF;
  IF NEW.type_flux='blanchisserie' THEN
    IF v_type_service <> 'blanchisserie' OR NEW.id_commande IS NULL
       OR length(trim(coalesce(NEW.article,''))) = 0 THEN
      RAISE EXCEPTION 'Une ligne de blanchisserie exige un service, une commande et un article';
    END IF;
    IF NEW.statut='demandee' THEN NEW.statut := 'recue'; END IF;
    IF NEW.id_article_lavage IS NOT NULL THEN
      SELECT t.prix INTO v_tarif FROM tarif_lavage t
      WHERE t.id_article=NEW.id_article_lavage AND t.id_service=NEW.id_service;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Tarif de blanchisserie introuvable pour cet article et ce traitement';
      END IF;
      v_prix := v_tarif;
    END IF;
    NEW.prix_applique := v_prix * CASE WHEN NEW.express THEN 1.5 ELSE 1 END;
    PERFORM pg_advisory_xact_lock(hashtext(NEW.id_commande::text));
    IF EXISTS (SELECT 1 FROM consommer c WHERE c.id_commande=NEW.id_commande
               AND (c.num_sejour<>NEW.num_sejour OR c.express<>NEW.express)) THEN
      RAISE EXCEPTION 'Les lignes d''une commande doivent partager séjour et option express';
    END IF;
  ELSE
    IF NEW.id_commande IS NOT NULL OR NEW.express OR NEW.article IS NOT NULL THEN
      RAISE EXCEPTION 'Les champs de commande sont réservés à la blanchisserie';
    END IF;
    IF NEW.prix_applique IS NULL THEN NEW.prix_applique := v_prix; END IF;
  END IF;
  RETURN NEW;
END $function$;
COMMIT;
