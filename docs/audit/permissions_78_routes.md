# Matrice des permissions - routes Spring

Nombre de routes avec signature statique: 80

| Méthode | Route | Contrôleur | Anonyme attendu | Anonyme obtenu | Client attendu | Réception attendu | Manager attendu | Admin attendu |
|---|---|---|---:|---:|---:|---:|---:|---:|
| GET | `/api/admin/hotels` | AdminController.java | 401 | 401 | 403 | 403 | 403 | 200 |
| GET | `/api/admin/{name}` | AdminController.java | 401 | 400 | 403 | 403 | 403 | 200 |
| GET | `/api/admin/tarifs` | AdminController.java | 401 | 401 | 403 | 403 | 403 | 200 |
| POST | `/api/admin/tarifs` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| PUT | `/api/admin/tarifs/{category}/{season}` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| POST | `/api/admin/{name}` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| PUT | `/api/admin/{name}/{id}` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| DELETE | `/api/admin/{name}/{id}` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| POST | `/api/admin/comptes/{id}/statut` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| POST | `/api/admin/employes` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| PUT | `/api/admin/employes/{id}` | AdminController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| POST | `/api/auth/inscription` | AuthController.java | 200 | Non execute | 200 | 200 | 200 | 200 |
| POST | `/api/auth/verifier` | AuthController.java | 200 | Non execute | 200 | 200 | 200 | 200 |
| POST | `/api/auth/renvoyer-code` | AuthController.java | 200 | Non execute | 200 | 200 | 200 | 200 |
| POST | `/api/auth/mot-de-passe-oublie` | AuthController.java | 200 | Non execute | 200 | 200 | 200 | 200 |
| POST | `/api/auth/verifier-reset` | AuthController.java | 200 | Non execute | 200 | 200 | 200 | 200 |
| POST | `/api/auth/reinitialiser` | AuthController.java | 200 | Non execute | 200 | 200 | 200 | 200 |
| POST | `/api/auth/connexion` | AuthController.java | 200 | Non execute | 200 | 200 | 200 | 200 |
| GET | `/api/configuration` | HotelController.java | 200 | 200 | 200 | 200 | 200 | 200 |
| PUT | `/api/admin/configuration` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| GET | `/api/categories` | HotelController.java | 200 | 200 | 200 | 200 | 200 | 200 |
| GET | `/api/services` | HotelController.java | 200 | 200 | 200 | 200 | 200 | 200 |
| GET | `/api/evenements` | HotelController.java | 401 | 200 | 403 | 403 | 403 | 403 |
| GET | `/api/faq` | HotelController.java | 401 | 200 | 403 | 403 | 403 | 403 |
| GET | `/api/forfaits` | HotelController.java | 200 | 200 | 200 | 200 | 200 | 200 |
| GET | `/api/offres` | HotelController.java | 200 | 200 | 200 | 200 | 200 | 200 |
| GET | `/api/offres-eligibles` | HotelController.java | 200 | 400 | 200 | 200 | 200 | 200 |
| GET | `/api/disponibilites` | HotelController.java | 200 | 400 | 200 | 200 | 200 | 200 |
| GET | `/api/reservations` | HotelController.java | 401 | 401 | 200 | 200 | 403 | 403 |
| POST | `/api/reservations` | HotelController.java | 401 | Non execute | 200 | 200 | 403 | 403 |
| PUT | `/api/reservations/{id}` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| POST | `/api/reservations/{id}/annuler` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| POST | `/api/reservations/{id}/annuler-hotel` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| POST | `/api/reservations/{id}/confirmer` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| POST | `/api/checkin/{reservation}` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| POST | `/api/checkout/{sejour}` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/sejours` | HotelController.java | 401 | 401 | 200 | 200 | 403 | 403 |
| POST | `/api/sejours/{id}/prolonger` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/avis` | HotelController.java | 401 | 401 | 200 | 403 | 403 | 403 |
| POST | `/api/avis` | HotelController.java | 401 | Non execute | 200 | 403 | 403 | 403 |
| GET | `/api/reclamations` | HotelController.java | 401 | 401 | 200 | 200 | 403 | 403 |
| POST | `/api/reclamations` | HotelController.java | 401 | Non execute | 200 | 200 | 403 | 403 |
| PUT | `/api/reclamations/{id}/statut` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/consommations/{sejour}` | HotelController.java | 401 | 400 | 403 | 403 | 403 | 403 |
| POST | `/api/consommations` | HotelController.java | 401 | Non execute | 403 | 200 | 403 | 403 |
| POST | `/api/consommations/{sejour}/statut` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/factures` | HotelController.java | 401 | 401 | 200 | 200 | 403 | 403 |
| GET | `/api/paiements` | HotelController.java | 401 | 401 | 200 | 200 | 403 | 403 |
| POST | `/api/client/paiements` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| POST | `/api/paiements` | HotelController.java | 401 | Non execute | 200 | 200 | 403 | 403 |
| POST | `/api/paiements/{id}/remboursement/terminer` | HotelController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/stats/occupation` | HotelController.java | 401 | 401 | 403 | 403 | 200 | 200 |
| GET | `/api/stats/mouvements` | HotelController.java | 401 | 401 | 403 | 403 | 200 | 200 |
| GET | `/api/stats/chambres` | HotelController.java | 401 | 401 | 403 | 403 | 200 | 200 |
| GET | `/api/stats/services` | HotelController.java | 401 | 401 | 403 | 403 | 200 | 200 |
| GET | `/api/stats/fidelite` | HotelController.java | 401 | 401 | 403 | 403 | 200 | 200 |
| GET | `/api/moi` | PublicController.java | 401 | 401 attendu | 200 | 200 | 403 | 403 |
| PUT | `/api/moi` | PublicController.java | 401 | Non execute | 200 | 200 | 403 | 403 |
| POST | `/api/contact` | PublicController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/client/options` | WorkflowController.java | 401 | 401 | 200 | 403 | 403 | 403 |
| PUT | `/api/client/options` | WorkflowController.java | 401 | Non execute | 200 | 403 | 403 | 403 |
| POST | `/api/client/supprimer-compte` | WorkflowController.java | 401 | Non execute | 200 | 403 | 403 | 403 |
| POST | `/api/client/favoris/{categorie}` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| DELETE | `/api/client/favoris/{categorie}` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/shifts` | WorkflowController.java | 401 | 401 | 403 | 403 | 403 | 403 |
| POST | `/api/shifts` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| PUT | `/api/shifts/{id}/annuler` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/rooms` | WorkflowController.java | 401 | 401 | 403 | 200 | 403 | 403 |
| PUT | `/api/rooms/{room}/status` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/service-requests` | WorkflowController.java | 401 | 401 | 403 | 403 | 403 | 403 |
| POST | `/api/service-requests` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| PUT | `/api/service-requests/status` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/laundry/orders` | WorkflowController.java | 401 | 401 | 403 | 403 | 403 | 403 |
| POST | `/api/laundry/orders` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| PUT | `/api/laundry/orders/{id}/status` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 403 |
| GET | `/api/admin/role-permissions` | WorkflowController.java | 401 | 401 | 403 | 403 | 403 | 200 |
| GET | `/api/admin/employes` | WorkflowController.java | 401 | 401 | 403 | 403 | 403 | 200 |
| POST | `/api/admin/role-permissions/{idRole}/{permission}` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| PUT | `/api/admin/role-permissions/{idRole}/{permission}` | WorkflowController.java | 401 | Non execute | 403 | 403 | 403 | 200 |
| GET | `/api/admin/audit` | WorkflowController.java | 401 | 401 | 403 | 403 | 403 | 200 |