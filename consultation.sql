-- MAISON AUREL - requêtes de consultation en lecture seule
-- Base par défaut : maison_aurel_propre_20261222_2245
-- Hôte : localhost
-- Port : 5432
-- Utilisateur : postgres

-- 1. Tables du schéma public
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- 2. Vues du schéma public
SELECT table_name
FROM information_schema.views
WHERE table_schema = 'public'
ORDER BY table_name;

-- 3. Triggers du schéma public
SELECT event_object_table AS table_cible,
       trigger_name,
       action_timing,
       event_manipulation
FROM information_schema.triggers
WHERE trigger_schema = 'public'
ORDER BY event_object_table, trigger_name, event_manipulation;

-- 4. Dix catégories de chambres
SELECT id_categorie, id_hotel, libelle, description, capacite, superficie,
       type_lit, prix_base
FROM public.categorie_chambre
ORDER BY id_categorie
LIMIT 10;

-- 5. Dix chambres physiques
SELECT num_chambre, id_categorie, etage, etat
FROM public.chambre
ORDER BY num_chambre
LIMIT 10;

-- 6. Dix clients, sans compte, mot de passe ou données OTP
SELECT id_client, civilite, nom, prenom, email, telephone, pays,
       num_piece_identite, date_naissance, adresse, statut_compte
FROM public.client
ORDER BY id_client
LIMIT 10;

-- 7. Dix réservations
SELECT num_reservation, id_client, id_categorie, num_chambre, id_forfait,
       date_reservation, date_arrivee, date_depart, nb_adultes, nb_enfants,
       statut, montant_prevu, montant_remise
FROM public.reservation
ORDER BY num_reservation
LIMIT 10;

-- 8. Dix séjours
SELECT num_sejour, num_reservation, id_employe_arrivee, id_employe_depart,
       date_checkin, date_checkout
FROM public.sejour
ORDER BY num_sejour
LIMIT 10;

-- 9. Dix consommations
SELECT num_sejour, id_service, date_heure, quantite, prix_applique,
       statut, type_flux, article, express
FROM public.consommer
ORDER BY date_heure DESC, num_sejour, id_service
LIMIT 10;

-- 10. Dix paiements
SELECT id_paiement, num_reservation, id_employe, date_paiement, montant,
       type_paiement, mode_paiement, id_paiement_origine,
       statut_remboursement, date_limite_remboursement, date_remboursement
FROM public.paiement
ORDER BY date_paiement DESC, id_paiement
LIMIT 10;

-- 11. Dix factures
SELECT num_facture, num_sejour, date_emission, montant_nuitees,
       montant_services, montant_tva, montant_taxe_sejour, total_ttc
FROM public.facture
ORDER BY date_emission DESC, num_facture
LIMIT 10;
