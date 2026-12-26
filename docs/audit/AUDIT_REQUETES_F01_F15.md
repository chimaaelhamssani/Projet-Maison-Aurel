# Audit des requêtes SQL — F01 à F15

Source vérifiée : copie `maison_aurel_work_20261222_014511`,
backend Spring Boot, frontend `application/public/js` et tests Playwright.

## Tableau des fonctions

| Fonction | Requête / vue / fonction SQL | Backend | Route API | Écran appelant | Testé |
|---|---|---|---|---|---|
| F01 Rechercher les chambres | `f_chambres_disponibles`, `categorie_chambre`, `chambre`, `reservation`; migration 21 limite le nombre de chambres physiques au solde réel | `HotelController.free()` | `GET /api/disponibilites` | `booking.html`, `chambres-disponibles.html`, `index.html` | Oui — test SQL T11 + Playwright réservation |
| F02 Créer une réservation | `trg_controle_reservation`, `f_prix_nuitees`, `f_offres_eligibles`, insert `reservation` | `HotelController.book()` | `POST /api/reservations` | `booking.html`, `staff.html` | Oui — cycle client live |
| F03 Modifier une réservation | UPDATE `reservation` avec `id_categorie`, dates, personnes, `nb_chambres`; trigger recalcul/occupation | `HotelController.modify()` | `PUT /api/reservations/{id}` | `reservations.html` | Oui — API directe + test frontend |
| F04 Annuler une réservation | UPDATE statut, trigger annulation/remboursement, `paiement` remboursement | `HotelController.cancel()` | `POST /api/reservations/{id}/annuler` | `reservations.html`, `staff.html` | Oui — cycle client RG12 |
| F05 Encaisser l'acompte | `paiement`, `aurel_valider_paiement`, `aurel_confirmer_apres_acompte` | `HotelController.simulateClientPayment()` | `POST /api/client/paiements` | `reservations.html` | Oui — cycle client, passerelle simulée |
| F06 Check-in | SELECT réservation confirmée, UPDATE `reservation.num_chambre`, INSERT `sejour`, trigger `trg_sejour` | `HotelController.checkin()` | `POST /api/checkin/{id}` | `staff.html` | Oui — cycle client live |
| F07 Consommations | INSERT `consommer`, trigger `trg_consommation`, SELECT `consommer`/`service` | `HotelController.addCharge()`, `charges()` | `POST /api/consommations`, `GET /api/consommations/{sejour}` | `staff.html`, `sejour.html` | Oui — SQL T6 + cycle client |
| F08 Blanchisserie | INSERT/UPDATE `consommer(type_flux='blanchisserie')`, workflow `aurel_verifier_transition_consommation` | `WorkflowController.createLaundryOrder()`, `updateLaundryOrder()` | `POST /api/laundry/orders`, `PUT /api/laundry/orders/{id}/status` | `blanchisserie.html`, `staff.html` | Oui — cycle client live |
| F09 Note du séjour | `v_note_sejour`, `sejour`, `reservation`, `paiement`, `consommer` | `HotelController.stays()` | `GET /api/sejours` | `sejour.html`, `releve.html` | Oui — cycle client live |
| F10 Check-out/facture | UPDATE `sejour.date_checkout`, `aurel_verifier_solde_checkout`, `f_generer_facture`, `facture` | `HotelController.checkout()` | `POST /api/checkout/{id}` | `staff.html` | Oui — cycle client live |
| F11 Tableau de bord | `v_taux_occupation_mensuel`, `v_mouvements_jour`, `v_etat_chambres`, `v_ca_service`, `v_fidelite_client` | `HotelController.stats*()` | `GET /api/stats/*` | `staff.html` | Oui — Playwright dashboard + API rôles |
| F12 CRUD référentiels | INSERT/UPDATE/DELETE sur tables autorisées, `json_populate_record`, journal audit | `AdminController.*()` | `GET/POST/PUT/DELETE /api/admin/{name}` | `staff.html` | Oui — Playwright admin CRUD |
| F13 Comptes/authentification | `compte`, `client`, `code_otp`, `otp_request`, BCrypt, sessions mémoire | `AuthController.*()` | `/api/auth/*` | `signup.html`, `verify.html`, `login.html`, `forgot.html`, `reset.html` | Partiel — unitaires + inscription live; vérification OTP avec code externe ignorée |
| F14 Espace client | `reservation`, `sejour`, `facture`, `paiement`, `client_option`, `reclamation`, `avis` | `HotelController`, `WorkflowController`, `PublicController` | `/api/reservations`, `/api/sejours`, `/api/factures`, `/api/paiements`, `/api/client/*`, `/api/reclamations`, `/api/avis` | `account.html`, pages client | Oui — parcours client live |
| F15 Planning | `planning_shift`, trigger `aurel_verifier_planning_shift` | `WorkflowController.shifts()`, `createShift()` | `GET/POST /api/shifts` | `staff.html` | Oui — Playwright admin shift |

## Résultat de l'audit des appels

- 65 routes Spring extraites.
- 66 appels frontend normalisés.
- 0 appel frontend vers une route inexistante.
- Les appels `/api/admin/categorie_chambre` et `/api/admin/saison` utilisent la
  route générique `/api/admin/{name}`.
- Aucune donnée métier en dur dans les requêtes backend : les valeurs saisies
  sont transmises comme paramètres `JdbcTemplate`.
- Les concaténations SQL restantes concernent uniquement :
  - noms de tables/colonnes issus d'une whitelist `AdminController`,
  - filtres SQL statiques `DemoFilters`,
  - listes de placeholders `Collections.nCopies`.
- Aucun identifiant utilisateur n'est concaténé dans une requête SQL.

## Incohérences corrigées

- F01 : `f_chambres_disponibles` comptait les lignes de réservation au lieu du
  nombre `nb_chambres`, puis retournait toutes les chambres prêtes. Migration 21
  corrige le calcul et limite les résultats au nombre de chambres disponibles.
- F03 : la modification ne permettait pas de changer la catégorie ni le nombre
  de chambres. Backend et écran client ont été complétés.
- Permissions : `reservation` et FNB ne voient plus factures/paiements.
- Blanchisserie : FNB, housekeeping, DG et operations ne voient plus les commandes
  de blanchisserie; admin, réception, finance et laundry restent autorisés.
- Compte `demo.operations` ajouté au script de validation.

## Tests API exécutés

- Matrice réelle des permissions : 10 rôles, 1 test réussi.
- Parcours client complet : réservation, paiement simulé, check-in, séjour,
  blanchisserie, facture, check-out, annulation : 1/1 réussi.
- Parcours administrateur : 11 réussis, 3 ignorés.
- Maven : 58 tests, 0 échec, 0 erreur.
- Vérificateur frontend/backend : 0 route absente.
