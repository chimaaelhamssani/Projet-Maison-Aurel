# Audit des fonctionnalités hôtelières — MAISON AUREL

Date de l'audit : 24 décembre 2026. Vérifications réalisées sur une restauration isolée de la base configurée par défaut, sans écriture sur la base active.

## Résumé exécutif

MAISON AUREL est une application existante Spring Boot/PostgreSQL avec frontend HTML/CSS/JavaScript. Elle comprend déjà les réservations, catégories et chambres, tarifs saisonniers, séjours, paiements simulés, factures, restaurant, spa, blanchisserie, rôles, permissions, shifts et statistiques.

Le schéma restauré comporte **43 tables** (hors vues), et non 34. La cible de 34 ne peut pas être appliquée sans fusion ou suppression de structures utilisées; aucune opération de ce type n'a été tentée. Les saisons effectivement enregistrées ne correspondent pas aux quatre périodes demandées. Le champ de type client `STANDARD` manquait dans l'état initial; il a depuis été ajouté au staging seulement (voir la mise à jour de correction).

Les contrôles backend existants sont solides sur plusieurs règles SQL (FK, CHECK, exclusion de chevauchement physique, limites de chambres), mais plusieurs modules de gestion opérationnelle décrits dans la mission ne sont pas présents comme workflows dédiés : tâches de housekeeping affectées, bons de maintenance complets, stocks généraux et dépenses.

## Périmètre et technologie constatée

- Runtime observé : Java 21. Le projet Maven déclare toutefois `java.version=17` dans [`backend/pom.xml`](./backend/pom.xml).
- Backend : Spring Boot 3.4.1, JDBC, `spring-security-crypto`, PostgreSQL.
- Frontend : pages statiques et JavaScript dans [`application/public/`](./application/public).
- SGBD : PostgreSQL 19, base configurée par défaut `maison_aurel_propre_20261222_2245`, hôte `localhost`, port `5432`, utilisateur `postgres`. Aucun mot de passe n'est consigné dans ce rapport.
- Copie staging vérifiée : `maison_aurel_stage_hotel_20261224_1418`; application de validation séparée sur le port 8084.
- Copie de sauvegarde vérifiée : [`pre_hotel_mission_20261224_141641.dump`](./database/backups/pre_hotel_mission_20261224_141641.dump), archive PostgreSQL lisible, 235 572 octets, 413 lignes d'inventaire TOC.
- Aucun fichier source applicatif n'a été modifié dans cette mission. Le dépôt avait déjà des changements non commités; ils ont été laissés intacts.

## État fonctionnel constaté

| Domaine | État observé | Preuve locale | Écart ou limite |
|---|---|---|---|
| Catégories et chambres physiques | Présent | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:82), tables `categorie_chambre`, `chambre` | Le modèle de chambre est séparé du modèle de catégorie. |
| Disponibilités et réservation | Présent | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:240) et `:378` | Une réservation multi-chambres est matérialisée par plusieurs réservations individuelles; pas de table de groupe/confirmation parent commune. |
| Modification / annulation | Présent | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:462) et `:1281` | Le statut stocké est `annulee` en minuscules, pas la valeur littérale `ANNULEE`. |
| Check-in / check-out | Présent | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:307) et `:339` | L'affectation de chambre physique est faite au check-in. |
| Séjour, services, facture | Présent | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:877), `:904`, `:1099` | Le check-out appelle la génération de facture en base. |
| Acompte / solde | Présent, paiement simulé | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:931), [`SimulatedPaymentGateway.java`](./backend/src/main/java/ma/aurel/SimulatedPaymentGateway.java) | Pas de passerelle bancaire réelle. |
| Restaurant et spa | Présent | [`RestaurantController.java`](./backend/src/main/java/ma/aurel/RestaurantController.java), [`SpaController.java`](./backend/src/main/java/ma/aurel/SpaController.java) | Les routes et tables dédiées existent; parcours authentifiés non rejoués dans cette mission. |
| Blanchisserie | Présent | [`WorkflowController.java`](./backend/src/main/java/ma/aurel/WorkflowController.java:346) | Les commandes et tarifs sont en base. |
| Rôles, permissions, shifts | Présent | [`Sessions.java`](./backend/src/main/java/ma/aurel/Sessions.java), [`WorkflowController.java`](./backend/src/main/java/ma/aurel/WorkflowController.java:121) | Pas d'optimiseur de planning de type simulation/affectation automatique observé. |
| État de chambre / propreté | Partiel | [`WorkflowController.java`](./backend/src/main/java/ma/aurel/WorkflowController.java:194) | Statut modifiable (`sale`, `propre`, `inspectee`, `prete`, `hors_service`), mais aucune tâche de nettoyage affectée avec échéance/priorité/historique d'intervention dédiée. |
| Maintenance | Partiel | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:599) | La maintenance est une catégorie de réclamation; pas de ticket métier dédié avec technicien, coût et étapes d'intervention. |
| Gestion des stocks | Absent comme module général | Inventaire des 43 tables dans [`DATABASE_34_TABLES_REPORT.md`](./DATABASE_34_TABLES_REPORT.md) | Aucun produit/fournisseur/mouvement/seuil de stock générique. |
| Finances / dépenses | Partiel | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:1011) | Vues d'occupation et de chiffre d'affaires présentes; pas de registre de dépenses. |
| Type client STANDARD | Absent dans l'état initial | Table `client`, colonnes vérifiées avant migration | Aucun champ `type_client` ou `type` dans `client` avant correction; il existe maintenant sur staging. |
| Montant total dans RESERVATION | Conforme à la consigne | Catalogue des colonnes restauré | Aucun champ `montant_total`; `montant_prevu` existe. |

## Comparaison des cinq dépôts GitHub

L'inspection a porté sur les README, arborescences et fichiers source/schema ciblés; les tests des dépôts tiers n'ont pas été lancés. Les liens ci-dessous pointent vers des fichiers publics. Aucun code, jeu de données ou visuel tiers n'a été importé.

| Dépôt et références examinées | Technologie et fonctionnalités implémentées constatées | Licence et décision |
|---|---|---|
| [tamer-guven/openHotel](https://github.com/tamer-guven/openHotel) — [`HousekeepingController.java`](https://github.com/tamer-guven/openHotel/blob/218fce09e5bab4964a2d382392f6b74109092946/backend/src/main/java/com/openhotel/controller/HousekeepingController.java), `ReservationController.java`, README | Java 21, Spring Boot, React/TypeScript/Vite, MySQL. Le contrôleur housekeeping fournit liste des tâches, démarrage et clôture; les contrôleurs couvrent réservations et facturation. Le README décrit aussi front desk, maintenance et stocks. | Pas de fichier LICENSE au niveau racine; la mention « open-source » ne précise pas les conditions de réutilisation. Aucun code ni actif copié. |
| [GeoffreyKarnbach/TaskInn](https://github.com/GeoffreyKarnbach/TaskInn) — [`CleaningTaskController.java`](https://github.com/GeoffreyKarnbach/TaskInn/blob/ca099e5bc42ef4bdffc408cc3a29f241e062842e/taskinn-backend/src/main/java/tuwien/taskinn/controller/CleaningTaskController.java), [`MaintenanceController.java`](https://github.com/GeoffreyKarnbach/TaskInn/blob/ca099e5bc42ef4bdffc408cc3a29f241e062842e/taskinn-backend/src/main/java/tuwien/taskinn/controller/MaintenanceController.java), [`MinibarController.java`](https://github.com/GeoffreyKarnbach/TaskInn/blob/ca099e5bc42ef4bdffc408cc3a29f241e062842e/taskinn-backend/src/main/java/tuwien/taskinn/controller/MinibarController.java) | Java 21, Spring Boot, Angular, H2 de démonstration. Les contrôleurs exposent réservation multi-chambres, housekeeping début/fin/skip, tickets de maintenance, minibar et inventaire, statistiques, factures et ordonnancement. | Aucun fichier LICENSE à la racine. Architecture Angular/JPA/H2 différente du frontend statique et du JDBC/PostgreSQL de Maison Aurel. Aucun code copié. |
| [njagial/HotelManagement](https://github.com/njagial/HotelManagement) — [`api/v1.py`](https://github.com/njagial/HotelManagement/blob/5b4ef042920b904b8a79d39d8a25b15832c1401b/api/v1.py), [`models.py`](https://github.com/njagial/HotelManagement/blob/5b4ef042920b904b8a79d39d8a25b15832c1401b/models.py), [`database/init.sql`](https://github.com/njagial/HotelManagement/blob/5b4ef042920b904b8a79d39d8a25b15832c1401b/database/init.sql) | Flask/Python, React/Vite, PostgreSQL, Redis/Celery. Le code expose CRUD chambres/réservations, check-in/out, services, factures et rapports. La réservation stocke un montant total et le schéma utilise des suppressions en cascade, contrairement aux règles de conservation de Maison Aurel. | Aucun fichier LICENSE à la racine. Code et règles de suppression non réutilisés. |
| [Aremo1/RHOSAM-HOTEL-PREMIUM](https://github.com/Aremo1/RHOSAM-HOTEL-PREMIUM) — [`backend/src/server.js`](https://github.com/Aremo1/RHOSAM-HOTEL-PREMIUM/blob/3dfda8764ab95020e2a14725336ba341c6e4f4d2/backend/src/server.js), `frontend/src/App.jsx`, tests guest/payments/staff | Node/Express, React, PostgreSQL. Le code du serveur déclare des tables et routes de housekeeping, maintenance, restaurant, spa, expériences, folios, dépenses, employés et notifications. | README avec badge et déclaration MIT, mais aucun fichier LICENSE racine contenant le texte de licence. Conditions non vérifiables complètement; aucun code, donnée ou image copié. |
| [Dig2005/S.B-Group-Hotel-Management-System-](https://github.com/Dig2005/S.B-Group-Hotel-Management-System-) — [`BookingController.java`](https://github.com/Dig2005/S.B-Group-Hotel-Management-System-/blob/7dc63ea9af48e77213d3265ff13afc895550d3a3/server/src/main/java/com/jobportal/controller/BookingController.java), [`ReportController.java`](https://github.com/Dig2005/S.B-Group-Hotel-Management-System-/blob/7dc63ea9af48e77213d3265ff13afc895550d3a3/server/src/main/java/com/jobportal/controller/ReportController.java), README | React, Spring Boot/JPA, MySQL, Java 26 déclaré. Le contrôleur implémente création/liste/consultation/annulation de booking et un rapport de bookings; le prix par nuit est codé en dur dans le contrôleur. | Pas de fichier LICENSE. Le README autorise à « modifier et étendre » sans fournir de licence standard complète; prix en dur et stack incompatible. Aucun code copié. |

## Éléments récupérables comme idées, pas comme code importable

- Les workflows housekeeping affectation → démarrage → inspection → clôture et le suivi des tickets de maintenance sont les meilleurs concepts manquants côté opérations.
- Les contrôles de disponibilité multi-chambres et l'affichage des chambres pour le check-in méritent une comparaison fonctionnelle avec le flux actuel.
- Les opérations d'inventaire et les frais minibar sont des domaines distincts des charges de séjour déjà gérées.
- Les contrôleurs et modèles tiers ne sont pas des preuves d'interopérabilité; aucune intégration tierce n'a été essayée.
- Les quatre dépôts sans licence claire et le dépôt dont le texte de licence manque n'ont fourni aucun artefact légalement réutilisé. Toute implémentation future doit être écrite selon les règles de Maison Aurel, pas copiée.

## Décisions de sécurité et de conservation

La base active a été interrogée en lecture seule. La sauvegarde et le staging sont vérifiés; la base active n'a reçu aucune écriture. La cible de 34 tables est déclarée **non atteinte** et ne sera pas imposée par suppression ou fusion spéculative. La liste et l'analyse de chacune des 43 tables sont dans [`DATABASE_34_TABLES_REPORT.md`](./DATABASE_34_TABLES_REPORT.md).
