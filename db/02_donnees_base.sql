--
-- PostgreSQL database dump
--

\restrict SP9uBYDuTElEVGAyi7SZLpKwTTcFNPJbxWT3AEsIUkbgF2hseGuWv0tIjmXN6tG

-- Dumped from database version 19.0
-- Dumped by pg_dump version 19.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', 'public, pg_catalog', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Data for Name: hotel; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.hotel (id_hotel,nom,adresse,ville,telephone,email,taxe_sejour,taux_tva,taux_acompte,delai_annulation_heures,delai_remboursement_hotel_jours,points_par_euro,seuil_fidelite_argent,seuil_fidelite_or,avantages_fidelite,adresse_source,telephone_source,email_source,horaires,devise,heure_arrivee,heure_depart,instagram_url,facebook_url,linkedin_url)
VALUES (1, 'MAISON AUREL', '12 rue des Lumières', '75004 Paris', '+33 1 99 00 00 00', 'contact@maison-aurel.example', 5.00, 10.00, 30.00, 48, 4, 2.00, 1000, 3000, '{}', 'Données de démonstration', 'Données de démonstration', 'Données de démonstration', 'Accueil 24 h/24', 'EUR', '15:00', '12:00', 'https://www.instagram.com/maison_aurel_demo/', 'https://www.facebook.com/maison.aurel.demo', 'https://www.linkedin.com/company/maison-aurel-demo/');


--
-- Data for Name: categorie_chambre; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.categorie_chambre VALUES (1, 1, 'Chambre Classique', 'Chambre calme sur cour, salle de bain en marbre blanc.', 2, 22, 'Lit double 160 cm', 180.00, 'images/room1.jpg');
INSERT INTO public.categorie_chambre VALUES (2, 1, 'Chambre Supérieure', 'Plus d''espace, un vrai bureau et une grande fenêtre sur rue.', 2, 28, 'Lit King 180 cm', 240.00, 'images/room2.jpg');
INSERT INTO public.categorie_chambre VALUES (3, 1, 'Chambre Deluxe', 'Coin salon, baignoire sur pieds, vue sur jardin.', 3, 35, 'Lit King + canapé-lit', 320.00, 'images/room3.jpg');
INSERT INTO public.categorie_chambre VALUES (6, 1, 'Chambre Executive [DÉMO]', 'Donnée de démonstration. Chambre lumineuse aux lignes sobres, avec espace de travail, lit King et équipements de confort référencés.', 2, 31, 'Lit King 180 cm', 285.00, 'images/room-executive.jpg');
INSERT INTO public.categorie_chambre VALUES (7, 1, 'Chambre Premium [DÉMO]', 'Donnée de démonstration. Chambre de belle superficie, au décor contemporain, avec lit King et éclairage d’ambiance.', 2, 34, 'Lit King 180 cm', 335.00, 'images/room-premium.jpg');
INSERT INTO public.categorie_chambre VALUES (8, 1, 'Chambre avec Balcon [DÉMO]', 'Donnée de démonstration. Chambre avec balcon privatif, grandes ouvertures et lit double, pensée pour un séjour à deux.', 2, 32, 'Lit double 160 cm', 355.00, 'images/room-balcony.jpg');
INSERT INTO public.categorie_chambre VALUES (9, 1, 'Chambre avec Terrasse [DÉMO]', 'Donnée de démonstration. Chambre avec terrasse privative, lit King et espace de détente intérieur.', 2, 38, 'Lit King 180 cm', 415.00, 'images/room-terrace.jpg');
INSERT INTO public.categorie_chambre VALUES (10, 1, 'Suite Prestige [DÉMO]', 'Donnée de démonstration. Suite avec chambre et salon, lit à baldaquin et couchage complémentaire pour accueillir jusqu’à trois personnes.', 3, 58, 'Lit King 200 cm + canapé-lit', 595.00, 'images/room-prestige.jpg');
INSERT INTO public.categorie_chambre VALUES (5, 1, 'Suite Aurel', 'Deux chambres, terrasse privée et accès direct au spa.', 4, 70, 'Lit King + lit double', 690.00, 'images/room-aurel.jpg');
INSERT INTO public.categorie_chambre VALUES (4, 1, 'Suite Junior', 'Chambre et salon ouverts, dressing et terrasse.', 3, 45, 'Lit King 200 cm', 420.00, 'images/room-junior.jpg');


--
-- Data for Name: chambre; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.chambre VALUES (106, 1, 1, 'prete');
INSERT INTO public.chambre VALUES (202, 2, 2, 'prete');
INSERT INTO public.chambre VALUES (203, 2, 2, 'prete');
INSERT INTO public.chambre VALUES (204, 2, 2, 'prete');
INSERT INTO public.chambre VALUES (205, 2, 2, 'prete');
INSERT INTO public.chambre VALUES (302, 3, 3, 'prete');
INSERT INTO public.chambre VALUES (303, 3, 3, 'prete');
INSERT INTO public.chambre VALUES (304, 3, 3, 'prete');
INSERT INTO public.chambre VALUES (402, 4, 4, 'prete');
INSERT INTO public.chambre VALUES (403, 4, 4, 'prete');
INSERT INTO public.chambre VALUES (501, 5, 5, 'prete');
INSERT INTO public.chambre VALUES (102, 1, 1, 'occupee');
INSERT INTO public.chambre VALUES (101, 1, 1, 'sale');
INSERT INTO public.chambre VALUES (301, 3, 3, 'sale');
INSERT INTO public.chambre VALUES (201, 2, 2, 'sale');
INSERT INTO public.chambre VALUES (401, 4, 4, 'sale');
INSERT INTO public.chambre VALUES (601, 6, 6, 'sale');
INSERT INTO public.chambre VALUES (605, 10, 6, 'sale');
INSERT INTO public.chambre VALUES (604, 9, 6, 'sale');
INSERT INTO public.chambre VALUES (602, 7, 6, 'sale');
INSERT INTO public.chambre VALUES (603, 8, 6, 'sale');
INSERT INTO public.chambre VALUES (104, 1, 1, 'prete');
INSERT INTO public.chambre VALUES (105, 1, 1, 'prete');
INSERT INTO public.chambre VALUES (103, 1, 1, 'sale');


--
-- Data for Name: forfait; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.forfait VALUES (1, 1, 'Renaissance', 'Spa et un soin du corps.', 130.00);
INSERT INTO public.forfait VALUES (2, 1, 'Parenthèse à deux', 'Deux petits-déjeuners et un dîner à deux.', 180.00);
INSERT INTO public.forfait VALUES (3, 1, 'Démo — Escapade bien-être', 'Donnée de démonstration : accès spa et soin du corps.', 155.00);
INSERT INTO public.forfait VALUES (4, 1, 'Démo — Séjour gourmand', 'Donnée de démonstration : deux petits-déjeuners et un dîner.', 125.00);
INSERT INTO public.forfait VALUES (5, 1, 'Démo — Parenthèse en suite', 'Donnée de démonstration : brunch et accès spa pour deux personnes.', 210.00);
INSERT INTO public.forfait VALUES (6, 1, 'Démo — Séjour long', 'Donnée de démonstration : petit-déjeuner en chambre et pressing.', 95.00);


--
-- Data for Name: service; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.service VALUES (1, 1, 'Petit-déjeuner', 'restaurant', 22.00, true);
INSERT INTO public.service VALUES (2, 1, 'Dîner trois plats', 'restaurant', 86.00, true);
INSERT INTO public.service VALUES (3, 1, 'Soin du corps 60 min', 'spa', 120.00, true);
INSERT INTO public.service VALUES (4, 1, 'Accès spa', 'spa', 40.00, true);
INSERT INTO public.service VALUES (5, 1, 'Pressing (pièce)', 'blanchisserie', 7.00, true);
INSERT INTO public.service VALUES (6, 1, 'Repassage express (pièce)', 'blanchisserie', 5.00, true);
INSERT INTO public.service VALUES (7, 1, 'Room service', 'chambre', 18.00, true);
INSERT INTO public.service VALUES (8, 1, 'Transfert aéroport', 'reception', 75.00, true);
INSERT INTO public.service VALUES (9, 1, 'Démo — Brunch parisien', 'restaurant', 38.00, true);
INSERT INTO public.service VALUES (10, 1, 'Démo — Petit-déjeuner', 'restaurant', 22.00, true);
INSERT INTO public.service VALUES (11, 1, 'Démo — Dîner trois plats', 'restaurant', 86.00, true);
INSERT INTO public.service VALUES (12, 1, 'Démo — Accès spa', 'spa', 40.00, true);
INSERT INTO public.service VALUES (13, 1, 'Démo — Soin du visage 50 min', 'spa', 110.00, true);
INSERT INTO public.service VALUES (14, 1, 'Démo — Nettoyage à sec express', 'blanchisserie', 12.00, true);
INSERT INTO public.service VALUES (15, 1, 'Démo — Petit-déjeuner en chambre', 'chambre', 25.00, true);


--
-- Data for Name: comprendre; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.comprendre VALUES (1, 3, 1);
INSERT INTO public.comprendre VALUES (1, 4, 2);
INSERT INTO public.comprendre VALUES (2, 1, 2);
INSERT INTO public.comprendre VALUES (2, 2, 2);
INSERT INTO public.comprendre VALUES (3, 12, 2);
INSERT INTO public.comprendre VALUES (3, 3, 1);
INSERT INTO public.comprendre VALUES (4, 11, 1);
INSERT INTO public.comprendre VALUES (4, 10, 2);
INSERT INTO public.comprendre VALUES (5, 12, 2);
INSERT INTO public.comprendre VALUES (5, 9, 2);
INSERT INTO public.comprendre VALUES (6, 15, 2);
INSERT INTO public.comprendre VALUES (6, 14, 2);


--
-- Data for Name: equipement; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.equipement VALUES (1, 'Wi-Fi', 'connectivité');
INSERT INTO public.equipement VALUES (2, 'Coffre-fort', 'sécurité');
INSERT INTO public.equipement VALUES (3, 'Minibar', 'confort');
INSERT INTO public.equipement VALUES (4, 'Machine à café', 'confort');
INSERT INTO public.equipement VALUES (5, 'Climatisation', 'confort');
INSERT INTO public.equipement VALUES (6, 'Baignoire sur pieds', 'salle de bain');
INSERT INTO public.equipement VALUES (7, 'Terrasse privée', 'espace');
INSERT INTO public.equipement VALUES (8, 'Bureau', 'travail');


--
-- Data for Name: equiper; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.equiper VALUES (1, 1, 1);
INSERT INTO public.equiper VALUES (1, 2, 1);
INSERT INTO public.equiper VALUES (1, 5, 1);
INSERT INTO public.equiper VALUES (2, 1, 1);
INSERT INTO public.equiper VALUES (2, 2, 1);
INSERT INTO public.equiper VALUES (2, 4, 1);
INSERT INTO public.equiper VALUES (2, 5, 1);
INSERT INTO public.equiper VALUES (2, 8, 1);
INSERT INTO public.equiper VALUES (3, 1, 1);
INSERT INTO public.equiper VALUES (3, 2, 1);
INSERT INTO public.equiper VALUES (3, 3, 1);
INSERT INTO public.equiper VALUES (3, 4, 1);
INSERT INTO public.equiper VALUES (3, 5, 1);
INSERT INTO public.equiper VALUES (3, 6, 1);
INSERT INTO public.equiper VALUES (3, 8, 1);
INSERT INTO public.equiper VALUES (4, 1, 1);
INSERT INTO public.equiper VALUES (4, 2, 1);
INSERT INTO public.equiper VALUES (4, 3, 1);
INSERT INTO public.equiper VALUES (4, 4, 1);
INSERT INTO public.equiper VALUES (4, 5, 1);
INSERT INTO public.equiper VALUES (4, 7, 1);
INSERT INTO public.equiper VALUES (4, 8, 1);
INSERT INTO public.equiper VALUES (5, 1, 1);
INSERT INTO public.equiper VALUES (5, 2, 1);
INSERT INTO public.equiper VALUES (5, 3, 1);
INSERT INTO public.equiper VALUES (5, 4, 1);
INSERT INTO public.equiper VALUES (5, 5, 1);
INSERT INTO public.equiper VALUES (5, 7, 1);
INSERT INTO public.equiper VALUES (5, 8, 1);
INSERT INTO public.equiper VALUES (10, 1, 1);
INSERT INTO public.equiper VALUES (9, 1, 1);
INSERT INTO public.equiper VALUES (8, 1, 1);
INSERT INTO public.equiper VALUES (7, 1, 1);
INSERT INTO public.equiper VALUES (6, 1, 1);
INSERT INTO public.equiper VALUES (10, 2, 1);
INSERT INTO public.equiper VALUES (9, 2, 1);
INSERT INTO public.equiper VALUES (8, 2, 1);
INSERT INTO public.equiper VALUES (7, 2, 1);
INSERT INTO public.equiper VALUES (6, 2, 1);
INSERT INTO public.equiper VALUES (10, 3, 1);
INSERT INTO public.equiper VALUES (7, 3, 1);
INSERT INTO public.equiper VALUES (7, 4, 1);
INSERT INTO public.equiper VALUES (8, 5, 1);
INSERT INTO public.equiper VALUES (6, 5, 1);
INSERT INTO public.equiper VALUES (10, 6, 1);
INSERT INTO public.equiper VALUES (10, 7, 1);
INSERT INTO public.equiper VALUES (9, 7, 1);
INSERT INTO public.equiper VALUES (6, 8, 1);


--
-- Data for Name: offre; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.offre VALUES (1, 1, 'RENAISSANCE', 'Rituel Renaissance', 'Remise de démonstration de 15 % dès deux nuits.', 15.00, '2026-01-01', '2027-12-31', 'images/exp-renaissance.jpg', 2, 0);
INSERT INTO public.offre VALUES (2, 1, 'NOEL26', 'Les marchés de Noël', 'Remise de démonstration de 10 % pendant les dates de Noël.', 10.00, '2026-11-25', '2027-01-05', 'images/offer-hiver.jpg', 1, 0);
INSERT INTO public.offre VALUES (3, 1, 'LINGE5', 'Blanchisserie express offerte', 'Remise de démonstration de 5 % dès cinq nuits.', 5.00, '2026-01-01', '2027-12-31', 'images/offer-laundry.jpg', 5, 0);
INSERT INTO public.offre VALUES (4, 1, 'DEMO_BIENETRE', 'Démo — Parenthèse bien-être', 'Exemple pédagogique : remise de démonstration sur une sélection de séjours.', 10.00, '2026-11-17', '2027-06-15', 'images/exp-renaissance.jpg', 1, 0);
INSERT INTO public.offre VALUES (5, 1, 'DEMO_GOURMAND', 'Démo — Escapade gourmande', 'Exemple pédagogique : offre fictive associée aux prestations de restauration.', 8.00, '2026-11-17', '2027-06-15', 'images/exp-sens.jpg', 1, 0);
INSERT INTO public.offre VALUES (6, 1, 'DEMO_SUITE', 'Démo — Séjour en suite', 'Exemple pédagogique : promotion fictive pour illustrer le parcours de réservation.', 12.00, '2026-11-17', '2027-06-15', 'images/room-prestige.jpg', 1, 0);
INSERT INTO public.offre VALUES (7, 1, 'DEMO_BALCON', 'Démo — Séjour avec balcon', 'Exemple pédagogique : offre fictive sur une catégorie avec balcon.', 5.00, '2026-11-17', '2027-06-15', 'images/room-balcony.jpg', 1, 0);
INSERT INTO public.offre VALUES (8, 1, 'DEMO_TERRASSE', 'Démo — Séjour terrasse', 'Exemple pédagogique : promotion fictive sur une catégorie avec terrasse.', 7.00, '2026-11-17', '2027-06-15', 'images/room-terrace.jpg', 1, 0);
INSERT INTO public.offre VALUES (9, 1, 'DEMO_LONG', 'Démo — Séjour prolongé', 'Exemple pédagogique : offre fictive pour illustrer les séjours de plusieurs nuits.', 9.00, '2026-11-17', '2027-06-15', 'images/room-executive.jpg', 1, 0);
INSERT INTO public.offre VALUES (10, 1, 'DEMO_PRESTIGE', 'Démo — Découverte Prestige', 'Exemple pédagogique : remise fictive sur la Suite Prestige.', 15.00, '2026-11-17', '2027-06-15', 'images/room-prestige.jpg', 1, 0);


--
-- Data for Name: role; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.role VALUES (1, 'admin', 'Administrateur système', 'IT & Administration');
INSERT INTO public.role VALUES (2, 'dg', 'Directeur Général', 'Direction');
INSERT INTO public.role VALUES (3, 'operations', 'Directeur des opérations', 'Direction');
INSERT INTO public.role VALUES (4, 'reception', 'Réceptionniste', 'Front Office');
INSERT INTO public.role VALUES (5, 'reservation', 'Agent de réservation', 'Front Office');
INSERT INTO public.role VALUES (6, 'housekeeping', 'Housekeeping', 'Housekeeping');
INSERT INTO public.role VALUES (7, 'laundry', 'Blanchisserie', 'Blanchisserie');
INSERT INTO public.role VALUES (8, 'fnb', 'Restaurant / Spa', 'F&B et Spa');
INSERT INTO public.role VALUES (9, 'finance', 'Finance / Caisse', 'Finance');


--
-- Data for Name: role_permission; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.role_permission VALUES (1, 'shifts.manage', true);
INSERT INTO public.role_permission VALUES (1, 'requests.manage', true);
INSERT INTO public.role_permission VALUES (1, 'laundry.manage', true);
INSERT INTO public.role_permission VALUES (1, 'rooms.status', true);
INSERT INTO public.role_permission VALUES (1, 'charges.add', true);
INSERT INTO public.role_permission VALUES (1, 'frontdesk.manage', true);
INSERT INTO public.role_permission VALUES (1, 'bookings.view', true);
INSERT INTO public.role_permission VALUES (1, 'bookings.manage', true);
INSERT INTO public.role_permission VALUES (1, 'finance.view', true);
INSERT INTO public.role_permission VALUES (1, 'stats.global', true);
INSERT INTO public.role_permission VALUES (1, 'logs.view', true);
INSERT INTO public.role_permission VALUES (1, 'roles.view', true);
INSERT INTO public.role_permission VALUES (1, 'users.manage', true);
INSERT INTO public.role_permission VALUES (2, 'shifts.manage', true);
INSERT INTO public.role_permission VALUES (2, 'requests.manage', true);
INSERT INTO public.role_permission VALUES (2, 'bookings.view', true);
INSERT INTO public.role_permission VALUES (2, 'finance.view', true);
INSERT INTO public.role_permission VALUES (2, 'stats.global', true);
INSERT INTO public.role_permission VALUES (3, 'shifts.manage', true);
INSERT INTO public.role_permission VALUES (3, 'requests.manage', true);
INSERT INTO public.role_permission VALUES (3, 'rooms.status', true);
INSERT INTO public.role_permission VALUES (3, 'bookings.view', true);
INSERT INTO public.role_permission VALUES (3, 'stats.global', true);
INSERT INTO public.role_permission VALUES (4, 'requests.manage', true);
INSERT INTO public.role_permission VALUES (4, 'rooms.status', true);
INSERT INTO public.role_permission VALUES (4, 'charges.add', true);
INSERT INTO public.role_permission VALUES (4, 'frontdesk.manage', true);
INSERT INTO public.role_permission VALUES (4, 'bookings.manage', true);
INSERT INTO public.role_permission VALUES (4, 'bookings.view', true);
INSERT INTO public.role_permission VALUES (5, 'bookings.manage', true);
INSERT INTO public.role_permission VALUES (5, 'bookings.view', true);
INSERT INTO public.role_permission VALUES (6, 'requests.manage', true);
INSERT INTO public.role_permission VALUES (6, 'rooms.status', true);
INSERT INTO public.role_permission VALUES (7, 'requests.manage', true);
INSERT INTO public.role_permission VALUES (7, 'charges.add', true);
INSERT INTO public.role_permission VALUES (7, 'laundry.manage', true);
INSERT INTO public.role_permission VALUES (8, 'requests.manage', true);
INSERT INTO public.role_permission VALUES (8, 'bookings.view', true);
INSERT INTO public.role_permission VALUES (8, 'charges.add', true);
INSERT INTO public.role_permission VALUES (9, 'stats.global', true);
INSERT INTO public.role_permission VALUES (9, 'bookings.view', true);
INSERT INTO public.role_permission VALUES (9, 'finance.view', true);


--
-- Data for Name: saison; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.saison VALUES (1, 'Été 2026', '2026-07-01', '2026-08-31');
INSERT INTO public.saison VALUES (2, 'Fêtes 2026-2027', '2026-12-20', '2027-01-05');


--
-- Data for Name: tarifer; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.tarifer VALUES (1, 1, 210.00);
INSERT INTO public.tarifer VALUES (2, 1, 280.00);
INSERT INTO public.tarifer VALUES (3, 1, 370.00);
INSERT INTO public.tarifer VALUES (4, 1, 480.00);
INSERT INTO public.tarifer VALUES (5, 1, 780.00);
INSERT INTO public.tarifer VALUES (1, 2, 230.00);
INSERT INTO public.tarifer VALUES (2, 2, 300.00);
INSERT INTO public.tarifer VALUES (3, 2, 390.00);
INSERT INTO public.tarifer VALUES (4, 2, 480.00);
INSERT INTO public.tarifer VALUES (5, 2, 850.00);
INSERT INTO public.tarifer VALUES (6, 1, 325.00);
INSERT INTO public.tarifer VALUES (7, 1, 380.00);
INSERT INTO public.tarifer VALUES (8, 1, 405.00);
INSERT INTO public.tarifer VALUES (9, 1, 470.00);
INSERT INTO public.tarifer VALUES (10, 1, 675.00);
INSERT INTO public.tarifer VALUES (6, 2, 355.00);
INSERT INTO public.tarifer VALUES (7, 2, 420.00);
INSERT INTO public.tarifer VALUES (8, 2, 445.00);
INSERT INTO public.tarifer VALUES (9, 2, 520.00);
INSERT INTO public.tarifer VALUES (10, 2, 745.00);


--
-- Name: categorie_chambre_id_categorie_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.categorie_chambre_id_categorie_seq', 10, true);


--
-- Name: equipement_id_equipement_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.equipement_id_equipement_seq', 8, true);


--
-- Name: forfait_id_forfait_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.forfait_id_forfait_seq', 6, true);


--
-- Name: hotel_id_hotel_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.hotel_id_hotel_seq', 1, true);


--
-- Name: offre_id_offre_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.offre_id_offre_seq', 13, true);


--
-- Name: role_id_role_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.role_id_role_seq', 9, true);


--
-- Name: saison_id_saison_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.saison_id_saison_seq', 2, true);


--
-- Name: service_id_service_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.service_id_service_seq', 15, true);


--
-- PostgreSQL database dump complete
--

\unrestrict SP9uBYDuTElEVGAyi7SZLpKwTTcFNPJbxWT3AEsIUkbgF2hseGuWv0tIjmXN6tG


