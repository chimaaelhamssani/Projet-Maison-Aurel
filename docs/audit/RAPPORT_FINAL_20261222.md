# MAISON AUREL — rapport final de reprise

Date : 22 décembre 2026

## Périmètre

- Base protégée : `maison_aurel` (non modifiée).
- Base de travail : `maison_aurel_work_20261222_014511` uniquement.
- Aucun DROP, TRUNCATE, DELETE ou paiement réel.
- Aucune donnée fictive créée pour masquer un échec.

## Database

### Corrections appliquées

- Migrations 14 et 15 rejouées avec succès sur la copie isolée.
- Migration 16 ajoutée et rejouée deux fois avec succès :
  `db/16_align_work_hotel.sql`.
- Colonnes `hotel` utilisées par le backend ajoutées sans perte de données :
  `adresse_source`, `telephone_source`, `email_source`, `devise`,
  `heure_arrivee`, `heure_depart`, `instagram_url`, `facebook_url`,
  `linkedin_url`, `hero_video_url`, `hero_poster_url`, `hero_audio_url`.
- Contraintes `reservation.nb_chambres` vérifiées : `1 <= nb_chambres <= 4`,
  NOT NULL, valeur par défaut 1.
- Triggers de réservation vérifiés : contrôle d'occupation, capacité,
  transitions, annulation et audit.

### Différence de tables

- Copie isolée : 34 tables.
- Schéma cible historique : 32 tables.
- Deux tables supplémentaires conservées, sans suppression :
  `hero_clip` (API héros) et `images_used` (inventaire des images).
- Les données existantes ont été conservées.

## Backend

### Fonctionnalités corrigées ou ajoutées

- Réservation multi-chambres : validation de 1 à 4 chambres, capacité totale,
  disponibilité et création d'une réservation par chambre demandée.
- Check-in : `POST /api/checkin/{id}`, permission `frontdesk.manage`,
  attribution de chambre et création du séjour.
- Check-out : `POST /api/checkout/{id}`, contrôle du solde via le trigger
  PostgreSQL et génération de facture.
- Annulation hôtel : `POST /api/reservations/{id}/annuler-hotel`,
  permission `bookings.manage`, motif obligatoire et déclenchement du
  remboursement prévu par le trigger.
- Prolongation : `POST /api/sejours/{id}/prolonger`, ownership client ou
  permission employé, recalcul serveur du tarif.
- Événements : requête alignée sur `evenement.date_debut` et `actif`.
- FAQ : requête alignée sur `ordre_affichage`.
- Configuration hôtel : API désormais compatible avec les colonnes de la copie.

### Validation

- Maven hors ligne : 55 tests, 0 échec, 0 erreur, 0 ignoré.
- Compilation et repackage Spring Boot réussis.
- API live sur la copie :
  `/api/configuration`, `/api/evenements` et `/api/faq` répondent HTTP 200.

## Frontend

### Corrections

- Formulaire de réservation : contrôle de capacité pour toutes les chambres,
  recalcul lors du changement du nombre de chambres.
- Message de réservation corrigé (`réserver`) et encodage français restauré.
- Tests publics adaptés aux données réelles de la copie, sans données factices.
- Tests d'événements/FAQ compatibles avec une copie sans contenu publié.

### Validation Playwright

- Pages publiques : 12 réussis, 3 ignorés.
- Navigation espaces : 5 réussis, 3 ignorés.
- Les tests admin live et les parcours demandant des credentials ont été
  exclus lorsqu'aucun compte de validation n'existait dans la copie.
- Aucun compte admin fictif n'a été créé.

## Fonctionnalités restantes ou non vérifiées

- SMTP réel : non vérifié avec un fournisseur externe.
- PSP/paiement réel : volontairement non testé, passerelle simulée uniquement.
- Matrice complète 80 routes × rôles : non exécutée en HTTP authentifié.
- Parcours admin live : bloqués par l'absence de credentials temporaires dans
  la copie isolée.
- Parcours client live avec OTP/connexion : ignorés faute de compte de
  validation dédié.
- Contenu événements/FAQ : la copie isolée ne contient aucune ligne publiée ;
  les pages affichent correctement l'état vide.
- La différence de 2 tables par rapport au schéma historique reste documentée
  et conservée car les fonctionnalités applicatives les utilisent.

## Reprise du contenu de toutes les pages

- Inventaire créé pour les 45 pages HTML :
  `docs/audit/INVENTAIRE_PAGES_20261222.md`.
- Accueil principal : offres, catégories, événements et FAQ chargés depuis les API.
- Accueil alternatif : catégories, événements, FAQ et menu mobile reliés aux API.
- Offres publiques : contenu dynamique issu de `/api/offres`; aucun code fictif
  comme POTAGER3 n'est affiché.
- Chambres : filtres `min`, `type` et `capacity` maintenant fonctionnels.
- Détail chambre : un identifiant inconnu affiche une erreur au lieu de
  remplacer silencieusement la chambre demandée.
- Restaurant, spa et rooftop : horaires issus de la configuration hôtel.
- Réservation : texte, capacité multi-chambres et message d'action corrigés.
- Liens internes : 45 pages, pages ciblées et ancres vérifiées.
- Hero : deux balises vidéo, poster, son, reduced-motion et média MP4 vérifiés.
- Responsive : test mobile sur accueil, accueil alternatif, chambres et réservation.
- Tests Playwright : 45 pages chargées sans erreur JavaScript; liens internes
  vérifiés; responsive mobile vérifié; hero 5/5 réussi.
- Maven : 55 tests, 0 échec, 0 erreur, 0 ignoré.

## Derniers tests live et migrations

- Parcours client complet `v6-client-lifecycle.spec.cjs` : 1/1 réussi.
  Réservation, acompte simulé, check-in, séjour, blanchisserie, solde simulé,
  facture, check-out et annulation RG12 ont été exécutés.
- Parcours administrateur `workspace-navigation.spec.cjs` : 11 réussis, 2 ignorés.
  Dashboard live, création/changement/blocage d'employé, shift, CRUD référence,
  audit, factures, réclamations et navigation ont été exécutés.
- Matrice réelle des permissions : 1/1 réussi, pour les 9 rôles de validation
  (`client`, `reservation`, `reception`, `housekeeping`, `laundry`, `fnb`,
  `finance`, `dg`, `admin`) sur les endpoints sensibles.
- Tests publics avec credentials : 14 réussis, 2 ignorés.
- Tests DB `T1_T10_staging.sql` et `T5_T10_staging.sql` : tous les contrôles
  exécutés ont passé (T1, T3, RG09, T5, T7, T8, T10).
- Migration 17 ajoutée pour rétablir `categorie_chambre_capacite_check`
  à `1 <= capacite <= 8`; rejouée deux fois avec succès.
- Migration 18 ajoutée pour corriger le calcul d'occupation des réservations
  (`COALESCE(r.nb_chambres,0)`); rejouée deux fois avec succès.
- Migrations 19 et 20 ajoutées pour les vues `v_reste_a_payer`,
  `v_ca_par_service`, `v_facture_sejour` et `v_occupation_mensuelle`;
  rejouées avec succès.
- Migration 12 rejouée avec succès pour réinitialiser les comptes de validation.
- Le test complet des 45 pages a vérifié les images, les contrôles interactifs,
  les liens internes, les ancres, les erreurs JavaScript et le responsive mobile.
- Suite Playwright globale : 40 réussis, 3 ignorés.
- Vérificateur statique frontend/backend : 65 routes Spring, 66 appels frontend,
  0 appel vers une route inexistante.
- Scénarios T1–T10 : T1, T2, T3, T4, T5, T6, T7, T8, T9 et T10 exécutés.
  T4/T6 ont été ajoutés au fichier versionné `db/tests/T4_T6_staging.sql`.
- Inventaire DB réel : 32 tables du schéma cible, 34 tables dans la copie
  (extensions `hero_clip`, `images_used`), 11 vues et 23 triggers actifs.
- Dossier Merise : dictionnaire complet généré depuis PostgreSQL,
  MLD complet ajouté, MCD/MPD alignés sur les objets réels.

## Blocages restant

- SMTP réel : non testé sans fournisseur externe.
- Paiement réel/PSP : volontairement non testé.
- Paiement simulé de refus UI : les tests dédiés nécessitent deux réservations
  spécifiques fournies par les variables `E2E_PAYMENT_*`; la passerelle simulée
  elle-même est couverte par 5 tests Maven.

## Archive finale

Chemin exact :
`C:\Users\USER\Downloads\MAISON_AUREL_FINAL_20261222.zip`

Contenu vérifié : backend Spring/JAR, sources Java, frontend public, tests
Playwright, scripts SQL/migrations, outils de vérification, `.env.example`,
README, rapports, dictionnaire complet, MCD/MLD/MPD.

## Audit des requêtes F01–F15

Le tableau détaillé est disponible dans
[`AUDIT_REQUETES_F01_F15.md`](./AUDIT_REQUETES_F01_F15.md).

- 65 routes Spring, 66 appels frontend normalisés, 0 route absente.
- 58 tests Maven, 0 échec, 0 erreur.
- Matrice réelle des permissions : 10 rôles testés.
- F01 corrigé pour `nb_chambres` et le nombre réel de chambres disponibles.
- F03 catégorie/nombre de chambres ajouté au backend et au formulaire client.
- Permissions factures/paiements et blanchisserie resserrées.

## Reconstruction vierge PostgreSQL

- Base créée : `maison_aurel_fresh_20261222_1830`.
- Tous les scripts `db/*.sql` ont été rejoués jusqu'au succès.
- Résultat : 33 tables publiques visibles (32 tables du cahier + `hero_clip`),
  11 vues, 23 triggers.
- Migration 14 corrigée pour les tables `evenement`, `faq`, `otp_request`
  et `hero_clip` créées avec ou sans identité.
- Migrations 14–22 rejouées sur la base fraîche avec succès.
- T1, T2, T3, T4, T5 explicite, T6, T7, T8, T9, T10 et T11 exécutés.
- Base fraîche avec 58 tests Maven : 58 réussis.
- Frontend sur base fraîche : pages, liens, images, responsive et rôles.
  32 réussis, 2 live client préparés après création du séjour, 1 OTP ignoré.
- SMTP réel : non exécuté, aucun secret fournisseur disponible.
