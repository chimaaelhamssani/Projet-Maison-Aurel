# Rapport d'audit v4 — MAISON AUREL

Date : 19 décembre 2026

## 1. Synthèse

- Backend validation : Spring Boot, port 8083
- Base staging : `maison_aurel_merge_stage_20261219_014200`
- Port 8080 : aucune modification
- Base active `maison_aurel` : aucune modification
- Frontend : 37 pages HTML, scripts JavaScript
- PostgreSQL : 29 tables, 7 vues, 22 triggers sur les bases vérifiées

## 2. Compteurs recalculés par script

Sortie de [calculate_compliance_v4.py](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/calculate_compliance_v4.py):

```text
RG: Fait 26, Partiel 8, Manquant 0, Non vérifié 0
F: Fait 8, Partiel 7, Manquant 0, Non vérifié 0
T: Fait 10, Partiel 0, Manquant 0, Non vérifié 0
GLOBAL: Fait 44, Partiel 15, Manquant 0, Non vérifié 0
Score: 51.5 / 59
Pourcentage: 87.29 %
```

Méthode : Fait = preuve exécutée HTTP/SQL/navigateur; Partiel = implémentation visible mais test/couverture incomplet; Manquant = aucune implémentation vérifiable; Non vérifié = aucune preuve exécutée.

## 3. Lot A — inventaire croisé

- [Matrice cohérence Markdown](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/Matrice_coherence_front_back_db.md)
- [Matrice cohérence CSV](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/Matrice_coherence_front_back_db.csv)

Résultat scripté :

```text
37 pages HTML
72 routes Java
36 tables/vues détectées
1093 éléments/relations inventoriés
```

## 4. Lot B — ajout des fonctionnalités présentes dans le front

- Migration [05_content_images.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/05_content_images.sql): paramètres hôtel, devise, horaires, image_url et table otp_request.
- Scripts `db/02`: aucune table compte, client ou code OTP; aucun hash, mot de passe ou secret.
- Configuration hôtel modifiable via `PUT /api/admin/configuration`.
- CRUD employés ajouté via `POST/PUT /api/admin/employes`.
- Les suppressions d'employés restent logiques ou refusées pour préserver l'historique.

## 5. Lot C — écrans/colonnes manquants

Fonctionnalités principales présentes :

- Disponibilités, réservation, modification/annulation
- Acompte, check-in, séjour, services, paiement, facture, checkout
- Réservations client, factures, profil, préférences, demandes
- Administration : référentiels, tarifs, rôles/permissions, employés, audit
- Planning shifts
- Statistiques occupation/ADR/RevPAR/CA service

Limites :

- CRUD employé UI complet non prouvé de bout en bout.
- CRUD référentiels non entièrement testé dans le navigateur.
- Création/suppression des pages métier secondaires reste partielle.

## 6. Lot D — images, textes et navigateur

Inventaire images :

- [images_inventory.csv](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/images_inventory.csv)
- [images_inventory.md](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/images_inventory.md)
- 62 références vérifiées
- 0 référence locale manquante

Captures réelles :

- [Accueil](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/screens/accueil.png)
- [Réservation](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/screens/booking.png)
- [Connexion](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/screens/login.png)
- [Espace staff](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/screens/staff.png)

Tests Playwright :

```text
9 tests exécutés
8 réussis
1 ignoré
Durée: 22.4 secondes
```

Tests réussis : contenu de contact, payload contact, offres, réservation/availability, login invalide, erreur staff, événements, pages légales.

## 7. Lot E — écarts partiels

Preuves HTTP staging :

- Employé créé par l'API HTTP : `http.v4.employee964@example.invalid`, id 32, rôle housekeeping.
- Configuration mise à jour HTTP : horaires `Arrivée 15 h - Départ 12 h`, devise `EUR`.
- SQL : les deux écritures sont présentes dans staging.
- 15 tests Maven réussis.
- Migration `05` appliquée sur staging.

Annulation/RG12 :

- Réservation à plus de 48 h : remboursement accepté.
- Réservation à 12 h : remboursement refusé.

OTP :

- Table persistante `otp_request` créée.
- Quota de 3 demandes/10 minutes implémenté côté base dans le code.
- L'envoi SMTP réel reste non vérifié.

## 8. Reproducibilité

Scripts disponibles :

- [db/01_schema.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/01_schema.sql)
- [db/02_donnees_base.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/02_donnees_base.sql)
- [db/03_donnees_activite.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/03_donnees_activite.sql)
- [db/04_complements.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/04_complements.sql)
- [db/05_content_images.sql](C:/Users/USER/Downloads/MAISON_AUREL/db/05_content_images.sql)

`db/02` ne contient ni compte, ni client, ni OTP, ni hash ni secret.

Reconstruction précédente vérifiée : 29 tables, 7 vues, 72 comptes, 27 réservations, 21 séjours, 46 paiements, 20 factures.

## 9. Port 5000

- [Clarification port 5000](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/port_5000.md)
- PID 31672 : Python hors dépôt
- `application/server.js` : serveur Node du dépôt
- Aucun serveur frontend unique documenté n'a été imposé au moment du rapport

## 10. Plan de production

- [db/apply_to_prod.ps1](C:/Users/USER/Downloads/MAISON_AUREL/db/apply_to_prod.ps1)
- Script non exécuté
- Prévoit pg_dump, migration 04/05, build JAR et commande de retour arrière

## 11. Progression et reprise

- [PROGRESS.md](C:/Users/USER/Downloads/MAISON_AUREL/docs/audit/PROGRESS.md)

## 12. Non vérifié / non fait

- Livraison réelle SMTP dans une boîte e-mail.
- Passage complet des 72 routes × 5 familles de rôles.
- Parcours navigateur complet client/réception/admin.
- CRUD employés/référentiels complètement prouvé dans le navigateur.
- Blocage employé réel avec reconnexion.
- Passerelle bancaire réelle.
- Quota OTP après redémarrage prouvé par un parcours end-to-end complet.
