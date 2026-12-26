# Correspondance frontend — table/vue → API → rôle → page

Source vérifiée : base PostgreSQL `maison_aurel_final_20261222`,
backend Spring Boot 3.4.1 et `application/public`.

| Table/vue | Fonctionnalité | Route API | Rôle | Page |
|---|---|---|---|---|
| `hotel` | Configuration, coordonnées, horaires, devise | `GET /api/configuration`, `PUT /api/admin/configuration` | Public; admin | Toutes les pages publiques, administration |
| `categorie_chambre`,`equiper`,`equipement` | Catalogue, détails, équipements | `GET /api/categories` | Public; tous les rôles | `rooms.html`,`room.html`,`booking.html`,`account.html` |
| `chambre` | Chambres physiques, état | `GET /api/rooms`, `PUT /api/rooms/{room}/status`, `GET /api/disponibilites` | Réception, housekeeping, admin, public | `staff.html`,`chambres-disponibles.html`,`booking.html` |
| `saison`,`tarifer` | Tarifs saisonniers | `GET /api/admin/tarifs`, CRUD `/api/admin/tarifs` | Admin | `staff.html` |
| `compte`,`client`,`employe`,`employe_compte` | Authentification, profils, comptes employés | `/api/auth/*`,`GET/PUT /api/moi`,`/api/admin/employes` | Client, employé, admin | Authentification, espace client, administration |
| `code_otp`,`otp_request` | OTP inscription/réinitialisation | `/api/auth/verifier`, `/api/auth/mot-de-passe-oublie`, `/api/auth/verifier-reset` | Public | `signup.html`,`verify.html`,`forgot.html`,`reset.html` |
| `role`,`role_permission` | Permissions RBAC | `GET/POST/PUT /api/admin/role-permissions` | Admin | `staff.html` |
| `offre`,`f_offres_eligibles` | Offres, éligibilité | `GET /api/offres`,`GET /api/offres-eligibles` | Public, client | `offres.html`,`experiences.html`,`fidelite.html`,`booking.html` |
| `reservation` | CRUD réservation, annulation | `/api/reservations` | Client, réservation, réception, admin | `booking.html`,`reservations.html`,`staff.html` |
| `sejour`,`v_note_sejour` | Séjour, check-in, check-out, solde | `/api/sejours`,`/api/checkin/*`,`/api/checkout/*` | Client, réception, admin, services | `sejour.html`,`staff.html` |
| `paiement`,`v_reste_a_payer` | Acompte, solde, remboursements | `/api/client/paiements`,`/api/paiements*` | Client, finance, réception, admin | `reservations.html`,`releve.html`,`staff.html` |
| `facture`,`v_facture_sejour` | Facturation finale | `/api/factures`,`POST /api/checkout/*` | Client, finance, réception, admin | `releve.html`,`staff.html` |
| `consommer`,`service` | Consommations et prix figé | `/api/services`,`/api/consommations*` | Client, réception, F&B, housekeeping | `services.html`,`sejour.html`,`staff.html` |
| `consommer(type_flux='blanchisserie')` | Commandes blanchisserie | `/api/laundry/orders*` | Client, laundry, réception, finance, admin | `blanchisserie.html`,`staff.html` |
| `consommer(type_flux='demande_service')` | Demandes restaurant/spa/conciergerie | `/api/service-requests*` | Client, réception, F&B, housekeeping | `services.html`,`staff.html` |
| `reclamation`,`avis` | Réclamations, avis | `/api/reclamations*`,`/api/avis` | Client, employés concernés | `remarques.html`,`reservations.html`,`staff.html` |
| `planning_shift` | Shifts | `/api/shifts*` | DG, operations, réception, admin | `staff.html` |
| `v_taux_occupation_mensuel` | Occupation, ADR, RevPAR | `GET /api/stats/occupation` | DG, finance, operations, admin | `staff.html` |
| `v_mouvements_jour`,`v_etat_chambres` | Arrivées/départs/état chambres | `/api/stats/mouvements`,`/api/stats/chambres` | DG, finance, réception, operations | `staff.html` |
| `v_ca_service`,`v_ca_par_service` | Chiffre d'affaires par service | `GET /api/stats/services` | DG, finance, operations, admin | `staff.html` |
| `v_fidelite_client` | Points et niveau | `GET /api/stats/fidelite` | Client, DG, finance, admin | `fidelite.html`,`staff.html` |
| `evenement`,`faq`,`offre`,`hero_clip` | Contenu public | `/api/evenements`,`/api/faq`,`/api/offres`,`/api/hero` | Public | `evenements.html`,`index.html`,`offres.html`,`accueil-v2.html` |
| `journal_audit` | Journal des actions | `GET /api/admin/audit` | Admin | `staff.html` |

## Pages techniques retirées ou regroupées

- Aucun élément technique n’est exposé dans les écrans métier.
- Les vues SQL ne sont jamais appelées directement par le frontend : seules les
  routes Spring correspondantes sont utilisées.
- Les anciennes pages statiques restent des pages publicitaires/pédagogiques
  uniquement lorsqu'elles contiennent des liens vers des fonctionnalités réelles.
