# Rapport de structure — cible de 34 tables

État constaté le 24 décembre 2026 sur `maison_aurel_stage_hotel_20261224_1418`, restauration vérifiée de la base configurée par défaut. Les vues ne sont pas comptées comme tables.

## Résultat de la cible

| Objet | Nombre constaté |
|---|---:|
| Tables ordinaires du schéma `public` | **43** |
| Vues | **11** |
| Triggers utilisateur (hors triggers internes PostgreSQL) | **24** |
| Contraintes cataloguées | **488** |
| Clés étrangères | **58** |
| PK | **43** |

La cible exacte de 34 tables **n'est pas atteinte**. Aucune table ni donnée n'a été supprimée ou fusionnée. Le schéma contient des relations métier, des tables d'authentification/audit, des tables de services et des archives. Une réduction arithmétique de neuf tables pourrait casser des API, contraintes ou historiques. Elle exige un plan de fusion, un mapping de clés, une restauration et des tests de migration avant toute décision.

## Sauvegarde et staging

- Base par défaut interrogée en lecture seule : `maison_aurel_propre_20261222_2245`, `localhost:5432`, rôle `postgres`.
- Sauvegarde vérifiée : [`database/backups/pre_hotel_mission_20261224_141641.dump`](./database/backups/pre_hotel_mission_20261224_141641.dump), 235 572 octets; `pg_restore --list` a renvoyé 413 entrées TOC.
- Restauration indépendante : `maison_aurel_stage_hotel_20261224_1418`.
- Aucune migration ou écriture n'a été appliquée sur la base active. Aucune donnée tierce n'a été importée.

## Inventaire exact des 43 tables

| Table | Rôle observé | Clé primaire | Relations étrangères |
|---|---|---|---|
| `article_lavage` | Catalogue des articles de blanchisserie | `id_article` | — |
| `avis` | Avis associé à un séjour | `id_avis` | `sejour` |
| `carte_item` | Plats/éléments de carte restaurant | `id_item` | — |
| `categorie_chambre` | Catégorie, capacité et prix de base | `id_categorie` | `hotel` |
| `chambre` | Chambre physique, étage, état | `num_chambre` | `categorie_chambre` |
| `client` | Profil client et statut de compte logique | `id_client` | `compte` |
| `client_option` | Préférences et favoris client | `id_client_option` | `client`, `categorie_chambre` |
| `code_otp` | Codes OTP hachés/expirations/essais | `id_code` | `compte` |
| `comprendre` | Composition de forfaits en services | `(id_forfait,id_service)` | `forfait`, `service` |
| `consommer` | Charges et demandes de services liées au séjour | `(num_sejour,id_service,date_heure)` | `sejour`, `service`, `demande_lavage`, `article_lavage` |
| `demande_lavage` | Commandes de blanchisserie | `id_commande` | `client`, `sejour` |
| `employe` | Fiche employé, rôle et hôtel | `id_employe` | `compte`, `role`, `hotel` |
| `employe_compte` | Liaison entre employés et comptes | `(id_employe,id_compte)` | `employe`, `compte` |
| `equipement` | Référentiel d'équipements | `id_equipement` | — |
| `equiper` | Équipements par catégorie de chambre | `(id_categorie,id_equipement)` | `categorie_chambre`, `equipement` |
| `evenement` | Événements publiés/configurés | `id_evenement` | `hotel` |
| `facture` | Facture d'un séjour | `num_facture` | `sejour` |
| `faq` | Questions/réponses publiques | `id_faq` | — |
| `forfait` | Forfait vendu avec services inclus | `id_forfait` | `hotel` |
| `fusion_archive_reservation_validation` | Archive de conflits/fusions de réservation | `id_archive` | `reservation` (réservation cible) |
| `hero_clip` | Contenu vidéo/affiche de héros | `id_hero_clip` | — |
| `hotel` | Configuration et règles de l'hôtel | `id_hotel` | — |
| `images_used` | Inventaire de sources d'images utilisées | `id` | — |
| `journal_audit` | Journal d'actions | `id_audit` | `compte` |
| `offre` | Offres et conditions associées | `id_offre` | `hotel` |
| `otp_request` | Historique des demandes OTP par adresse | `id_otp_request` | — |
| `paiement` | Paiements et remboursements | `id_paiement` | `reservation`, `employe`, `paiement` (paiement d'origine) |
| `planning_shift` | Shifts, absences et remplacement | `id_shift` | `employe` (titulaire et remplaçant) |
| `reclamation` | Réclamations/remarques affectées | `id_reclamation` | `client`, `employe` |
| `reservation` | Réservation par catégorie, dates et chambre optionnelle | `num_reservation` | `client`, `categorie_chambre`, `chambre`, `forfait`, `offre`, `employe` |
| `reservation_restaurant` | Réservation de table/restaurant | `id_reservation_restaurant` | `client`, `sejour` |
| `reservation_restaurant_article` | Articles précommandés | `id_reservation_restaurant_article` | `reservation_restaurant`, `carte_item` |
| `reservation_spa` | Réservation de prestations spa | `id_reservation_spa` | `client`, `sejour`, `service` |
| `restaurant_parametre` | Horaires, capacité et durée restaurant | `lieu` | — |
| `role` | Rôles employés | `id_role` | — |
| `role_permission` | Permissions par rôle | `(id_role,code_permission)` | `role` |
| `saison` | Périodes saisonnières | `id_saison` | — |
| `sejour` | Check-in/check-out par réservation | `num_sejour` | `reservation`, `employe` (arrivée et départ) |
| `service` | Référentiel des services et tarifs | `id_service` | `hotel` |
| `spa_parametre` | Durées, heures, capacité et conditions spa | `id_service` | `service` |
| `tarif_lavage` | Tarifs par article et service de lavage | `(id_article,id_service)` | `article_lavage`, `service` |
| `tarifer` | Tarif par catégorie et saison | `(id_categorie,id_saison)` | `categorie_chambre`, `saison` |

Les tables n'ayant pas de FK dans cette copie sont indiquées `—`; la liste complète des 58 FK a été obtenue du catalogue PostgreSQL. Toute table peut aussi avoir d'autres index/contraintes que sa clé primaire.

## Vues observées (11)

`v_ca_par_service`, `v_ca_service`, `v_etat_chambres`, `v_facture_sejour`, `v_fidelite_client`, `v_mouvements_jour`, `v_note_sejour`, `v_occupation_mensuelle`, `v_remboursements_en_attente`, `v_reste_a_payer`, `v_taux_occupation_mensuel`.

## Triggers observés (24, non internes)

| Table(s) | Trigger |
|---|---|
| `chambre` | `t_audit_chambre`, `t_verifier_etat_chambre` |
| `client` | `t_audit_client_statut` |
| `client_option` | `t_audit_client_option` |
| `consommer` | `t_audit_consommer`, `t_consommation`, `t_verifier_transition_consommation` |
| `paiement` | `t_audit_paiement`, `t_confirmer_apres_acompte`, `t_valider_paiement` |
| `planning_shift` | `t_audit_planning_shift`, `t_verifier_planning_shift` |
| `reclamation` | `t_audit_reclamation` |
| `reservation` | `t_audit_reservation`, `t_remboursement_annulation_client`, `t_remboursement_annulation_hotel`, `t_reservation`, `t_verifier_annulation_reservation`, `t_verifier_transition_reservation` |
| `role_permission` | `t_audit_role_permission` |
| `sejour` | `t_sejour`, `t_verifier_solde_checkout` |
| `tarifer` | `t_audit_tarifer`, `t_verifier_chevauchement_tarif` |

Les triggers appellent les fonctions PostgreSQL correspondantes de journalisation, validation de workflow, contrôle de paiement, création de remboursement, génération de séjour et vérification de tarifs.

## Contraintes et règles vérifiées

Comptage du catalogue (`pg_constraint`) : 85 CHECK, 58 FK, 276 contraintes NOT NULL, 43 PK, 24 UNIQUE et 2 contraintes d'exclusion. Les 488 contraintes sont validées; aucun index n'est marqué invalide.

- `reservation.nb_chambres` : CHECK entre 1 et 4.
- `reservation` : dates de départ postérieures aux arrivées.
- `reservation` : exclusion GiST des plages de dates actives pour un même `num_chambre`.
- `consommer` : quantité strictement positive et prix appliqué non négatif.
- `sejour` : cohérence des dates de check-in/check-out et unicité de la réservation associée.
- `reservation` ne contient pas `montant_total`; elle contient `montant_prevu`.
- Dans la copie pré-migration, `client` ne contenait pas de champ de type client; la mise à jour staging ci-dessous ajoute le type `STANDARD`.
- Les statuts de réservation sont stockés en minuscules, dont `annulee`.
- La base restaurée contient 15 saisons datées de 2025 à 2028; elles ne correspondent pas aux quatre plages imposées dans la mission. Aucun mapping de tarifs n'a été décidé.

## Mise à jour après migration additive de staging — 24 décembre 2026

La ligne d'inventaire ci-dessus reflète la copie avant correction. La migration [`migration_facturation_client_standard.sql`](./database/migration_facturation_client_standard.sql) a ensuite ajouté `client.type_client VARCHAR(20) NOT NULL DEFAULT 'STANDARD'` au staging existant; elle n'a ni supprimé ni fusionné de table. Le schéma courant reste à 43 tables, 11 vues et 24 triggers, et les 52 clients ont `type_client='STANDARD'`.

Le test transactionnel [`test_facturation_services.sql`](./database/tests/test_facturation_services.sql) a terminé par `ROLLBACK`; les volumes testés restent identiques. Une facture historique contient toujours un montant de service non effectué; elle a été laissée intacte.

Après ce test SQL, une inscription dédiée de test a ajouté un client supplémentaire au staging. L'état courant est de 53 clients, tous `STANDARD`; les 62 réservations, 11 séjours, 33 paiements, 10 factures et 7 consommations restent inchangés. Le compte test n'est pas vérifié et conserve deux demandes OTP (inscription et mot de passe oublié); aucun code n'a été lu.

## Volumes de données échantillonnés

Comptes lus sur le staging, sans extraire de noms, e-mails, mots de passe, OTP ou données de paiement :

| Table | Lignes |
|---|---:|
| `categorie_chambre` | 15 |
| `chambre` | 29 |
| `client` | 52 |
| `reservation` | 62 |
| `sejour` | 11 |
| `consommer` | 7 |
| `paiement` | 33 |
| `facture` | 10 |

La restauration confirme la présence des lignes; elle ne prouve pas qu'aucune donnée antérieure à la sauvegarde ne soit absente. La base active n'a reçu aucune modification dans cette mission.
