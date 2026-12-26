# Progression MAISON AUREL

## Lot 1 — restauration vierge et amorçage admin

- Fait : `db/01_schema.sql` est limité au schéma applicatif public (31 tables, 7 vues); aucun serveur FDW ou référence à `maison_aurel`/aux schémas de comparaison ne subsiste. La dépendance `btree_gist` est créée avant les index GiST.
- Historique du lot 1 : `db/03_donnees_activite.sql` était intentionnellement vide; le jeu de validation cohérent est ajouté au Lot H ci-dessous.
- Historique du lot 1 : `db/06_seed_admin.sql` lisait `MAISON_AUREL_ADMIN_PASSWORD`; son contrôle initial refusait toute base où un compte existait. Le contrôle a été adapté au Lot H pour refuser seulement si un employé admin existe déjà.
- Fait : les deux anciens scripts de comptes de démonstration sous `database/` n'ont plus de hashes BCrypt statiques; ils exigent `AUREL_VALIDATION_DEMO_PASSWORD` et génèrent les hashes à l'exécution. L'expression env/BCrypt a été vérifiée isolément; les scripts complets n'ont pas été rejoués, car leurs fixtures préexistantes ne sont pas dans la base vierge du lot 1. La recherche globale de littéraux BCrypt ne retourne plus de résultat.
- Preuve restauration : sur la base de staging neuve `maison_aurel_lot1_0a4b1f7b`, `dropdb`/`createdb`, puis les scripts `db/01` à `db/06` avec `psql -v ON_ERROR_STOP=1` ont tous terminé avec `exit_code=0`.
- Preuve HTTP sur 8083 relié à cette base : connexion admin 200; inscription client 200; OTP envoyé à un SMTP sink local puis vérifié 200; connexion client 200; disponibilité 200 (13 chambres); réservation 200 (n° 1, total 360,00); acompte 200 (108,00 via l'API finance admin); « Mes réservations » 200 et réservation présente.
- Preuve PostgreSQL : 2 comptes, 1 client, 1 employé admin, 1 réservation et 1 paiement; la réservation n° 1 est `confirmee` avec un acompte de 108,00. Les contrôles FK du moteur sont actifs.
- Sécurité/environnement : aucun appel au port 8080 ni écriture sur `maison_aurel`. Après le test, le backend préexistant a été remis sur 8083 et son staging initial; la base de preuve reste disponible.
- Limites du lot 1 : le SMTP sink était local (pas de preuve de livraison par un fournisseur SMTP réel); le parcours formulaire navigateur et le mode log explicite sont couverts au Lot J ci-dessous.

## Lot A — inventaire croisé

- Fait : 37 pages HTML, 72 routes Spring et 36 tables/vues détectées inventoriés.
- Fait : matrices CSV/Markdown générées depuis le dépôt.
- Reste : classement navigateur ligne par ligne des 1 093 éléments DOM/JS et vérification manuelle complète.

## Lot B — front vers backend/base

- Fait : scripts `db/02` ne contiennent plus de comptes, clients, OTP ni secrets/hashes.
- Fait : tables `parametre`, `otp_request`, colonnes horaires/devise/image URL ajoutées par migration idempotente.
- Fait : 62 références images locales vérifiées, aucune référence manquante.
- Reste : alimenter toutes les lignes `image_url` et relier les textes éditoriaux par page.

## Lot C — backend/base vers front

- Fait : disponibilité, réservation, acompte, check-in, consommation, facture et checkout branchés.
- Fait : CRUD employés ajouté via API staging.
- Fait : configuration hôtel ajoutée via API staging.
- Reste : CRUD employé complet avec suppressions logiques/UI complète et écrans de toutes les fonctionnalités manquantes.

## Lot D — images/textes/browser

- Fait : 8 tests Playwright réussis, 1 ignoré.
- Fait : captures accueil, booking, login et staff dans `docs/audit/screens/`.
- Fait : aucune référence JPG locale manquante détectée.
- Reste : parcours complet navigateur client/réception/admin avec tous les écrans.

## Lot E — écarts restants

- Fait : RG12 testé dans les deux cas de remboursement.
- Fait : mot de passe harmonisé, OTP persistant dans `otp_request`.
- Fait : employés/configuration testés HTTP staging.
- Fait : matrice 72 routes générée.
- Reste : SMTP réel, CRUD complet employés/référentiels, blocage employé HTTP, 72 routes × rôles exécutées.

## Reprise

Continuer sur le backend 8083 avec la base staging. Ne jamais appliquer les migrations ou lancer les scripts de données sur `8080`/`maison_aurel` sans approbation explicite.

## Lot F — point d'entrée de validation Spring

- Fait : `backend/src/main/resources/application.properties` utilise `SERVER_PORT` avec 8083 par défaut et exige `DB_NAME`; aucun repli sur `maison_aurel` n'est configuré.
- Fait : `docs/audit/port_5000.md` marque `application/server.js` obsolète pour le parcours validé et confirme que `app.py` est absent du dépôt. Le serveur Node n'a pas été lancé.
- Fait : `db/02_donnees_base.sql` corrige l'encodage du nom de rue dans le seed de l'hôtel. La ligne équivalente, uniquement dans la base jetable `maison_aurel_lot1_0a4b1f7b`, a été corrigée et ses octets UTF-8 vérifiés; l'API masque ensuite les coordonnées de démonstration.
- Preuve build/tests : Maven `package` réussi; 15 tests exécutés, 0 échec, 0 erreur, 0 ignoré.
- Preuve HTTP : JAR recompilé démarré par variables d'environnement `SERVER_PORT=8083` et `DB_NAME=maison_aurel_lot1_0a4b1f7b`; `GET /` = 200 (9 205 octets), `GET /api/configuration` = 200. `Get-NetTCPConnection` confirme le PID Spring 33276 sur `127.0.0.1:8083`.
- Limite système : un processus Python préexistant et non attribué au dépôt écoute sur 5000 (PID 31672, relevé précédent). Il n'a pas été arrêté dans cet environnement potentiellement partagé. Il est donc vérifié que le JAR MAISON AUREL n'écoute que sur 8083, mais **non vérifié** qu'un seul port applicatif existe sur toute la machine.
- Écart du décompte des tables : `db/01_schema.sql` et le staging merge actuel exposent chacun 31 tables et 7 vues. L'ancienne base nommée `maison_aurel_validation_20261218_142200` en expose 27 et 7, pas 29; les deux tables visées par l'écart de 29 ne peuvent donc pas être identifiées avec ces bases. `fusion_archive_reservation_validation` contient 12 anciennes lignes dans le staging merge et 0 dans la base neuve : archive technique à conserver, sans écran métier.
- Reste : reconstruire un nouveau staging après toute modification de migration; identifier la référence exacte du schéma à 29 tables; vérifier et intégrer le formulaire de configuration ainsi que la gestion d'employés; poursuivre les parcours Playwright client/réception/admin, la matrice des permissions observées, les données de démonstration, la matrice de cohérence et le rapport v5.

## Lot G — administration hôtel/employés et encodage des seeds

- Fait : l'écran admin de `staff.html` consomme maintenant `GET /api/configuration` et enregistre par `PUT /api/admin/configuration`; les champs obligatoires restent requis.
- Fait : l'écran affiche la liste des employés, rôles/hôtels chargés depuis PostgreSQL, création d'un compte avec règle de mot de passe, modification des champs et blocage/désactivation.
- Fait : `GET /api/admin/hotels` fournit les choix d'hôtels; il est protégé par `users.manage`. Les routes existantes `/api/admin/employes` GET/POST/PUT sont réutilisées, aucun endpoint de liste dupliqué.
- Fait : correction du GET employés : les jointures explicites évitent la colonne `id_compte` ambiguë. Le blocage valide l'état, interdit l'auto-blocage et ferme les sessions des comptes concernés.
- Fait : 47 lignes mojibakées de `db/02_donnees_base.sql` ont été corrigées par conversion réversible; une reconstruction neuve confirme les octets UTF-8 de « Chambre Supérieure » et « Dîner trois plats ».
- Preuve reconstruction : base `maison_aurel_admin_ui_utf8_20261220`, créée vide; `db/01` à `db/06` ont été appliqués avec `ON_ERROR_STOP=1`; résultat 31 tables, 7 vues et un compte admin. Le mot de passe admin n'est pas conservé dans le dépôt ni le rapport.
- Preuve tests : `mvn package` réussi, 19 tests exécutés, 0 échec, 0 erreur, 0 ignoré; `node --check application/public/js/staff.js` réussi.
- Preuve navigateur/API/SQL sur 8083 et cette base isolée : connexion admin navigateur réussie; la liste des employés est visible; création employé, changement de rôle en `housekeeping`, blocage et sauvegarde configuration via formulaires réussis. SQL confirme 2 employés, employé n°2 avec rôle `housekeeping` et compte `bloque`, ainsi que les horaires de test persistés. `GET /api/configuration` = 200 après écriture.
- Fait : captures `admin.png`, `admin-employees.png`, `admin-settings.png` enregistrées sous `docs/audit/screens/`; les tailles vérifiées sont respectivement 793 242, 43 824 et 11 334 octets.
- Preuve Playwright : suite complète disponible sur 8083 : 9 réussis, 1 ignoré avec motif explicite (le workflow client requiert `E2E_CLIENT_EMAIL` et `E2E_CLIENT_PASSWORD`, non définis pour cette base admin neuve).
- Limite système : le JAR MAISON AUREL écoute uniquement sur 8083, mais un processus non identifié écoute toujours sur 5000 (PID 9176); le critère global d'un seul port reste non vérifié.
- Reste : les parcours client/réception et la matrice des 72/73 routes restent à exécuter.
- Fait au Lot H : les données d'activité de `db/03` sont désormais présentes; voir les résultats exécutés ci-dessous.

## Lot H — fixtures d'activité et reconstruction PostgreSQL

- Fait : `db/03_donnees_activite.sql` crée deux clients et deux employés de validation, puis trois réservations (en cours, terminée et à venir), deux séjours, quatre consommations (dont blanchisserie et demande de service), trois paiements, une facture, une réclamation, un avis et deux shifts.
- Fait : les comptes de validation utilisent des adresses `@validation.invalid`; le mot de passe aléatoire n'est jamais conservé et seul son hash runtime est stocké. Aucun secret/hash fixe n'est ajouté au dépôt. Le script crée `pgcrypto` avant son usage et est réexécutable sans doublons, y compris après `db/06`.
- Fait : `db/06_seed_admin.sql` n'interdit plus les comptes client/employé déjà insérés; il refuse l'amorçage seulement lorsqu'un employé ayant le rôle admin existe.
- Preuve reconstruction SQL : base fraîche `maison_aurel_activity_validation_full_20261220`; `db/01_schema.sql` à `db/06_seed_admin.sql` appliqués dans l'ordre avec `ON_ERROR_STOP=1`; réexécution de `db/03` réussie. Vérification : 31 tables, 7 vues, 2 clients, 3 employés dont 1 admin, 3 réservations, 2 séjours, 4 consommations, 3 paiements, 1 facture, 1 réclamation, 1 avis, 2 shifts. Le séjour actif est `en_cours` dans une chambre `occupee`; les paiements du séjour clôturé totalisent exactement la facture (551,00).
- Preuve rebuild + HTTP : une seconde base vierge `maison_aurel_activity_validation_http_20261220` a reçu `db/01` à `db/06`; le JAR recompilé sert le front/API et cette base sur 8083. `GET /` = 200, `GET /api/configuration` = 200, `POST /api/auth/connexion` admin = 200/role admin, `GET /api/admin/employes` = 200. Le mot de passe de validation a été généré à l'exécution et n'est pas publié. (Pour le test HTTP, le secret admin a été renouvelé dans cette seule base de validation avec `crypt()` car la variable d'environnement du processus de seed n'était plus disponible.)
- Preuve navigateur : test Playwright réel `admin can open the hotel configuration and employee screens` = 1 réussi, 0 échoué, sur `http://127.0.0.1:8083`.
- Preuve compilation/tests : `mvn package` réussi avec Maven 3.10.2 du cache local; 19 tests, 0 échec, 0 erreur, 0 ignoré. Le premier package a été bloqué par le JAR encore ouvert; après arrêt du PID du JAR 8083 identifié, le package a réussi.
- Sécurité/environnement : seules des bases `maison_aurel_activity_validation_*` ont été créées/modifiées; aucun appel au port 8080 ni écriture sur `maison_aurel`. `Get-NetTCPConnection` a vérifié le JAR du projet sur 8083. Le processus externe inconnu sur 5000 signalé au Lot G reste non attribué et n'a pas été arrêté; la contrainte d'un unique port applicatif sur toute la machine reste non vérifiée.
- Fait au Lot J : inscription client, vérification OTP et connexion ont été exercées dans le navigateur sur cette base.
- Reste : les comptes clients de fixture ont des secrets inconnus et ne servent pas à une connexion. Les parcours client réservation/paiement/blanchisserie/annulation, remboursement par API, workflows réception/check-in/checkout, matrice permissions observées, comptage des orphelins, MERISE et rapport PDF v5 restent à faire.

## Lot I — blanchisserie: contrôle de rôle et flux API

- Fait : les routes existantes `GET/POST /api/laundry/orders` et `PUT /api/laundry/orders/{id}/status` sont utilisées sans endpoint dupliqué. Le client peut demander une commande pendant un séjour actif; l'API lit le tarif du service en base et le déclencheur PostgreSQL contrôle l'article, le séjour et les transitions.
- Fait : l'espace client de services permet de commander et suivre les commandes; l'espace employé présente la file et le parcours de statuts. Correction frontend : le rôle Finance garde la consultation mais ne voit plus un sélecteur d'état qu'il n'a pas le droit d'utiliser; réception et blanchisserie gardent les contrôles.
- Preuve navigateur : tests Playwright des rôles finance (lecture seule) et laundry (contrôle disponible), 2 réussis, 0 échec. Ces deux tests simulent les réponses API pour isoler l'affichage du rôle.
- Preuve API/persistance réelle : sur la base de validation connectée à 8083, connexion du compte blanchisserie = 200; `POST /api/laundry/orders` = 200; `GET /api/laundry/orders` = 200; cinq transitions successives `lavage`, `sechage`, `repassage`, `prete`, `livree` via `PUT` = 200 chacune. SQL confirme une ligne de commande `livree`, facturée à 14,00 depuis le tarif service PostgreSQL. Le mot de passe temporaire est généré/hashé uniquement dans la base de validation et n'est pas publié.
- Limite : le parcours client navigateur de commande/suivi et le checkout qui ajoute cette commande réelle à une nouvelle facture n'ont pas encore été exécutés. Le test Playwright de permission n'est pas une preuve d'écriture.

## Lot J — mode OTP explicite et parcours client navigateur

- Fait : `OTP_MODE=smtp` est le mode par défaut; SMTP manquant/erreur produit une erreur explicite sans bascule silencieuse. `OTP_MODE=log` est un opt-in de validation : le code est journalisé côté backend, jamais retourné par l'API, et la réponse indique qu'aucun e-mail n'a été envoyé. Les réponses de récupération restent génériques pour ne pas révéler l'existence d'un compte.
- Fait : les pages inscription, vérification, mot de passe oublié et réinitialisation affichent un texte compatible avec le mode configuré; le mode est transmis par la réponse API. Le mode log est documenté dans `docs/audit/OTP_mode_validation.md`.
- Preuve tests backend : `mvn package` réussi; 21 tests, 0 échec, 0 erreur, 0 ignoré. Les tests AuthController vérifient la réponse explicite en mode log et l'appel SMTP en mode smtp.
- Preuve navigateur réelle : `OTP_MODE=log`, `POST /api/auth/inscription` via le formulaire = 200, page de vérification indique explicitement qu'aucun e-mail n'a été envoyé; code lu uniquement depuis le journal local, puis vérification OTP et connexion via le navigateur réussies. SQL confirme compte actif/vérifié et OTP marqué utilisé. Aucun fournisseur SMTP n'a été contacté.
- Captures Playwright conservées : `client-otp-log-pending.png` (1 118 672 octets), `client-otp-verified.png` (1 129 974 octets), `client-account-authenticated.png` (1 288 961 octets), dans `docs/audit/screens/`.
- Sécurité/environnement : le mot de passe et code OTP ne sont pas dans le dépôt ou ce rapport; les journaux temporaires contenant l'OTP ont été supprimés après arrêt de l'instance log. Le JAR de validation a été redémarré sur 8083 en `OTP_MODE=smtp`; `GET /` et `GET /api/configuration` = 200. Aucun accès à 8080 ou `maison_aurel`.
- Reste : l'utilisation d'un fournisseur SMTP réel n'est pas vérifiée. Le parcours connecté après authentification (réservation, paiement client, blanchisserie, annulation/remboursement) n'est pas terminé. Le Lot K ajoute uniquement une simulation interne; aucun encaissement réel n'est possible.

## Lot K — paiement client simulé (aucun encaissement réel)

- Fait : nouvelle abstraction Java `PaiementGateway` et implémentation `SimulatedPaymentGateway`, sélectionnée par `PAYMENT_GATEWAY` (défaut `simulated`). L'interface client identifie explicitement « Simulation » et interdit d'utiliser une carte réelle. Seul le numéro de test explicitement accepté est approuvé; le numéro de test refusé décline, et tous les autres numéros sont refusés.
- Fait : `POST /api/client/paiements` exige un compte client, vérifie le propriétaire de la réservation (403 si elle appartient à un autre client), rejette tout montant fourni, calcule l'acompte depuis `montant_prevu × taux_acompte` ou le solde depuis `v_note_sejour`, puis valide le format, la date d'expiration, le CVV et Luhn côté serveur. Le frontend valide également Luhn. La route historique `POST /api/paiements` reste soumise aux permissions du personnel.
- Fait : seules la marque, les quatre derniers chiffres, un statut et une référence `SIM-*` sont ajoutés à `paiement`; ni numéro complet, ni CVV, ni date d'expiration ne sont persistés. L'insertion déclenche la confirmation SQL existante de la réservation et le journal d'audit PostgreSQL; une entrée `paiement.simulation` conserve également la référence et les métadonnées non sensibles.
- Fait : migration idempotente `db/07_paiement_simule.sql`; la validation SQL de l'acompte est alignée sur le montant prévu et le taux de l'hôtel. `db/apply_to_prod.ps1` référence cette migration mais n'a pas été exécuté.
- Preuve reconstruction : base neuve `maison_aurel_payment_sim_validation_20261220_025958_c616a013`; scripts `db/01` à `db/07` avec `ON_ERROR_STOP=1` réussis. Vérification : 31 tables, 7 vues, 3 paiements seed, 1 admin. Réexécution de `db/07` et de `db/03` réussie; comptes et lignes seed non dupliqués.
- Preuve build/tests : `mvn package` réussi; 29 tests, 0 échec, 0 erreur, 0 ignoré. Tests ciblés de passerelle : Luhn, format/expiration/CVV, carte refusée et numéro Luhn valide non autorisé; tests contrôleur : montant calculé côté serveur, montant client refusé et réservation d'un autre client interdite.
- Preuve HTTP sur 8083 et cette base : inscription/vérification OTP en mode `log`/connexion des deux clients = 200; acompte simulé = 200 (108,00 calculé par l'API sur un prévu de 360,00 à 30 %); carte test refusée = 402 sans écriture; numéro Luhn valide non affiché = 400; montant falsifié = 400; réservation d'un autre client = 403; client sur `POST /api/paiements` = 403.
- Preuve Playwright réel : paiement accepté depuis le dossier de réservation et paiement refusé dans le formulaire client = 2 réussis, 0 échec, 0 ignoré. Captures : `client-payment-simulation-success.png` (1 131 746 octets) et `client-payment-simulation-declined.png` (918 997 octets), dans `docs/audit/screens/`.
- Preuve SQL : paiements simulés finaux des scénarios HTTP (réservation 8) et navigateur (réservation 10) enregistrés comme `acompte`, `carte_simulee`, `simulee_reussie`, montant 108,00, Visa, suffixe 4242, avec une ligne d'audit `paiement.simulation` chacun; réservations correspondantes `confirmee`. Les réservations 9 et 11 refusées restent `en_attente`, avec 0 ligne de paiement. Vérification information_schema : 0 colonne numéro de carte/CVV/expiration.
- Sécurité/environnement : tous les essais sur la copie de validation ci-dessus, seul le JAR MAISON AUREL écoutait sur 8083 et aucun listener 8080 n'était présent; aucune requête ni écriture sur `maison_aurel`. Les journaux OTP temporaires ont été supprimés. Le JAR a été remis sur 8083 avec `OTP_MODE=smtp`; GET `/` et `/api/configuration` = 200.
- Limite obligatoire : ce flux ne débite rien, ne constitue pas un paiement réel et ne doit pas être présenté comme tel dans une comptabilité ou en production. Aucun PSP/Stripe n'est configuré. L'acompte de test simule la confirmation de réservation uniquement.

## Lot L — RG12, F11 et parcours métier navigateur

- Fait : le remboursement RG12 par annulation client crée une ligne en attente seulement si l'annulation respecte le délai hôtelier. Un acompte `carte_simulee` est associé au remboursement en attente par le mode de destination `carte`; il n'est pas marqué comme transaction simulée réussie. Aucun transfert d'argent réel n'est déclenché.
- Preuve HTTP RG12 sur le staging nommé ci-dessus, date SQL `2026-12-20` : réservation n° 12 (arrivée 2026-12-27), acompte simulé 138,00, puis `POST /api/reservations/12/annuler` = 200, `remboursements_crees=1`, statut `a_traiter`. Réservation n° 13 (arrivée 2026-12-21), acompte simulé 69,00, puis `POST /api/reservations/13/annuler` = 200, `remboursements_crees=0`, statut `aucun`. Les deux réservations annulées restent visibles au client après rechargement. SQL confirme une ligne de remboursement de 138,00, liée au paiement d'origine n° 8, et aucune ligne de remboursement pour la réservation n° 13.
- Fait : correction du GET client/staff des séjours : la jointure vers `reservation` est maintenant qualifiée contre `sejour`, car la vue `v_note_sejour` expose déjà `num_reservation`; la jointure `USING` échouait avec « nom commun ... apparaît plus d'une fois ». Le GET client `/api/sejours` retourne maintenant 200 et le séjour actif.
- Fait : les articles agrégés de `GET /api/laundry/orders` sont sérialisés en texte JSON pour le contrat HTTP consommé par le frontend. Le front parse le tableau et signale une réponse de forme invalide au lieu de la masquer comme une liste vide. Vérification réelle : HTTP 200, deux commandes, `articles` est un tableau JSON parseable.
- Fait : métriques F11 recalculées depuis l'API admin et une requête SQL reproduisant les filtres de la route; comparaison des lignes API/SQL = PASS. Valeurs (taux en %) : 2026-11 `2/570`, 0,35 %, ADR 240,00 €, RevPAR 0,84 €; 2026-12 `3/589`, 0,51 %, ADR 213,33 €, RevPAR 1,09 €; 2027-01 `4/589`, 0,68 %, ADR 180,00 €, RevPAR 1,22 €; 2027-02 `4/532`, 0,75 %, ADR 180,00 €, RevPAR 1,35 €. CA non nul des services : Petit-déjeuner 44,00 €; Pressing (pièce) 7,00 €.
- Preuve HTTP des écrans staff/client sur 8083 : employé admin (connexion 200), `GET /api/admin/employes` 200, `/api/admin/role-permissions` 200, `/api/admin/audit` 200, `/api/factures` 200, `/api/reclamations` 200, `/api/shifts` 200, `/api/stats/occupation` 200, `/api/stats/services` 200 et `/api/laundry/orders` 200. Côté client, `/api/avis`, `/api/factures` et `/api/reclamations` répondent 200 avec filtrage par compte.
- Preuve navigateur réelle : `workspace-navigation.spec.cjs` = 10/10 réussis (4 tests d'affichage avec API simulées, 6 parcours connectés sur l'API réelle 8083). Les parcours réels couvrent F11, navigation client/staff vers la blanchisserie, consultation client des factures/avis/réclamations, écrans staff factures/réclamations/planning/audit, puis création d'un employé, changement de rôle en `housekeeping` et blocage. SQL confirme deux employés créés par les essais navigateur avec rôle `housekeeping` et statut `bloque`.
- Captures réelles ajoutées dans `docs/audit/screens/` : `f11-dashboard-live.png` (183 161 octets), `laundry-client-live.png` (1 034 239), `laundry-staff-live.png` (69 884), `admin-employee-created-blocked.png` (1 105 936) et `admin-workflow-modules-live.png` (1 103 438).
- Preuve build/tests backend après corrections : `mvn -o package` réussi, 33 tests, 0 échec, 0 erreur, 0 ignoré. `node --check` passe pour `staff.js` et `workspace-navigation.spec.cjs`.
- Matrice statique recalculée par `generate_coherence_matrix_v5.py` : 77 routes, 31 tables, 7 vues; appels front sans route 0, routes sans appel front 1, tables sans référence Java/SQL 2/31, F01–F15 sans fichier d'écran 0/15. Les seuls éléments listés sont `POST /api/reservations/{id}/confirmer` (compatibilité historique), `fusion_archive_reservation_validation` (archive) et `parametre` (ancienne table; la configuration actuelle est dans `hotel`). Ces compteurs ne prouvent pas le fonctionnement de chaque contrôle.
- État de la copie après ces scénarios (pas un relevé de base vierge) : 6 clients, 5 employés, 13 réservations, 2 séjours, 4 consommations, 10 paiements, 1 facture, 1 réclamation, 1 avis, 2 shifts et 117 lignes d'audit. Les deux comptes de test employés ajoutés restent bloqués sur le staging. Les empreintes des trois comptes clients/admin temporairement réinitialisés ont été restaurées; les valeurs n'ont pas été affichées.
- Sécurité/environnement : pas de migration exécutée, pas de requête à 8080 et pas d'écriture sur `maison_aurel`; les essais ont utilisé uniquement `maison_aurel_payment_sim_validation_20261220_025958_c616a013`. Le JAR du dépôt écoute sur 8083. `Get-NetTCPConnection` a aussi relevé le port 5000 servi par un processus Python `C:\Users\USER\Desktop\app\venv\Scripts\python.exe app.py`, situé hors de ce dépôt; il n'a pas été arrêté dans l'environnement partagé. Le critère d'un seul port applicatif sur toute la machine n'est donc pas satisfait/vérifié. Aucun listener 8080 n'était présent lors du relevé.
- Reste : aucun remboursement réel/PSP n'est connecté; le statut `a_traiter` nécessite un traitement opérationnel. Les tests navigateur couvrent ces écrans mais pas tous les T1–T10 ni toutes les permissions des 77 routes; la commande de blanchisserie n'a pas été créée depuis le navigateur lors de ce lot. Le SMTP fournisseur, l'impression/PDF de facture, la reconstruction complète après ce lot et la matrice permissions 77 routes × rôles restent non vérifiés.
- Fait : rapport v5 généré avec les cinq captures live et les limites explicites; PDF vérifié à 9 pages et 4 047 174 octets. `generate_report_v5.py` relance le compteur de matrice, vérifie ses valeurs et vérifie la présence des captures avant de produire le PDF.
- Rapport détaillé et texte source : `docs/audit/Rapport_audit_v5_MAISON_AUREL.pdf` et `docs/audit/Rapport_audit_v5_MAISON_AUREL.md`.

## Lot M — validation v6 des parcours et administration

- Périmètre : uniquement la base de validation `maison_aurel_v6_validation_20261220_134100_7c4a` et l'application Spring sur 8083. Le processus Java PID 5632 a pour commande `java -jar target\maison-aurel-backend-1.0.jar`, démarré le 20 décembre 2026 à 14:03:11 UTC. `GET /`, `GET /api/configuration` et `GET /staff.html` ont répondu HTTP 200. La connexion PostgreSQL JDBC observée est celle de cette base. Aucun listener 8080 n'était présent.
- Fait : test navigateur du planning amélioré pour sélectionner une date libre pour l'employé choisi. Le premier rejeu a rencontré une collision avec un shift QA préexistant (HTTP 400); le test choisit désormais une date non occupée au lieu de supposer qu'une date fixe est libre.
- Preuve navigateur fraîche : `workspace-navigation.spec.cjs` = 13/13 réussis, dont 8 parcours live connectés à la base et 5 tests de navigation/interaction avec API simulée. Parcours live : F11, création/changement de rôle/blocage d'un employé, ajout d'un shift, CRUD création-modification-suppression d'un équipement non référencé avec entrée `admin.delete`, navigation et vues blanchisserie, factures/avis/réclamations, planning et audit.
- Preuve backend fraîche : Maven 3.10.2 hors ligne, `mvn -o test` = 36 tests, 0 échec, 0 erreur, 0 ignoré. Ce test n'a pas reconstruit le JAR.
- Vérification SQL post-tests : 311 réservations, 300 séjours, 299 factures, 4 shifts dont 2 créés par les essais QA; 0 équipement QA résiduel; 3 entrées `admin.delete`; un employé QA reste bloqué avec le rôle `housekeeping`. Ces comptes et données de test sont dans la seule base de validation.
- Captures v6 vérifiées : `v6-admin-shift-created.png` (109 706 octets), `v6-admin-reference-delete-audit.png` (2 982 637), `v6-client-invoice-print-view.png` (24 393), `v6-facture-client.pdf` (48 528), `v6-client-laundry-submitted.png` (1 019 550), `v6-staff-laundry-delivered.png` (32 519), `v6-client-cancellation-refund-48h.png` (897 427) et `v6-client-cancellation-no-refund-under-48h.png` (1 186 654). Le parcours de cycle de vie client/staff, impression PDF et annulation RG12 avait réussi au test live précédent; les tests v6 récents complètent les parcours F12 et planning.
- Inventaire statique régénéré : 78 routes Spring, 31 tables, 7 vues; 0 appels API front sans route détectée; 1 route sans appel front statique (`POST /api/reservations/{id}/confirmer`, compatibilité); 2 tables sans référence SQL/Java détectée (`fusion_archive_reservation_validation`, `parametre`); 0 fonctionnalité F01–F15 sans fichier d'écran. Ce sont des compteurs statiques, pas la preuve que tous les parcours ou permissions fonctionnent.
- Port 5000 : listener externe identifié à la dernière vérification, PID 31672, `python.exe` (`C:\Users\USER\Desktop\app\venv\Scripts\python.exe app.py`), hors de ce dépôt; laissé intact. 8080 : aucun listener.
- Non vérifié/non fait : matrice HTTP permissions 78 routes × 5 rôles; rejeu complet T1–T10; recalcul global des statuts RG/F/T; reconstruction depuis une base vide après ces lots; livraison SMTP; remboursement financier réel/PSP. L'export permissions préexistant n'est pas une preuve d'exécution par rôle. Les compteurs de cohérence indiquent toujours des éléments orphelins; le projet n'est pas déclaré terminé.
- Rapport v6 généré par `docs/audit/generate_report_v6.py`, avec les compteurs statiques recalculés, résultats live, captures et section explicite « Non vérifié / Non fait ». Le rapport ne prétend pas que l'audit de conformité est complet.

## Lot N — images Unsplash, textes éditoriaux, hero vidéo Pexels

- Périmètre : base de validation `maison_aurel_v6_validation_20261220_134100_7c4a`, port 8083. Aucun 8080 ni `maison_aurel`.
- Fait : migration idempotente `db/10_contenu.sql` appliquée avec `psql -v ON_ERROR_STOP=1` (`exit_code=0`). Elle renseigne `image_url` pour les 10 catégories, 24 chambres (héritage catégorie), 15 services, 6 forfaits et 10 offres — 65 URL Unsplash vérifiées HTTP 200 avant stockage.
- Fait : remplacement des 22 noms `[DÉMO]`/`Démo —`/`DEMO_*` et des 2 lignes `planning_shift.poste` `Validation QA` par des valeurs définitives. FAQ `{{...}}` substitués (heure arrivée 15:00, acompte 30 %).
- Fait : ajout colonnes `hero_video_url`, `hero_poster_url` sur `hotel` et renseignement `/media/hero.mp4`, `/media/hero-poster.jpg`.
- Fait : vidéo hero téléchargée depuis Pexels (page `https://www.pexels.com/video/iconic-louvre-museum-facade-in-paris-france-32414274/`, auteur Florian Delée 2, 13 s, 16:9) dans `application/public/media/hero.mp4` (32 Mo, à compresser sous ~6 Mo avec ffmpeg H.264 sans audio +faststart quand l'outil est disponible) ; `hero-poster.jpg` copié depuis `images/hero-home.jpg`.
- Fait : `application/public/js/app.js` — src/poster du hero vidéo depuis `/api/configuration` (`hero_video_url`, `hero_poster_url`), repli sur `/media/hero-poster.jpg`, `error` listener retire le src sans erreur console. `application/public/style.css` — animation Ken Burns `slow` (14 s, `scale(1.08) → 1`), voile sombre `.hero-video-overlay`, désactivée si `prefers-reduced-motion`. `application/public/index.html` — `<video autoplay muted loop playsinline preload="metadata" poster="/media/hero-poster.jpg">` + overlay.
- Fait : `docs/CREDITS_IMAGES.md` — crédits Unsplash (auteurs, URLs pages) et Pexels (vidéo hero, licence Free).
- Fait : `docs/audit/Audit_donnees.md` — constat → correction → test avant/après pour 65 `image_url`, 22 noms démo, 2 `Validation QA`, 2 FAQ placeholders, colonnes hero vidéo.
- Preuve : `mvn -o test` = 40 tests, 0 échec; Playwright `public-pages.spec.cjs` = 12 réussis, 1 ignoré (credentials admin non définis), 0 échec; `GET /api/configuration` = 200; `GET /media/hero.mp4` = 200 (MIME `video/mp4`).
- Limite : le fichier hero.mp4 n'est pas compressé (32 Mo) faute d'ffmpeg sur cette machine ; `hero-poster.jpg` est une copie statique. Le test admin et le parcours client connecté restent non exécutés pour cette copie (credentials).

## Lot O — rapport v7, matrice permissions 80 routes, apply_to_prod.ps1

- Fait : `docs/audit/generate_permissions_matrix.py` génère `permissions_routes.csv` et `permissions_routes.md` (80 routes, signatures statiques, attendus par rôle). Les fichiers `permissions_72_routes.*` restent comme historique.
- Fait : `Rapport_audit_v7_MAISON_AUREL.md` adapté de v6 avec section Lot N (données/images/hero vidéo), compteurs recalculés (80 routes, 32 tables, 7 vues, 1/32 orphelin).
- Fait : `docs/audit/generate_report_v7.py` génère `Rapport_audit_v7_MAISON_AUREL.pdf` (6 pages, 1 826 437 octets) après vérification des compteurs.
- Fait : `apply_to_prod.ps1` applique désormais les migrations idempotentes 05–10 avant `mvn package`; il n'est toujours pas exécuté.
- Limite : matrice permissions statique seulement (80 routes, pas d'exécution HTTP authentifiée 80 × 5 rôles); reconstruction fraîche 01 → 10 après Lot N non rejouée; hero.mp4 non compressé.

## Lot P — hero vidéo : entrée d'hôtel extérieure (Mixkit 41155)

- Périmètre : base de validation `maison_aurel_v6_validation_20261220_134100_7c4a`, port 8083. Aucun 8080 ni `maison_aurel`.
- Fait : le hero n'est plus un plan intérieur (tour) ni une terrasse/paysage. Il est remplacé par un plan EXTÉRIEUR d'hôtel : « Neon lighting at a hotel entrance » (Mixkit ID 41155, auteur Edgar Fernandez).
- Téléchargement : `https://assets.mixkit.co/videos/41155/41155-720.mp4` (HTTP 200, 2 076 696 octets ~2,07 Mo, 1280x720, 24 fps, 0:06) → `application/public/videos/hero-entrance.mp4`, puis copié vers `application/public/media/hero.mp4` (remplace l'ancien fichier Pexels).
- Vérification résolution : parseur MP4 pur Python (boîtes `tkhd`, sans ffmpeg/av) = 1280x720, HORIZONTAL, 2 076 696 octets.
- Poster régénéré depuis une frame réelle via Playwright (canvas, pas d'ffmpeg) → `application/public/media/hero-poster.jpg` (1280x720, 115 847 octets).
- Changement front : `application/public/js/app.js` — `initHeroTour` joue `/media/hero.mp4` (extérieur) en boucle muette ; la séquence intérieure 7 clips (`/api/hero`) reste disponible mais n'est plus autoplayée sur le hero ; `.hero-tour-ui` masqué ; respect `prefers-reduced-motion` (pas d'autostart, poster seul). `index.html` — retrait de l'attribut `autoplay` statique (le pilotage JS gère la lecture et l'accessibilité). `db/10_contenu.sql` et la DB : `hero_audio_url = NULL` (plus d'ambiance), `hero_video_url=/media/hero.mp4`, `hero_poster_url=/media/hero-poster.jpg`.
- Crédits : `docs/CREDITS_IMAGES.md` mis à jour (hero Mixkit 41155, lieu NON indiqué sur la page ; section tour intérieur documentée comme non autoplayée).
- Preuve Playwright : `hero-tour.spec.cjs` et `hero-video.spec.cjs` = 4/4 réussis (hero = `/media/hero.mp4`, poster OK, UI visite masquée, 0 404, 0 erreur console ; reduced-motion = poster seul, pas d'autostart). `public-pages.spec.cjs` = 16 réussis ; le seul échec restant est le test admin bloqué par credentials manquants (`MAISON_AUREL_ADMIN_EMAIL/PASSWORD`), non lié à ce lot.
- Limite : lieu exact du clip NON indiqué par Mixkit (ne pas affirmer « en France ») ; le tour intérieur n'est plus exposé sur le hero (données `/api/hero` conservées) ; pas de ffmpeg/av sur la machine (poster extrait via Playwright, compression non faite — le fichier fait déjà 2,07 Mo < 5 Mo).
