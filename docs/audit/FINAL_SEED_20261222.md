# Seed final — 22 décembre 2026

## Base principale

Base finale: `maison_aurel_final_20261222_2141`.

Le backend utilise cette base par défaut dans `backend/src/main/resources/application.properties`.
La variable `DB_NAME` reste optionnelle pour remplacer la base dans un autre environnement.

## Scripts

- Seed final: `db/23_seed_final_project_data.sql`
- Fixtures Playwright et parcours live uniquement: `db/tests/24_live_validation_fixtures.sql`

Le script `23` ne contient aucun libellé « Séjour de validation », aucune donnée de séjour actif
créée pour les tests et aucun scénario Playwright.

## Données anciennes copiées

Copiées comme données réelles et cohérentes:

- Hôtel MAISON AUREL: nom, adresse, ville, téléphone, e-mail, taux TVA/acompte/taxe et délai d'annulation.
- 5 catégories réelles: Chambre Classique, Chambre Supérieure, Chambre Deluxe, Suite Junior, Suite Aurel.
- 19 chambres réelles du catalogue ancien compatibles avec le nouveau schéma.
- Les saisons « Été 2026 » et « Fêtes 2026-2027 ».
- 10 tarifs correspondants aux 5 catégories réelles.
- 3 offres réelles: LINGE5, NOEL26, RENAISSANCE.
- 8 services réels: petit-déjeuner, dîner, soin du corps, accès spa, pressing, repassage, room service, transfert.
- 12 profils clients `@demo.maison-aurel.test`.
- 23 références d'images Unsplash avec URL source.

## Données anciennes ignorées

Ignorées et non importées:

- Les catégories 6 à 10 contenant `[DÉMO]` ou « Donnée de démonstration ».
- Les chambres liées aux catégories de démonstration.
- Les offres contenant « DEMO » ou « Exemple pédagogique ».
- Les forfaits contenant « Démo ».
- Les services contenant « Démo — ».
- Les comptes temporaires ou supprimés, les adresses personnelles, les OTP et les e-mails `*.invalid`/`example.com`.
- La table technique `fusion_archive_reservation_validation`, conservée vide.
- Les textes éditoriaux anciens sans table de contenu compatible dans l'ancien schéma.

## Comptages de la base finale

| Table | Lignes | État |
|---|---:|---|
| avis | 26 | Réel/cible, >25 à cause des 24 séjours historiques |
| categorie_chambre | 15 | Cible métier atteinte |
| chambre | 29 | Catalogue enrichi et chambres supplémentaires |
| client | 44 | Cible dépassée pour conserver les fixtures historiques |
| client_option | 35 | Cible métier atteinte |
| code_otp | 15 | Historique OTP expiré/jetons enrobés |
| comprendre | 21 | Relation forfait/service |
| compte | 62 | Comptes employés, clients démo et historiques |
| consommer | 33 | Transactions historiques |
| employe | 18 | Comptes du personnel |
| employe_compte | 18 | Liens principal employés/comptes |
| equipement | 15 | Cible métier atteinte |
| equiper | 63 | Relations catégorie/équipement |
| evenement | 15 | Cible métier atteinte |
| facture | 26 | Lignes liées aux séjours historiques |
| faq | 15 | Cible métier atteinte |
| forfait | 15 | Cible métier atteinte |
| fusion_archive_reservation_validation | 0 | Archive technique, aucune donnée fictive |
| hero_clip | 15 | Clips actifs/inactifs |
| hotel | 1 | Singleton obligatoire |
| images_used | 23 | Inventaire réel des photos |
| journal_audit | 555 | Journal transactionnel généré par les opérations |
| offre | 15 | Cible métier atteinte |
| otp_request | 15 | Historique technique |
| paiement | 54 | Paiements liés aux séjours |
| planning_shift | 31 | Généré sur plusieurs mois |
| reclamation | 32 | Demandes finales + historiques |
| reservation | 44 | 24 séjours mensuels + historique final |
| role | 15 | Cible métier atteinte |
| role_permission | 42 | Matrice de permissions |
| saison | 15 | Cible métier atteinte |
| sejour | 28 | Séjours historiques et opérationnels |
| service | 15 | Cible métier atteinte |
| tarifer | 85 | Toutes les combinaisons saison/catégorie |

## Exceptions au total 20–25

- `hotel=1`: singleton métier, plusieurs hôtels ajouteraient une donnée fictive.
- `fusion_archive_reservation_validation=0`: archive technique sans contenu métier.
- `chambre=29`, `reservation=44`, `sejour=28`, `paiement=54`, `facture=26`, `avis=26`, `consommer=33`, `planning_shift=31`, `reclamation=32`, `compte=62`, `client=44`, `journal_audit=555`, `equipement/equipement` relationnels:
  supérieur à 25 uniquement lorsqu'un historique mensuel ou une relation technique/cohérente est nécessaire.
- `tarifer=85`: matrice saison/catégorie réelle, ne doit pas être tronquée.
