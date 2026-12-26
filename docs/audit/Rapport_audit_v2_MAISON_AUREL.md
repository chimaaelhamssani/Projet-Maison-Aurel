# Rapport d'audit v2 — MAISON AUREL

Date : 19 décembre 2026

## 1. Synthèse

Pile réelle :

- Backend Java 17/Spring Boot 3.4.1
- PostgreSQL
- Frontend HTML/CSS/JavaScript
- Validation : port 8083, base `maison_aurel_merge_stage_20261219_014200`
- Port 8080 : aucune modification et aucune écoute constatée pendant les tests

Le cahier officiel 14 pages est maintenant copié dans [docs/Cahier_des_charges_Sujet3_Hotel.pdf](C:/Users/USER/Downloads/MAISON_AUREL/docs/Cahier_des_charges_Sujet3_Hotel.pdf).

## 2. Compteurs calculés par script

Sortie directe du script [calculate_compliance.py](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/calculate_compliance.py):

```text
RG : Fait 18, Partiel 16, Manquant 0, Non vérifié 0, total 34
F  : Fait 8, Partiel 7, Manquant 0, Non vérifié 0, total 15
T  : Fait 10, Partiel 0, Manquant 0, Non vérifié 0, total 10
GLOBAL : Fait 36, Partiel 23, Manquant 0, Non vérifié 0
Total : 59
Score pondéré : 47,5 / 59
Prêt estimé : 80,51 %
```

Le score utilise : Fait = 1, Partiel = 0,5, Manquant = 0, Non vérifié = 0. Le statut initial du rapport v1 était incorrect : il comptait 9 Fait pour les fonctions alors que les preuves montrent 8 Fait et 7 Partiel.

## 3. Corrections réalisées

### RG03

- Contrainte staging ramenée de capacité 1–10 à capacité 1–8.
- Preuve SQL : `CHECK (((capacite >= 1) AND (capacite <= 8)))`.
- Rejet confirmé pour capacité 9.

Fichiers :

- [04_complements.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/04_complements.sql:1)
- [maison_aurel.sql](C:/Users/USER/Downloads/MAISON_AUREL/database/maison_aurel.sql:24)

### RG04

- Trigger idempotent ajouté sur `tarifer` pour rejeter le chevauchement de saisons dans une même catégorie.

Preuve : trigger `t_verifier_chevauchement_tarif` actif sur staging.

### RG09

- Trigger idempotent ajouté pour contrôler les transitions de statut de réservation.

Preuve : transition invalide rejetée dans [T1_T10_staging.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/tests/T1_T10_staging.sql:39).

### RG29

- Frontend reset harmonisé avec 8 caractères et au moins un chiffre.
- Backend `password()` applique déjà cette règle.

Fichiers :

- [espace-api.js](C:/Users/USER/Downloads/MAISON_AUREL/application/public/js/espace-api.js:183)
- [AuthController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/AuthController.java:109)

### OTP/SMTP

- L’envoi de l’OTP est déplacé après la transaction d’inscription.
- Une erreur SMTP ne déclenche plus la perte/corruption des données du compte déjà créées dans PostgreSQL.
- Les écritures `compte`, `client` et `code_otp` sont maintenant prouvées sur staging.

Fichier : [AuthController.java](C:/Users/USER/Downloads/MAISON_AUREL/backend/src/main/java/ma/aurel/AuthController.java:42)

## 4. Tests réels exécutés

### Backend

- Maven test : 15 tests réussis, 0 échec, 0 erreur.
- Maven test package : build success.
- Backend rebuild : JAR `target/maison-aurel-backend-1.0.jar`.
- Backend 8083 : démarré sur staging et HTTP disponible.

### Inscription

Tests exécutés avec des adresses `@example.invalid` sur staging :

- Inscription `audit.2d4...` : HTTP 200.
- Ligne compte : id 70, `email_verifie=false`, statut actif.
- Ligne client : id 33 liée au même compte.
- Ligne OTP : 1 ligne active.
- Inscription `audit.login.1068...` : HTTP 200.
- Ligne compte : id 71.
- Ligne client : id 34.
- Ligne OTP : 1 ligne active.
- Connexion avant vérification : HTTP 403, message `E-mail non verifie`.

Résultat PostgreSQL :

```text
71|audit.login.1068cb9d18@example.invalid|f|actif|34|...|1
70|audit.2d4de899b7@example.invalid|f|actif|33|...|1
```

### Réservations et workflows

Le scénario transactionnel de staging, exécuté avec `BEGIN`/`ROLLBACK`, a réussi :

- création/réservation et acompte;
- confirmation par acompte;
- check-in sur chambre libre;
- services, blanchisserie et consommation;
- paiement du solde;
- check-out et facture;
- disponibilité après check-out;
- surréservation/refus de réservation suivante;
- annulation hôtel et remboursement;
- shifts;
- audit réclamation;
- rejet option client invalide.

### T1–T10

| Scénario | Résultat | Preuve |
|---|---|---|
| T1 | Fait | HTTP 200 sur `/api/disponibilites`; 14 catégories/chambres disponibles pour les dates testées |
| T2 | Fait | Transaction staging : catégorie saturée puis réservation suivante rejetée |
| T3 | Fait | Capacité 9 rejetée par SQL; 5 personnes rejetées par garde de catégorie |
| T4 | Fait | Acompte crée par test transactionnel et confirme la réservation |
| T5 | Fait | Chambre/série de catégorie incorrecte rejetée; check-in valide passé dans l’intégration |
| T6 | Fait | Restaurant, spa/blanchisserie et facturation testés dans l’intégration transactionnelle |
| T7 | Fait | Consommation sur séjour terminé rejetée |
| T8 | Fait | Check-out impayé rejeté; facture/solde zéro testés dans l’intégration |
| T9 | Fait | Annulation hôtel, échéance remboursement et statut effectué testés |
| T10 | Fait | Vue occupation avec taux, ADR et RevPAR disponible |

## 5. Base PostgreSQL

Inventaire staging actif :

- 29 tables
- 7 vues
- 22 triggers non internes
- Port 8083 connecté uniquement à `maison_aurel_merge_stage_20261219_014200`

Scripts reproductibles créés :

- [db/01_schema.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/01_schema.sql)
- [db/02_donnees_base.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/02_donnees_base.sql)
- [db/03_donnees_activite.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/03_donnees_activite.sql)
- [db/04_complements.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/04_complements.sql)

Non vérifié : reproduction complète depuis une base totalement vierge. La création des scripts est faite, mais leur exécution bout en bout sur une nouvelle base n’a pas encore été rejouée.

## 6. Correspondance des 11 tables

| Table attendue | Équivalent réel | État |
|---|---|---|
| parametre | colonnes/valeurs dans `hotel` | Partiel |
| departement | `role.departement` texte | Partiel |
| permission | codes dans `role_permission` | Réalisé comme équivalent |
| niveau_fidelite | `v_fidelite_client` + seuils hôtel | Partiel |
| type_preference | options API | Partiel |
| prestation | table `service` | Équivalent |
| commande_blanchisserie | `consommer.type_flux='blanchisserie'` | Équivalent |
| ligne_blanchisserie | lignes `consommer` | Équivalent |
| demande_service | `consommer.type_flux='demande_service'` | Équivalent |
| remarque | `reclamation`/`reservation.remarques` | Partiel |
| message_contact | inexistante; POST `/api/contact` ne persiste pas nécessairement | Manquant |

La table `fusion_archive_reservation_validation` est conservée comme archive technique. Elle n’est ni supprimée ni renommée.

## 7. Backend et permissions

72 routes Spring ont été inventoriées. Les tests complets route par rôle ne sont pas tous exécutés. Le backend de validation répond correctement sur les endpoints publics testés.

## 8. Port 5000

Le port 5000 est ambigu :

- Node `application/server.js` peut servir le frontend;
- un processus Python hors dépôt écoutait sur 5000;
- pour les tests exécutés, le backend de validation Spring est sur 8083.

Action requise : arrêter ou renommer les serveurs concurrents et documenter quel serveur sert le frontend.

## 9. Livrables Merise

Dossier prévu : [docs/merise/](C:/Users/USER/Downloads/MAISON_AUREL/docs/merise).

Éléments à produire dans ce dossier :

- dictionnaire de données;
- MCD;
- MLD;
- MPD;
- correspondance cahier/projet.

## 10. Problèmes non résolus

- Vérification réelle du code OTP reçu dans une boîte e-mail : non vérifiée dans cet environnement.
- SMTP externe : la configuration est présente, mais la livraison réelle n’est pas démontrée dans le rapport.
- Reproduction totale depuis une base vierge : non exécutée.
- Vérification exhaustive 72 routes × rôles : non exécutée.
- Port 5000 : ambiguïté Node/Python non entièrement résolue.
- Interface front compte OTP : branchement prouvé dans le code, pas encore testé dans le navigateur avec le vrai code reçu.
