# MLD complet — MAISON AUREL

Source vérifiée : copie isolée `maison_aurel_work_20261222_014511`.
Périmètre : 32 tables du schéma cible PostgreSQL.

| Table | Clé primaire | Clés étrangères / uniques |
|---|---|---|
| `avis` | `id_avis` | `num_sejour` → `sejour(num_sejour)` ; UNIQUE `num_sejour` |
| `categorie_chambre` | `id_categorie` | `id_hotel` → `hotel(id_hotel)` ; UNIQUE (`id_hotel`,`libelle`) |
| `chambre` | `num_chambre` | `id_categorie` → `categorie_chambre(id_categorie)` |
| `client` | `id_client` | `id_compte` → `compte(id_compte)` ; UNIQUE `email`,`id_compte` |
| `client_option` | `id_client_option` | `id_client` → `client(id_client)` ; `id_categorie` → `categorie_chambre(id_categorie)` |
| `code_otp` | `id_code` | `id_compte` → `compte(id_compte)` ON DELETE CASCADE |
| `comprendre` | (`id_forfait`,`id_service`) | `id_forfait` → `forfait(id_forfait)` ; `id_service` → `service(id_service)` |
| `compte` | `id_compte` | UNIQUE `email` |
| `consommer` | (`num_sejour`,`id_service`,`date_heure`) | `num_sejour` → `sejour(num_sejour)` ; `id_service` → `service(id_service)` |
| `employe` | `id_employe` | `id_compte` → `compte(id_compte)` ; `id_role` → `role(id_role)` ; `id_hotel` → `hotel(id_hotel)` |
| `employe_compte` | (`id_employe`,`id_compte`) | `id_employe` → `employe(id_employe)` ; `id_compte` → `compte(id_compte)` ; UNIQUE `id_compte` |
| `equipement` | `id_equipement` | UNIQUE `libelle` |
| `equiper` | (`id_categorie`,`id_equipement`) | `id_categorie` → `categorie_chambre(id_categorie)` ; `id_equipement` → `equipement(id_equipement)` |
| `evenement` | `id_evenement` | `id_hotel` → `hotel(id_hotel)` |
| `facture` | `num_facture` | `num_sejour` → `sejour(num_sejour)` ; UNIQUE `num_sejour` |
| `faq` | `id_faq` | — |
| `forfait` | `id_forfait` | `id_hotel` → `hotel(id_hotel)` ; UNIQUE `libelle` |
| `fusion_archive_reservation_validation` | `id_archive` | `target_reservation_id` → `reservation(num_reservation)` ; UNIQUE (`source_database`,`source_reservation_id`) |
| `hotel` | `id_hotel` | UNIQUE `email` |
| `journal_audit` | `id_audit` | `id_compte` → `compte(id_compte)` |
| `offre` | `id_offre` | `id_hotel` → `hotel(id_hotel)` ; UNIQUE `code_offre` |
| `otp_request` | `id_otp_request` | — |
| `paiement` | `id_paiement` | `num_reservation` → `reservation(num_reservation)` ; `id_employe` → `employe(id_employe)` ; `id_paiement_origine` → `paiement(id_paiement)` |
| `planning_shift` | `id_shift` | `id_employe` → `employe(id_employe)` ; `id_employe_remplacant` → `employe(id_employe)` ; UNIQUE (`id_employe`,`jour`,`heure_debut`) |
| `reclamation` | `id_reclamation` | `id_client` → `client(id_client)` ; `id_employe` → `employe(id_employe)` |
| `reservation` | `num_reservation` | `id_client` → `client(id_client)` ; `id_categorie` → `categorie_chambre(id_categorie)` ; `id_forfait` → `forfait(id_forfait)` ; `id_employe` → `employe(id_employe)` ; `id_offre` → `offre(id_offre)` ; `num_chambre` → `chambre(num_chambre)` |
| `role` | `id_role` | UNIQUE `code_role` |
| `role_permission` | (`id_role`,`code_permission`) | `id_role` → `role(id_role)` |
| `saison` | `id_saison` | UNIQUE `libelle` |
| `sejour` | `num_sejour` | `num_reservation` → `reservation(num_reservation)` ; `id_employe_arrivee`/`id_employe_depart` → `employe(id_employe)` ; UNIQUE `num_reservation` |
| `service` | `id_service` | `id_hotel` → `hotel(id_hotel)` ; UNIQUE `libelle` |
| `tarifer` | (`id_categorie`,`id_saison`) | `id_categorie` → `categorie_chambre(id_categorie)` ; `id_saison` → `saison(id_saison)` |

Le dictionnaire colonne par colonne est disponible dans
[`Dictionnaire_donnees_complet.md`](./Dictionnaire_donnees_complet.md).
