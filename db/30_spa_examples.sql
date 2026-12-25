-- Add only example spa facilities not already represented in the hotel data.
-- The application displays them as example content until the hotel confirms them.

INSERT INTO public.service(id_hotel,libelle,type_service,prix_unitaire,disponible,image_url)
SELECT 1,'Accès hammam et sauna','spa',55.00,true,'/images/v3/spa-hammam.jpg'
WHERE NOT EXISTS (
  SELECT 1 FROM public.service WHERE type_service='spa' AND libelle='Accès hammam et sauna'
);

INSERT INTO public.service(id_hotel,libelle,type_service,prix_unitaire,disponible,image_url)
SELECT 1,'Accès piscine','spa',35.00,true,'/images/v4/home-spa.jpg'
WHERE NOT EXISTS (
  SELECT 1 FROM public.service WHERE type_service='spa' AND libelle='Accès piscine'
);

INSERT INTO public.service(id_hotel,libelle,type_service,prix_unitaire,disponible,image_url)
SELECT 1,'Séance  60 min','spa',45.00,true,'/images/spa-gym.jpg'
WHERE NOT EXISTS (
  SELECT 1 FROM public.service WHERE type_service='spa' AND libelle='Séance  60 min'
);
