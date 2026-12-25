# Rapport des tests — MAISON AUREL

Date : 24 décembre 2026. Les statuts ci-dessous distinguent les vérifications faites dans cette mission des résultats historiques conservés par le projet.

## Résultats exécutés dans cette mission

| Test | Statut | Résultat et preuve |
|---|---|---|
| Connexion à PostgreSQL en lecture seule | **RÉUSSI** | `current_database=maison_aurel_propre_20261222_2245`, `current_user=postgres`, `localhost:5432`. |
| Sauvegarde de la base de référence | **RÉUSSI** | [`pre_hotel_mission_20261224_141641.dump`](./database/backups/pre_hotel_mission_20261224_141641.dump), 235 572 octets; `pg_restore --list` a lu 413 entrées d'archive. |
| Restauration staging | **RÉUSSI** | `pg_restore --exit-on-error` a restauré `maison_aurel_stage_hotel_20261224_1418`; requête cataloguée : 43 tables publiques. |
| Intégrité cataloguée du staging | **RÉUSSI** | 488 contraintes, aucune non-validée; aucun index invalide. Les clés étrangères et uniques sont appliquées par PostgreSQL. |
| Tables, vues, triggers | **RÉUSSI — inventaire** | 43 tables, 11 vues, 24 triggers non internes; détails dans [`DATABASE_34_TABLES_REPORT.md`](./DATABASE_34_TABLES_REPORT.md). |
| Limite `nb_chambres` | **RÉUSSI — contrainte SQL** | `CHECK (nb_chambres >= 1 AND nb_chambres <= 4)` constaté sur `reservation`. |
| Anti-chevauchement physique | **RÉUSSI — contrainte SQL** | Exclusion GiST `reservation_num_chambre_active_daterange_excl` présente pour les états actifs. Aucun test concurrent d'insertion n'a été exécuté dans cette mission. |
| Absence de `montant_total` dans `reservation` | **RÉUSSI** | Requête `information_schema.columns` : 0 colonne correspondante; `montant_prevu` est présent. |
| Type client `STANDARD` | **ÉCHEC dans le relevé initial — corrigé sur staging** | La colonne était absente avant la migration; voir « Rejeu complémentaire après correction staging ». |
| Saisons demandées | **ÉCHEC — données divergentes** | Le staging contient 15 périodes (2025–2028) et pas les quatre plages exactes demandées pour novembre 2026–octobre 2027. Aucun tarif n'a été modifié. |
| API de catégories | **RÉUSSI** | `GET /api/categories` sur `localhost:8084` : HTTP 200. |
| API de disponibilités | **RÉUSSI — réponse HTTP** | `GET /api/disponibilites?arrivee=2027-07-10&depart=2027-07-12&personnes=2` sur staging : HTTP 200. Le scénario de réservation complet n'a pas été soumis. |
| API des offres | **RÉUSSI — réponse HTTP** | `GET /api/offres` sur staging : HTTP 200. Aucun booking d'offre authentifié n'a été créé. |
| Pages publiques et statiques | **PARTIEL — frontal séparé** | Le serveur Node frontal sur `localhost:5001` a servi `booking.html` en HTTP 200; le backend seul sur `localhost:8084` ne sert pas cette page (HTTP 404). Le proxy frontal a été fixé vers l'API staging 8084. |
| Redirection espace staff/favoris non authentifié | **RÉUSSI** | Le navigateur redirige `staff.html` et `favoris.html` vers `login.html?next=…`; aucune session personnelle n'a été utilisée. Captures dans [`screenshots/final/`](./screenshots/final/). |
| Images publiques (échantillon) | **RÉUSSI — vérification HEAD** | Six URLs échantillonnées sur staging ont répondu HTTP 200. Un contrôle `naturalWidth` initial a vu des images hors écran encore en lazy-load; cela ne prouve pas une image cassée. Pas d'affirmation sur chaque fichier. |
| Syntaxe des scripts frontend | **RÉUSSI** | `node --check` sur chaque fichier `.js` de `application/public/js/`. |
| Suite backend réexécutée | **NON TESTÉ dans le relevé initial; rejouée ensuite** | La première commande `mvn` n'était pas disponible dans le `PATH`; Maven 3.10.2 du cache a ensuite exécuté la suite hors ligne avec 68 tests, 0 échec, 0 erreur et 0 ignoré (voir le rejeu complémentaire ci-dessous). |

## Captures réelles sur staging

Captures prises depuis le navigateur contre le serveur de staging sur le port 8084 :

- [Accueil](./screenshots/final/home.png)
- [Réservation](./screenshots/final/booking.png)
- [Chambres](./screenshots/final/rooms.png)
- [Restaurant](./screenshots/final/restaurant.png)
- [Spa](./screenshots/final/spa.png)
- [Blanchisserie](./screenshots/final/laundry.png)
- [Offres publiques](./screenshots/final/offers.png)
- [Accès staff non authentifié](./screenshots/final/staff.png)
- [Accès favoris non authentifié](./screenshots/final/favorites.png)

Les deux dernières captures montrent la page de connexion, pas un tableau de bord employé ou client.

## Scénarios non exécutés / non certifiés

| Scénario | Statut | Raison |
|---|---|---|
| Création, modification et annulation de réservation sur staging | **NON TESTÉ** | Aucune session client/personnel dédiée n'a été utilisée; aucune nouvelle donnée de réservation n'a été créée. |
| Affectation/check-in/check-out et facture | **NON TESTÉ dans cette mission** | L'API répond, mais aucun cycle authentifié n'a été soumis. Des résultats de test historiques figurent dans les artefacts antérieurs; ils n'ont pas été rejoués ici et ne sont pas repris comme preuve de cette mission. |
| Restaurant, spa, blanchisserie en session | **NON TESTÉ dans cette mission** | Les pages sont servies, mais les opérations nécessitent une session/écriture staging et n'ont pas été exécutées. |
| Permissions par rôle | **NON TESTÉ dans cette mission** | Aucun login admin, réception, housekeeping ou client. |
| Housekeeping, maintenance et stock général | **ÉCHEC — fonctionnalités métier absentes ou partielles** | Les états des chambres et réclamations existent, mais aucun cycle complet de tâches de nettoyage/tickets/stock n'a été constaté. |
| Exactement 34 tables | **ÉCHEC — 43 constatées** | La cible imposerait des fusions non validées; aucune table ni donnée n'a été supprimée. |
| Tests des cinq dépôts GitHub | **NON TESTÉ** | Inspection documentaire/source uniquement; leurs suites n'ont pas été lancées. |

## Rejeu complémentaire après correction staging — 24 décembre 2026

Les statuts et preuves ci-dessous complètent le relevé précédent; ils ne transforment pas les scénarios explicitement non testés en tests réussis.

| Test complémentaire | Statut | Résultat et preuve |
|---|---|---|
| Migration corrective sur staging | **RÉUSSI** | `database/migration_facturation_client_standard.sql` exécuté avec `ON_ERROR_STOP`; `COMMIT` confirmé sur `maison_aurel_stage_hotel_20261224_1418`. La sauvegarde antérieure à migration est [`pre_correction_20261224_1437.dump`](./database/backups/pre_correction_20261224_1437.dump). |
| Type client | **RÉUSSI** | 52 clients; 0 valeur différente de `STANDARD`; la colonne est `NOT NULL DEFAULT 'STANDARD'`. |
| Facturation des prestations | **RÉUSSI — transaction SQL** | `database/tests/test_facturation_services.sql`: consommation `demandee` exclue, consommation `livree` facturée, solde de check-out et facture cohérents; le test a terminé par `ROLLBACK`. |
| Anti-chevauchement physique | **RÉUSSI — transaction SQL** | Une deuxième réservation confirmée ne peut pas recevoir la même chambre pour des dates qui se chevauchent; la contrainte d'exclusion a rejeté l'affectation. Le test s'est terminé par `ROLLBACK`. |
| Suite backend Maven | **RÉUSSI** | Maven 3.10.2 trouvé dans le cache local et exécuté hors ligne : 68 tests, 0 échec, 0 erreur, 0 ignoré. La commande `mvn` échouait seulement parce que Maven n'était pas dans le `PATH`; Java 21 est compatible avec la cible déclarée Java 17 et Spring Boot 3.4.1. |
| Recherche de disponibilité dans le navigateur | **RÉUSSI — lecture seule** | Frontend `localhost:5001` (Node) via proxy vers le backend `localhost:8084` (staging), période du 15 au 17 janvier 2027, deux adultes : la page a affiché les catégories disponibles, leur quantité et prix calculé depuis les données de staging. Aucun bouton final de réservation n'a été soumis. |
| Envoi OTP par inscription et mot de passe oublié | **RÉUSSI — acceptation SMTP** | Deux requêtes réelles depuis l'interface staging (inscription et reset) ont été acceptées par SMTP; les journaux confirment l'adresse du compte comme destinataire et un OTP par usage. Aucun code n'a été lu/exposé. |
| Réception boîte, vérification OTP et changement de mot de passe | **PARTIEL — confirmation utilisateur** | L'utilisateur confirme la réception des deux e-mails et rapporte une saisie réussie dans l'application, mais l'agent n'a pas observé l'étape. Le dernier compte test staging reste `email_verifie=false`, `statut_compte=actif`; la connexion authentifiée n'est pas démontrée. Aucun code n'a été partagé dans le chat. |
| Scénario complet via API/espace client (réservation, check-in, service, paiements, facture, check-out) | **NON TESTÉ de bout en bout** | Les règles de facturation/check-out et le conflit de chambre ont été exercés dans une transaction PostgreSQL rollback-only. Un compte client de test non vérifié a été créé pour l'essai e-mail; aucune réservation ou paiement n'a été créé. |
| Réclamations, rôles employés et statistiques | **NON TESTÉ de bout en bout** | Les endpoints et permissions existent, mais aucun scénario authentifié complet n'a été soumis dans cette passe. |
| E2E complet des pages | **NON TESTÉ sur staging** | La configuration Playwright impose le port 8083; ce port était occupé par un service dont la base n'était pas vérifiée. Le test a été interrompu après constat, et ses résultats ne sont pas comptés comme preuve staging. |

### État staging après le test

La connexion de l'application a été observée sur `maison_aurel_stage_hotel_20261224_1418`. Après le `ROLLBACK` SQL et avant l'essai e-mail, les volumes étaient 52 clients, 62 réservations, 11 séjours, 33 paiements, 10 factures et 7 consommations. L'inscription de test a ensuite ajouté un seul client : l'état courant est 53 clients `STANDARD`, 62 réservations, 11 séjours, 33 paiements, 10 factures et 7 consommations. Une demande OTP d'inscription et une demande de reset sont présentes; les codes restent hachés et non lus. Le compte de test reste non vérifié. PostgreSQL ne rollback pas les séquences `nextval`; des trous d'identifiants de test peuvent exister, mais aucune ligne opérationnelle préexistante n'a été modifiée.

Un écart financier préexistant a été détecté dans une facture sur dix: son montant enregistré inclut une consommation non effectuée. Cette facture n'a pas été modifiée. Toute correction ou réémission exige une décision métier explicite.

## Règles de données relevées

- La base utilise le statut `annulee` en minuscules, pas la chaîne littérale `ANNULEE`.
- La capacité `1..4` est validée en base.
- Les tarifs par catégorie/saison, la facture et le check-out sont implémentés.
- Au relevé initial, le type `STANDARD` n'était pas représenté dans la table client; la migration staging l'a depuis ajouté.
- Les périodes saisonnières réellement présentes ne correspondent pas aux quatre dates imposées dans le prompt.
- À la date du relevé initial, le staging n'avait reçu aucune migration métier; voir les résultats exécutés ensuite ci-dessus. La base active n'a reçu aucune écriture.
