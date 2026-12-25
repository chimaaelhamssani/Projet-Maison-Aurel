SET search_path = public, pg_catalog;

-- Colonnes configuration hero (video + audio) sur l'hotel
ALTER TABLE public.hotel
  ADD COLUMN IF NOT EXISTS hero_video_url character varying(300),
  ADD COLUMN IF NOT EXISTS hero_poster_url character varying(300),
  ADD COLUMN IF NOT EXISTS hero_audio_url character varying(300);

-- ============================================================
-- 1. Images categorie_chambre (10) - URLs Unsplash verifiees HTTP 200
-- ============================================================
UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1685592437742-3b56edb46b15?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 1;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1760573776062-7d2a7baeb49d?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 2;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1611892440504-42a792e24d32?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 3;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1651804279611-a0b8b4bdb4f4?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 4;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1702014859878-5d4743176d28?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 5;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1784720845648-a79a9ba6d16d?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 6;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1652161854125-1f5289c13eac?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 7;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1784720845648-a79a9ba6d16d?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 8;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1652161854125-1f5289c13eac?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 9;

UPDATE public.categorie_chambre
SET image_url = 'https://images.unsplash.com/photo-1702014859878-5d4743176d28?auto=format&fit=crop&w=1400&q=80'
WHERE id_categorie = 10;

-- Remplacement des noms [DÉMO] par des noms definitifs
UPDATE public.categorie_chambre
SET libelle = 'Chambre Executive', description = 'Chambre lumineuse aux lignes sobres, avec espace de travail, lit King et équipements de confort.'
WHERE id_categorie = 6 AND libelle LIKE '%[DÉMO]%';

UPDATE public.categorie_chambre
SET libelle = 'Chambre Premium', description = 'Chambre de belle superficie, au décor contemporain, avec lit King et éclairage d ambiance.'
WHERE id_categorie = 7 AND libelle LIKE '%[DÉMO]%';

UPDATE public.categorie_chambre
SET libelle = 'Chambre avec Balcon', description = 'Chambre avec balcon privatif, grandes ouvertures et lit double, pensée pour un séjour à deux.'
WHERE id_categorie = 8 AND libelle LIKE '%[DÉMO]%';

UPDATE public.categorie_chambre
SET libelle = 'Chambre avec Terrasse', description = 'Chambre avec terrasse privative, lit King et espace de détente intérieur.'
WHERE id_categorie = 9 AND libelle LIKE '%[DÉMO]%';

UPDATE public.categorie_chambre
SET libelle = 'Suite Prestige', description = 'Suite avec chambre et salon, lit à baldaquin et couchage complémentaire pour accueillir jusqu à trois personnes.'
WHERE id_categorie = 10 AND libelle LIKE '%[DÉMO]%';

-- ============================================================
-- 2. Images chambre (24) - reuse image de la categorie parente
-- ============================================================
UPDATE public.chambre ch
SET image_url = c.image_url
FROM public.categorie_chambre c
WHERE ch.id_categorie = c.id_categorie
  AND ch.image_url IS NULL;

-- ============================================================
-- 3. Images service (15) - URLs Unsplash verifiees HTTP 200
-- ============================================================
UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1641924676578-ed2792eb24de?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 1; -- Petit-déjeuner

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1687877465639-80d9ff030890?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 2; -- Dîner trois plats

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1700522924565-9fad1c05469e?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 3; -- Soin du corps 60 min

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1639162906614-0603b0ae95fd?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 4; -- Accès spa

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1740684589228-54b6fba08985?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 5; -- Pressing

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1758279744970-b32360a5e907?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 6; -- Repassage express

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1675125530909-15213f01a9e1?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 7; -- Room service

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1771775751121-3091d79073d4?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 8; -- Transfert aéroport

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1641924676578-ed2792eb24de?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 9; -- Démo — Brunch parisien

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1675125530909-15213f01a9e1?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 10; -- Démo — Petit-déjeuner

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1722477936580-84aa10762b0b?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 11; -- Démo — Dîner trois plats

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1700522924565-9fad1c05469e?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 12; -- Démo — Accès spa

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1639162906614-0603b0ae95fd?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 13; -- Démo — Soin du visage 50 min

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1758279744970-b32360a5e907?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 14; -- Démo — Nettoyage à sec express

UPDATE public.service
SET image_url = 'https://images.unsplash.com/photo-1641924676578-ed2792eb24de?auto=format&fit=crop&w=1400&q=80'
WHERE id_service = 15; -- Démo — Petit-déjeuner en chambre

-- Remplacement des noms Démo — par des noms definitifs
UPDATE public.service SET libelle = 'Brunch parisien' WHERE id_service = 9;
UPDATE public.service SET libelle = 'Petit-déjeuner continental' WHERE id_service = 10;
UPDATE public.service SET libelle = 'Dîner trois plats signature' WHERE id_service = 11;
UPDATE public.service SET libelle = 'Accès spa illimité' WHERE id_service = 12;
UPDATE public.service SET libelle = 'Soin du visage 50 min' WHERE id_service = 13;
UPDATE public.service SET libelle = 'Nettoyage à sec express' WHERE id_service = 14;
UPDATE public.service SET libelle = 'Petit-déjeuner en chambre' WHERE id_service = 15;

-- ============================================================
-- 4. Images forfait (6) - URLs Unsplash verifiees HTTP 200
-- ============================================================
UPDATE public.forfait
SET image_url = 'https://images.unsplash.com/photo-1700522924565-9fad1c05469e?auto=format&fit=crop&w=1400&q=80'
WHERE id_forfait = 1; -- Renaissance

UPDATE public.forfait
SET image_url = 'https://images.unsplash.com/photo-1687877465639-80d9ff030890?auto=format&fit=crop&w=1400&q=80'
WHERE id_forfait = 2; -- Parenthèse à deux

UPDATE public.forfait
SET image_url = 'https://images.unsplash.com/photo-1740684589228-54b6fba08985?auto=format&fit=crop&w=1400&q=80'
WHERE id_forfait = 3; -- Démo — Escapade bien-être

UPDATE public.forfait
SET image_url = 'https://images.unsplash.com/photo-1675125530909-15213f01a9e1?auto=format&fit=crop&w=1400&q=80'
WHERE id_forfait = 4; -- Démo — Séjour gourmand

UPDATE public.forfait
SET image_url = 'https://images.unsplash.com/photo-1685592437742-3b56edb46b15?auto=format&fit=crop&w=1400&q=80'
WHERE id_forfait = 5; -- Démo — Parenthèse en suite

UPDATE public.forfait
SET image_url = 'https://images.unsplash.com/photo-1760573776062-7d2a7baeb49d?auto=format&fit=crop&w=1400&q=80'
WHERE id_forfait = 6; -- Démo — Séjour long

-- Remplacement des noms Démo — par des noms definitifs
UPDATE public.forfait SET libelle = 'Escapade bien-être' WHERE id_forfait = 3;
UPDATE public.forfait SET libelle = 'Séjour gourmand' WHERE id_forfait = 4;
UPDATE public.forfait SET libelle = 'Parenthèse en suite' WHERE id_forfait = 5;
UPDATE public.forfait SET libelle = 'Séjour long' WHERE id_forfait = 6;

UPDATE public.forfait SET description = 'Accès spa et soin du corps pour une parenthèse détente.' WHERE id_forfait = 3;
UPDATE public.forfait SET description = 'Deux petits-déjeuners et un dîner pour un séjour gourmand.' WHERE id_forfait = 4;
UPDATE public.forfait SET description = 'Brunch et accès spa pour deux personnes dans une suite.' WHERE id_forfait = 5;
UPDATE public.forfait SET description = 'Petit-déjeuner en chambre et pressing pour les séjours prolongés.' WHERE id_forfait = 6;

-- ============================================================
-- 5. Images offre (10) - URLs Unsplash verifiees HTTP 200
-- ============================================================
UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1758193783649-13371d7fb8dd?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 1; -- RENAISSANCE

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1759038086832-795644825e3a?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 2; -- NOEL26

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1758279744970-b32360a5e907?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 3; -- LINGE5

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1784720845648-a79a9ba6d16d?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 4; -- DEMO_BIENETRE

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1687877465639-80d9ff030890?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 5; -- DEMO_GOURMAND

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1702014859878-5d4743176d28?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 6; -- DEMO_SUITE

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1651804279611-a0b8b4bdb4f4?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 7; -- DEMO_BALCON

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1611892440504-42a792e24d32?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 8; -- DEMO_TERRASSE

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1652161854125-1f5289c13eac?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 9; -- DEMO_LONG

UPDATE public.offre
SET image_url = 'https://images.unsplash.com/photo-1700522924565-9fad1c05469e?auto=format&fit=crop&w=1400&q=80'
WHERE id_offre = 10; -- DEMO_PRESTIGE

-- Remplacement des noms Démo — par des noms definitifs
UPDATE public.offre SET titre = 'Parenthèse bien-être', description = 'Remise sur une sélection de séjours bien-être.' WHERE code_offre = 'DEMO_BIENETRE';
UPDATE public.offre SET titre = 'Escapade gourmande', description = 'Offre associée aux prestations de restauration de la maison.' WHERE code_offre = 'DEMO_GOURMAND';
UPDATE public.offre SET titre = 'Séjour en suite', description = 'Promotion pour illustrer le parcours de réservation en suite.' WHERE code_offre = 'DEMO_SUITE';
UPDATE public.offre SET titre = 'Séjour avec balcon', description = 'Offre sur une catégorie avec balcon privatif.' WHERE code_offre = 'DEMO_BALCON';
UPDATE public.offre SET titre = 'Séjour terrasse', description = 'Promotion sur une catégorie avec terrasse privative.' WHERE code_offre = 'DEMO_TERRASSE';
UPDATE public.offre SET titre = 'Séjour prolongé', description = 'Offre pour illustrer les séjours de plusieurs nuits.' WHERE code_offre = 'DEMO_LONG';
UPDATE public.offre SET titre = 'Découverte Prestige', description = 'Remise sur la Suite Prestige.' WHERE code_offre = 'DEMO_PRESTIGE';

-- ============================================================
-- 6. Remplacement placeholder planning_shift "Validation QA"
-- ============================================================
UPDATE public.planning_shift
SET poste = 'Réception'
WHERE poste ILIKE '%Validation QA%';

UPDATE public.planning_shift
SET poste = 'Blanchisserie'
WHERE poste ILIKE '%Validation QA%';

-- ============================================================
-- 7. Remplacement FAQ placeholders {{...}} par valeurs réelles
-- ============================================================
UPDATE public.faq
SET reponse = 'L''arrivée est possible à partir de 15:00 et le départ se fait avant 12:00.'
WHERE question LIKE '%heure_arrivee%';

UPDATE public.faq
SET reponse = 'L’’acompte représente 30 % du montant prévu pour les nuitées.'
WHERE question LIKE '%taux_acompte%';

-- ============================================================
-- 8. Configuration hero (video + audio) sur l'hotel
-- ============================================================
UPDATE public.hotel
SET hero_video_url = '/media/hero.mp4',
    hero_poster_url = '/media/hero-poster.jpg',
    hero_audio_url = '/media/hero-ambiance.mp3'
WHERE id_hotel = 1;

-- ============================================================
-- 9. Tours de l'hotel : table hero_clip et clips de demonstration
-- ============================================================
CREATE TABLE IF NOT EXISTS public.hero_clip (
  id_hero_clip integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  ordre integer NOT NULL,
  titre character varying(80) NOT NULL,
  video_url character varying(300) NOT NULL,
  poster_url character varying(300),
  lien character varying(200),
  duree_s integer NOT NULL DEFAULT 0,
  actif boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT hero_clip_ordre_unique UNIQUE (ordre)
);

-- Seuils de playlist du tour (clips de demonstration).
INSERT INTO public.hero_clip (ordre, titre, video_url, poster_url, lien, duree_s, actif) VALUES
  (1, 'Reception & Lobby', '/media/tour/tour-01-lobby.mp4', '/media/tour/tour-01-lobby.jpg', '/contact.html', 5, true),
  (2, 'Chambres & Suites', '/media/tour/tour-02-chambre.mp4', '/media/tour/tour-02-chambre.jpg', '/rooms.html', 5, true),
  (3, 'Restaurant & Bars', '/media/tour/tour-03-restaurant.mp4', '/media/tour/tour-03-restaurant.jpg', '/restaurant.html', 5, true),
  (4, 'Bar', '/media/tour/tour-04-bar.mp4', '/media/tour/tour-04-bar.jpg', '/restaurant.html', 5, true),
  (5, 'Spa & Piscine', '/media/tour/tour-05-spa.mp4', '/media/tour/tour-05-spa.jpg', '/spa.html', 5, true),
  (6, 'Rooftop', '/media/tour/tour-06-rooftop.mp4', '/media/tour/tour-06-rooftop.jpg', '/rooftop.html', 5, true),
  (7, 'Petit-dejeuner', '/media/tour/tour-07-petit-dejeuner.mp4', '/media/tour/tour-07-petit-dejeuner.jpg', '/booking.html', 5, true)
ON CONFLICT (ordre) DO NOTHING;
