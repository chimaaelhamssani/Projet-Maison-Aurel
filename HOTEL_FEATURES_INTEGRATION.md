# Intégration des fonctionnalités — MAISON AUREL

Date : 24 décembre 2026.

## Résultat de cette mission

**Aucun code, image ou jeu de données provenant des cinq dépôts externes n'a été copié ou intégré.** Les vérifications de licence n'ont pas permis d'autoriser sereinement la copie : quatre dépôts ne fournissent pas de fichier LICENSE et le dépôt qui annonce MIT dans son README ne contient pas le texte de licence. Les architectures analysées sont aussi différentes ou incompatibles.

Cette décision évite une réutilisation non autorisée, des collisions de modèles et une substitution risquée des règles métier. Les fonctionnalités déjà présentes dans Maison Aurel ont été inventoriées; aucune modification de code source applicatif ou de schéma n'a été faite dans cette mission.

## Environnement de sauvegarde et de validation

- Base de référence : `maison_aurel_propre_20261222_2245`, PostgreSQL local.
- Sauvegarde pré-mission vérifiée : [`database/backups/pre_hotel_mission_20261224_141641.dump`](./database/backups/pre_hotel_mission_20261224_141641.dump), archive custom lisible, 235 572 octets, 413 entrées TOC.
- Staging créé à partir de cette archive : `maison_aurel_stage_hotel_20261224_1418`.
- Le backend de validation a été démarré séparément sur `localhost:8084` avec `DB_NAME` pointant vers le staging. Les pages statiques sont servies par Node (`application/server.js`); le rejeu complémentaire les a chargées sur `localhost:5001`, avec proxy API vers 8084.
- Aucun `INSERT`, `UPDATE`, `DELETE`, migration ou changement de schéma n'a été exécuté sur la base active.
- Le staging est une copie de données opérationnelles; il n'a pas été envoyé à un service externe.

## État initial et modules déjà réutilisés dans l'application

Les fonctionnalités suivantes existent déjà dans les fichiers de Maison Aurel et ne nécessitent pas de portage de code tiers :

- Réservations avec catégorie, dates, validation du nombre de chambres et contrôles de disponibilité : [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:240), `:378`.
- Check-in/out, factures, paiements simulés et consommations : [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:307), `:339`, `:904`, `:1099`.
- États de chambres, shifts, demandes de services, blanchisserie et permissions : [`WorkflowController.java`](./backend/src/main/java/ma/aurel/WorkflowController.java:121), `:194`, `:230`, `:346`.
- Gestion restaurant et spa : [`RestaurantController.java`](./backend/src/main/java/ma/aurel/RestaurantController.java) et [`SpaController.java`](./backend/src/main/java/ma/aurel/SpaController.java).
- Tableaux d'occupation, revenus de services et fidélité : [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:1011).

## Décisions d'intégration par dépôt

| Dépôt | Concept retenu pour une éventuelle implémentation originale | Décision |
|---|---|---|
| openHotel | États et tâches de housekeeping, documents PDF de confirmation, opérations de clôture | Aucun portage : licence explicite absente; MySQL/JPA/React différents. |
| TaskInn | Workflow de tâche de nettoyage, tickets de maintenance, rapports minibar et planification | Aucun portage : licence absente; H2/Angular/JPA différents. |
| HotelManagement (njagial) | séparation API/services et smoke tests | Aucun portage : licence absente; Flask/React et cascades de suppression incompatibles avec la conservation des historiques. |
| RHOSAM-HOTEL-PREMIUM | expérience client mobile, réservations spa, table des demandes de services | Aucun portage : la déclaration MIT du README n'est pas accompagnée du fichier de licence; Node/React diffère du projet. |
| S.B-Group-Hotel-Management-System- | rapports simples de réservation | Aucun portage : pas de licence standard; tarifs codés en dur et Java 26/MySQL ne satisfont pas les règles métier. |

## Ressources, données et fichiers

- Données tierces ajoutées : **aucune**.
- Images/icônes tierces ajoutées : **aucune**.
- Fichiers source métier modifiés dans la mission initiale : **aucun**.
- Nouveaux livrables : les quatre rapports `HOTEL_FEATURES_*.md` et `DATABASE_34_TABLES_REPORT.md`, ainsi que les captures de navigateur dans [`screenshots/final/`](./screenshots/final/).
- Sauvegarde pré-mission : voir le chemin ci-dessus.
- Les modifications déjà présentes dans le worktree avant cette mission n'ont pas été annulées, écrasées ou commités.

## Mise à jour corrective — 24 décembre 2026

La section ci-dessus décrit l'état avant correction. Depuis, une migration additive a été appliquée uniquement à `maison_aurel_stage_hotel_20261224_1418` à partir de la sauvegarde [`pre_correction_20261224_1437.dump`](./database/backups/pre_correction_20261224_1437.dump). Elle ajoute `client.type_client DEFAULT 'STANDARD'` et centralise les statuts de prestations facturables dans les vues, le contrôle du solde au check-out et la génération de facture. Les 52 clients du staging ont maintenant la valeur `STANDARD`.

Après migration, le staging compte toujours 43 tables, 11 vues et 24 triggers; les volumes opérationnels vérifiés sont inchangés (62 réservations, 11 séjours, 33 paiements et 10 factures). Aucun changement n'a été appliqué à la base active. Le test transactionnel de facturation et de double affectation est détaillé dans [`HOTEL_CORRECTIONS_REPORT.md`](./HOTEL_CORRECTIONS_REPORT.md).

Une facture historique parmi les dix conserve une consommation non effectuée dans son montant enregistré. Elle n'a pas été recalculée ni modifiée, car il s'agit d'une pièce financière existante.

L'instance backend Spring Boot du test répondait sur `localhost:8084`, mais elle ne sert que son index technique; les pages HTML sont servies par le serveur frontend Node (`application/server.js`) et ont été testées sur `localhost:5001`, avec le proxy API dirigé vers le backend de staging. Les anciennes indications de routes statiques sur 8084 ne décrivent donc pas l'architecture de lancement observée ici.

Un compte client de test a ensuite été créé sur le staging pour vérifier l'envoi OTP. L'état courant est 53 clients (tous `STANDARD`), sans nouvelle réservation, séjour, paiement, facture ou consommation. Une demande d'inscription et une demande de réinitialisation ont chacune été acceptées par SMTP. L'utilisateur confirme avoir reçu les deux messages et rapporte que l'étape dans l'application a réussi; l'agent ne l'a pas observée. Le dernier compte client de test est toujours non vérifié dans PostgreSQL (`email_verifie=false`, statut actif), donc une connexion client vérifiée n'est pas démontrée.

## Modules à compléter dans une phase autorisée

1. **Housekeeping dédié** : tâches attribuées, priorité, échéance, validation et historique; aujourd'hui les états de chambre et réclamations ne forment pas ce workflow.
2. **Maintenance dédiée** : tickets avec technicien, état d'intervention, coût et journal; aujourd'hui c'est une catégorie de réclamation.
3. **Stock général** : produits, fournisseurs, mouvements et seuils; aucune table générique de stock dans le modèle actuel.
4. **Dépenses** : registre et rapports financiers des dépenses; pas de module constaté.
5. **Type client** : absent dans l'état initial; ajouté au staging avec valeur par défaut `STANDARD` dans la mise à jour corrective ci-dessus. La base active reste inchangée.
6. **Saisons** : les dates enregistrées diffèrent des périodes prescrites. Les modifier exigerait un mapping métier des tarifs existants.
7. **34 tables** : le staging restauré a 43 tables. Réduire ce nombre exige de documenter les tables fusionnables et de démontrer, sur staging, la conservation de chaque ligne, clé et relation. Aucune fusion n'est proposée à l'aveugle.

Ces changements ne sont pas marqués comme intégrés et ne doivent pas être appliqués à la base active avant migration testée et autorisation explicite.
