BEGIN;

UPDATE public.forfait
SET description = CASE libelle
  WHEN 'Week-end Parisien' THEN 'Deux petits-déjeuners et un accès au spa pour une pause urbaine.'
  WHEN 'Détente Absolue' THEN 'Un soin du corps et un accès illimité au spa pour deux personnes.'
  WHEN 'Escapade Romantique' THEN 'Un dîner trois plats pour deux personnes dans une atmosphère intimiste.'
  WHEN 'Voyage d''Affaires' THEN 'Un petit-déjeuner continental et un nettoyage à sec express.'
  WHEN 'Découverte Gastronomique' THEN 'Un brunch parisien et un dîner signature.'
  WHEN 'Soin & Sérénité' THEN 'Un soin du visage et un accès au spa pour un moment de détente.'
  WHEN 'Famille Heureuse' THEN 'Deux petits-déjeuners et un room service pour accompagner votre séjour.'
  WHEN 'Séjour Culturel' THEN 'Un transfert aéroport sur demande, selon les disponibilités.'
  WHEN 'Parenthèse Prestige' THEN 'Un dîner, un accès au spa pour deux et une prestation de blanchisserie.'
  ELSE description
END
WHERE libelle IN (
  'Week-end Parisien', 'Détente Absolue', 'Escapade Romantique',
  'Voyage d''Affaires', 'Découverte Gastronomique', 'Soin & Sérénité',
  'Famille Heureuse', 'Séjour Culturel', 'Parenthèse Prestige'
);

DELETE FROM public.comprendre cp
USING public.forfait f
WHERE cp.id_forfait=f.id_forfait
  AND f.libelle IN (
    'Week-end Parisien', 'Détente Absolue', 'Escapade Romantique',
    'Voyage d''Affaires', 'Découverte Gastronomique', 'Soin & Sérénité',
    'Famille Heureuse', 'Séjour Culturel', 'Parenthèse Prestige'
  );

INSERT INTO public.comprendre(id_forfait,id_service,quantite_incluse)
SELECT f.id_forfait,s.id_service,x.quantite
FROM (VALUES
  ('Week-end Parisien','Petit-déjeuner',2),
  ('Week-end Parisien','Accès spa illimité',2),
  ('Détente Absolue','Soin du corps 60 min',1),
  ('Détente Absolue','Accès spa illimité',2),
  ('Escapade Romantique','Dîner trois plats',2),
  ('Voyage d''Affaires','Petit-déjeuner continental',1),
  ('Voyage d''Affaires','Nettoyage à sec express',1),
  ('Découverte Gastronomique','Brunch parisien',1),
  ('Découverte Gastronomique','Dîner trois plats signature',1),
  ('Soin & Sérénité','Soin du visage 50 min',1),
  ('Soin & Sérénité','Accès spa',1),
  ('Famille Heureuse','Petit-déjeuner',2),
  ('Famille Heureuse','Room service',1),
  ('Séjour Culturel','Transfert aéroport',1),
  ('Parenthèse Prestige','Dîner trois plats',1),
  ('Parenthèse Prestige','Accès spa',2),
  ('Parenthèse Prestige','Nettoyage à sec express',1)
) AS x(forfait,service,quantite)
JOIN public.forfait f ON f.libelle=x.forfait
JOIN public.service s ON s.libelle=x.service;

COMMIT;
