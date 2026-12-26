# Reconstruction frontend finale — MAISON AUREL

## Sauvegarde

- Frontend sauvegardé :
  `C:\Users\USER\Downloads\MAISON_AUREL_FRONTEND_BACKUP_20261222_190715.zip`
- Base de travail sauvegardée :
  `C:\Users\USER\Downloads\maison_aurel_work_backup_20261222_185750.dump`

## Correspondance réalisée

La matrice complète est dans
[`MAPPING_FRONTEND_TABLE_API_ROLE_PAGE.md`](./MAPPING_FRONTEND_TABLE_API_ROLE_PAGE.md).

Elle couvre les tables, vues, routes Spring, rôles et pages pour :

- catégories et chambres;
- disponibilité et tarifs saisonniers;
- réservations, séjours et check-in/check-out;
- acomptes, soldes, paiements et factures;
- consommations, demandes de service et blanchisserie;
- réclamations et avis;
- fidélité, offres et préférences;
- planning, chambres, réclamations, factures, statistiques;
- administration des référentiels, employés, rôles, audit et journal.

## Vérifications frontend

- 45 pages chargées.
- Liens internes vérifiés.
- Ancres vérifiées.
- Images locales vérifiées sans 404.
- Responsive 390 px vérifié.
- 41 tests Playwright réussis.
- 3 tests ignorés pour credentials externes/PSP/OTP.
- Aucun appel frontend vers une route Spring inexistante.

## Résultats à ne pas présenter comme réels

- SMTP réel : non exécuté sans identifiants externes.
- Paiement/PSP réel : volontairement non exécuté.
- OTP e-mail réel : non exécuté sans fournisseur SMTP.

## Vérification de l'extrait

- L'archive a été extraite dans un dossier indépendant.
- Le JAR extrait a démarré avec PostgreSQL sur le port 8083.
- `GET /index.html` : HTTP 200.
- `GET /api/configuration` : HTTP 200.
- `GET /api/categories` : HTTP 200.
- 16 tests Playwright ciblés ont réussi contre le serveur lancé depuis l'extrait.
