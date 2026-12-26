# Dictionnaire des données — MAISON AUREL (PostgreSQL 19)

**Technologie réelle :** Spring Boot 3.4.1 (Java 17/21) + **PostgreSQL 19** + HTML/CSS/JS (`application/public/`).  
**Inventaire réel vérifié :** **32 tables du schéma cible**, **34 tables dans la copie de travail**,
**11 vues métier** et **23 triggers**.

Le dictionnaire complet, colonne par colonne, est dans
[`Dictionnaire_donnees_complet.md`](./Dictionnaire_donnees_complet.md).
Les tables `hero_clip` et `images_used` sont des extensions de la copie de travail
et ne font pas partie des 32 tables du cahier.

| # | Table | Rôle | Clés & contraintes principales |
|---:|---|---|---|
| 1 | `hotel` | Paramètres et identité de l'établissement (1 ligne) | PK `id_hotel` ; `taxe_sejour`, `taux_tva`, `taux_acompte`, `delai_annulation_heures`, `devise`, `heure_arrivee`, `heure_depart`, `hero_video_url`, `hero_poster_url` |
| 2 | `categorie_chambre` | Catégories de chambres (Standard, Suites…) | PK `id_categorie` ; FK `id_hotel` ; CHECK `capacite` 1..8, `prix_base > 0`, `superficie > 0` |
| 3 | `chambre` | Chambres physiques | PK `num_chambre` ; FK `id_categorie` ; CHECK `etage >= 0`, `etat IN ('prete','occupee','sale','propre','inspectee','hors_service')` |
| 4 | `equipement` | Référentiel des équipements | PK `id_equipement` ; `libelle` UNIQUE |
| 5 | `equiper` | Association `categorie_chambre × equipement` | PK composite (`id_categorie`, `id_equipement`) ; `quantite > 0` |
| 6 | `saison` | Périodes tarifaires non chevauchantes | PK `id_saison` ; CHECK `date_fin > date_debut` ; `EXCLUDE USING gist` sur `daterange` |
| 7 | `tarifer` | Tarif saisonnier par catégorie | PK composite (`id_categorie`, `id_saison`) ; CHECK `prix_nuit > 0` ; trigger anti-chevauchement |
| 8 | `compte` | Comptes d'authentification (clients & employés) | PK `id_compte` ; `email` UNIQUE ; `mot_de_passe` haché (BCrypt) ; `email_verifie` ; CHECK `statut IN ('actif','bloque','desactive')` |
| 9 | `client` | Profils clients | PK `id_client` ; FK `id_compte` ; `email` UNIQUE ; `pays`, `date_naissance`, `adresse`, CHECK `statut_compte IN ('actif','supprime')` |
| 10 | `client_option` | Préférences et favoris clients | PK `id_client_option` ; FK `id_client`, `id_categorie` (nullable) ; CHECK `code_option IN ('favori','type_oreiller','depart_tardif','autre')` |
| 11 | `role` | Rôles métiers et départements | PK `id_role` ; `code_role` UNIQUE ; `libelle`, `departement` |
| 12 | `role_permission` | Droits par rôle (RBAC) | PK composite (`id_role`, `code_permission`) ; `actif` ; trigger d'audit |
| 13 | `employe` | Profils du personnel | PK `id_employe` ; FK `id_compte`, `id_role`, `id_hotel` ; `date_embauche` |
| 14 | `employe_compte` | Association employé ↔ compte(s) | PK composite (`id_employe`, `id_compte`) ; `principal` |
| 15 | `planning_shift` | Planning des shifts du personnel | PK `id_shift` ; FK `id_employe`, `id_employe_remplacant` ; CHECK `heure_fin > heure_debut`, trigger anti-chevauchement |
| 16 | `offre` | Offres promotionnelles | PK `id_offre` ; FK `id_hotel` ; `code_offre` UNIQUE ; CHECK `taux_remise` 0..90, `date_fin >= date_debut`, `nuits_minimum >= 1` |
| 17 | `forfait` | Forfaits hôteliers | PK `id_forfait` ; FK `id_hotel` ; `prix >= 0` |
| 18 | `comprendre` | Association `forfait × service` | PK composite (`id_forfait`, `id_service`) ; `quantite_incluse` |
| 19 | `reservation` | Réservations sur **catégorie** (chambre affectée au check-in) | PK `num_reservation` ; FK `id_client`, `id_categorie`, `id_offre`, `id_forfait`, `id_employe`, `num_chambre` ; CHECK `date_depart > date_arrivee`, `nb_adultes >= 1`, `nb_enfants >= 0` ; `EXCLUDE USING gist` sur `num_chambre` |
| 20 | `sejour` | Séjours effectifs | PK `num_sejour` ; FK/UNIQUE `num_reservation` ; CHECK `date_checkout >= date_checkin` ; triggers check-in/check-out |
| 21 | `paiement` | Acomptes, soldes et remboursements | PK `id_paiement` ; FK `num_reservation`, `id_employe`, `id_paiement_origine` ; CHECK `montant > 0`, `type_paiement`, `mode_paiement` ; index unique acompte |
| 22 | `facture` | Factures figées émises au check-out | PK `num_facture` ; FK/UNIQUE `num_sejour` ; montants `>= 0` (`montant_nuitees`, `montant_services`, `montant_tva`, `montant_taxe_sejour`, `total_ttc`) |
| 23 | `service` | Catalogue des prestations (restaurant, spa, blanchisserie, chambre, réception) | PK `id_service` ; FK `id_hotel` ; CHECK `type_service`, `prix_unitaire >= 0` |
| 24 | `consommer` | Association porteuse `sejour × service` (consommations, demandes, blanchisserie) | PK composite (`num_sejour`, `id_service`, `date_heure`) ; `quantite >= 1`, `prix_applique` figé, `type_flux`, `id_commande` UUID, `express`, `statut` |
| 25 | `reclamation` | Réclamations, remarques, messages contact et newsletter | PK `id_reclamation` ; FK `id_client` (nullable pour contact/newsletter), `id_employe` ; CHECK `type_interaction`, `statut` |
| 26 | `avis` | Avis clients post-séjour | PK `id_avis` ; FK `num_sejour` UNIQUE ; CHECK `note` 1..5 |
| 27 | `evenement` | Événements de l'hôtel | PK `id_evenement` ; UNIQUE (`titre`, `date_evenement`) |
| 28 | `faq` | Questions fréquentes | PK `id_faq` ; `question` UNIQUE |
| 29 | `code_otp` | Codes OTP à usage unique (hachés BCrypt) | PK `id_code` ; FK `id_compte` ; CHECK `nb_tentatives` 0..5, `usage_code` |
| 30 | `otp_request` | Historique persistant des demandes OTP (quota 3/10 min) | PK `id_otp_request` ; `email`, `usage_code`, `requested_at` |
| 31 | `journal_audit` | Journal d'audit des actions sensibles | PK `id_audit` ; FK `id_compte` ; `action`, `entite`, `id_entite`, `details` JSONB |
| 32 | `fusion_archive_reservation_validation` | Archive technique vide de migration antérieure | Conservée pour traçabilité ; aucun écran métier |

## Vues métier (11)
- `v_note_sejour` : détail nuitées, services, taxe de séjour, total TTC, déjà payé, reste à payer.
- `v_taux_occupation_mensuel` : taux d'occupation mensuel, nuitées vendues/disponibles.
- `v_ca_service` : chiffre d'affaires par service.
- `v_fidelite_client` : séjours facturés, dépense, points et niveau de fidélité.
- `v_mouvements_jour` : arrivées, départs et clients présents.
- `v_etat_chambres` : état physique de chaque chambre.
- `v_remboursements_en_attente` : file des remboursements RG12 à traiter.
- `v_reste_a_payer` : compatibilité du cahier, calculée depuis `v_note_sejour`.
- `v_ca_par_service` : compatibilité du cahier, calculée depuis `v_ca_service`.
- `v_facture_sejour` : compatibilité du cahier, calculée depuis `v_note_sejour`.
- `v_occupation_mensuelle` : compatibilité du cahier, calculée depuis `v_taux_occupation_mensuel`.
