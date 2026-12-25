# Audit initial — Espace client MAISON AUREL

Date : 24 décembre 2026.

## Portée et sécurité

Cet audit est une lecture du code et du staging, sans modification de la base active ni du staging. Les endpoints publics ont été lus via le frontend local `http://127.0.0.1:5001`, dont le proxy pointe sur le backend staging `localhost:8084`. Résultats observés : 15 catégories, 18 services, 8 offres, 15 FAQ et 20 éléments de carte. L'URL `localhost:8083` n'a pas été utilisée : son processus n'est pas certifié comme instance de staging.

Les volumes staging connus après le test OTP restent : 53 clients, 62 réservations, 11 séjours, 33 paiements, 10 factures et 7 consommations. Le test OTP a ajouté un client, sans réservation ni paiement. L'utilisateur confirme avoir reçu les deux messages e-mail et rapporte une saisie réussie dans l'application. L'agent ne l'a pas observée; la lecture PostgreSQL la plus récente montre toujours le dernier client de test non vérifié, avec les deux statuts de compte actifs. La connexion à l'espace client n'est donc pas prouvée.

Il existe déjà de nombreuses modifications locales non commitées dans les fichiers qui seraient nécessaires à une refonte (`espace-api.js`, `espace-content.js`, `espace.css`, `staff.js`, `HotelController.java`, `WorkflowController.java`, ainsi que des images et d'autres ressources). Le propriétaire et le caractère terminé/en cours de ces changements ne sont pas établis. Aucune de ces modifications n'a été remplacée ou attribuée à Kilo sans preuve.

## Problème expliquant l'aperçu presque vide

La page [`account.html`](./application/public/account.html) n'est qu'un conteneur. Le tableau de bord rendu par [`espace-api.js`](./application/public/js/espace-api.js:310) ne montre que les prochaines réservations et jusqu'à trois offres. Il n'affiche pas les autres données déjà demandées dans le brief (séjour, paiements, factures, demandes, notifications et indicateurs).

`loadAll()` interroge bien plusieurs endpoints, mais transforme chaque échec en liste vide ([`espace-api.js:275`](./application/public/js/espace-api.js:275)). L'aperçu ne signale explicitement que l'échec de chargement des réservations et des offres. Une erreur sur la fidélité, les paiements ou les services peut donc laisser une zone vide sans explication. Avec un compte réellement dépourvu de réservations, l'état vide actuel est attendu, mais il ne remplace pas un tableau de bord personnel complet.

## Fonctionnalités déjà présentes

| Domaine | Code et données existants | État observé |
|---|---|---|
| Authentification et profil | `/api/moi`, `/api/moi` en PUT; session conservée côté navigateur | Profil consultable/modifiable, e-mail en lecture seule. Pas de photo ni de ville dans le formulaire client. |
| Réservations et séjours | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:367) et endpoints de séjour, facture et paiement | Données et opérations backend réelles existent; la page réservations affiche une liste unique, pas les quatre onglets demandés. Le détail facture/confirmation est imprimable par le navigateur, pas un PDF serveur. |
| Services généraux | [`WorkflowController.java`](./backend/src/main/java/ma/aurel/WorkflowController.java:230) | Demandes liées à un séjour et statuts traitables par les rôles employés. |
| Restaurant | [`RestaurantController.java`](./backend/src/main/java/ma/aurel/RestaurantController.java:28) | Création, modification, annulation et vérification de capacité/horaires existent côté API. Le panneau client existant ne présente pas de formulaire de nouvelle réservation restaurant. |
| Spa | [`SpaController.java`](./backend/src/main/java/ma/aurel/SpaController.java:27) | CRUD et contrôle de capacité existent; la création exige un séjour actif. Aucun endpoint de lecture des créneaux disponibles n'est présent. L'espace employé actuel ne contient pas de panneau spa dédié. |
| Blanchisserie | [`WorkflowController.java`](./backend/src/main/java/ma/aurel/WorkflowController.java:346), [`staff.js`](./application/public/js/staff.js:94) | Commandes enregistrées et traitables dans l'espace employé. Le formulaire client actuel demande un article en texte libre et une prestation; il ne demande pas l'heure de collecte ni les instructions, et le contrôleur ne consomme pas le catalogue `article_lavage` / `tarif_lavage` déjà présent. |
| Favoris et préférences | `client_option` et `/api/client/options` | Les options existantes sont limitées à un favori de catégorie, type d'oreiller, départ tardif et texte libre. Les statistiques staging lues en lecture seule sont 30 favoris, 6 préférences oreiller, 1 départ tardif et 1 texte libre. Pas de langue, préférence de communication ou préférence alimentaire structurée. |
| Fidélité | `v_fidelite_client`, `/api/stats/fidelite` | Solde et agrégats existent; aucun journal de mouvements de points ou d'avantages utilisés n'a été trouvé dans le schéma staging. |
| Réclamations | [`HotelController.java`](./backend/src/main/java/ma/aurel/HotelController.java:599) | Création, réponse complémentaire, historique d'audit et traitement employé sont présents. Les pièces jointes et l'association directe à un séjour ne sont pas exposées par le formulaire client actuel. |
| Aide / coordonnées | FAQ et configuration de l'hôtel exposées par API | Coordonnées officielles et FAQ peuvent être lues depuis la base; le contact client passe par les liens e-mail/téléphone et la réclamation, sans historique de messages distinct. |
| Notifications | Recherche catalogue + endpoints | Aucune table de notifications client et aucun endpoint de lecture/marquage lu/non lu n'ont été trouvés dans le staging ou le code inspecté. |

## Écarts fonctionnels confirmés

1. La navigation de [`espace-content.js`](./application/public/js/espace-content.js:13) comporte 11 entrées regroupées, non les 15 rubriques séparées demandées (restaurant, spa, blanchisserie, services, aide, contact, notifications, etc.).
2. L'aperçu ne synthétise pas les indicateurs personnels disponibles et n'offre pas d'accès rapide aux demandes, factures ou paiements.
3. La page réservations n'a pas d'onglets À venir / En cours / Terminées / Annulées; elle affiche toutes les réservations ensemble.
4. Les panneaux restaurant et spa ne permettent pas actuellement de déposer une nouvelle demande depuis l'espace client. Le contrôle restaurant existe; le parcours client spa n'a pas de sélecteur de créneau.
5. Les sept lignes actuelles de `spa_parametre` portent toutes `est_exemple=true` (horaires 08:00–20:00, capacité 6, durées 50 ou 60 minutes). Elles sont explicitement des données d'exemple, pas des horaires confirmés de l'hôtel; elles ne doivent pas être présentées comme des créneaux réels ni servir à accepter une réservation de production sans validation métier.
6. La demande de blanchisserie est partiellement intégrée : elle ne choisit pas les types d'articles depuis les tables existantes de catalogue/tarifs et n'offre pas les champs de collecte/instructions demandés.
7. Le tableau de bord / suivi client ne comporte pas de notifications. Le schéma interrogé ne contient ni table `notification`/`client_notification`, ni journal de transactions de fidélité.
8. Les images propres à plusieurs panneaux existent, mais le contenu actuel réutilise notamment le même bandeau pour plusieurs sujets. Le chargement de toutes les pages privées n'a pas été vérifié en navigateur faute de session client staging authentifiée.

## Corrections proposées, non appliquées

| Problème | Fichiers / données concernés | Correction envisagée | Risque / prérequis |
|---|---|---|---|
| Aperçu trop réduit et erreurs transformées en vides | `espace-api.js`, `espace-content.js`, `espace.css` | Composer un aperçu à partir des endpoints existants; états de chargement, erreur et vide distincts par widget; utiliser les montants/points renvoyés par le serveur. | Fichiers déjà modifiés localement; attendre la coordination avec le travail en cours avant édition. |
| Navigation et expériences manquantes | `espace-content.js`, `espace-api.js`, `staff.js` | Ajouter les rubriques explicites; réutiliser les contrôleurs restaurant/spa/services existants et assurer leur traitement côté rôle employé. | Éviter les routes métier parallèles; tests authentifiés client/employé nécessaires. |
| Réservation spa basée sur des paramètres d'exemple | `SpaController.java`, panneau employé, tables `spa_parametre` | Ajouter une lecture de créneaux calculés à partir des paramètres réels et une présentation client; tant que les horaires/capacités sont `est_exemple`, afficher clairement « à confirmer » et ne pas traiter ces valeurs comme réelles. | Ne pas modifier le staging ni accepter une réservation sur des paramètres d'exemple. Les vraies règles horaires/capacités doivent être confirmées par l'hôtel. |
| Blanchisserie utilisant du texte libre malgré un catalogue existant | `espace-api.js`, `WorkflowController.java`, `staff.js` | Utiliser `article_lavage` et `tarif_lavage` de la base, transmettre instructions/collecte et aligner transitions/statuts client-employé; conserver le calcul de prix serveur. | Migration potentiellement additive si les colonnes existantes ne suffisent pas; sauvegarde staging et tests rollback-only avant migration. |
| Notifications et historique de fidélité absents | Contrôleur client, interface, schéma PostgreSQL | N'ajouter une table additive de notifications ou un ledger de points qu'après avoir défini les événements réellement produits et évité les doublons avec `journal_audit`/paiements. | N'exécuter aucune migration tant que le périmètre et les règles de points/notifs ne sont pas confirmés et que la sauvegarde staging n'est pas vérifiée. |
| Tests client incomplets | Navigateur, API, staging, espace employé | Tester avec un compte jetable authentifié et vérifier chaque enregistrement côté base et visibilité employé; ne pas utiliser de compte personnel ni demander de secret OTP dans le chat. | La session actuelle n'est pas authentifiée; URL 8083 non certifiée. |

## Décisions requises avant modification

- Les fichiers frontend et backend nécessaires à la refonte ont déjà des modifications locales non commitées et peuvent être en cours de travail. Pour respecter la consigne de coordination, ils ne seront pas édités tant que l'état de ce travail n'est pas clarifié.
- Les données spa staging sont signalées comme exemples. Il faut fournir ou confirmer les horaires, durées, capacités et conditions réels avant de les activer comme créneaux réservables. Aucune valeur n'a été inventée ni modifiée.
- La base active n'a pas été interrogée pour cette mission. Les seules requêtes SQL effectuées ici sont en transaction explicitement `READ ONLY` sur `maison_aurel_stage_hotel_20261224_1418`.

## Tests réalisés pendant l'audit

| Vérification | Résultat |
|---|---|
| Frontend staging `http://127.0.0.1:5001/` | RÉUSSI — HTTP 200. |
| API par proxy : catégories, services, offres, FAQ, cartes | RÉUSSI — HTTP 200; respectivement 15, 18, 8, 15 et 20 enregistrements retournés. |
| Lecture staging des paramètres spa, types d'options et tables de notification/historique | RÉUSSI — `BEGIN READ ONLY` / `ROLLBACK`; 7 paramètres spa tous `est_exemple=true`; 4 codes d'options; aucune table de notification ou d'historique de points trouvée. |
| Ouverture de `account.html` sans session navigateur | NON TESTÉ authentifié — l'application a redirigé vers la connexion; aucun mot de passe n'a été fourni ou saisi par l'agent. |
| Scénarios du portail client/employé | NON TESTÉS de bout en bout — session client staging non authentifiée et aucun scénario d'écriture n'a été soumis. |
