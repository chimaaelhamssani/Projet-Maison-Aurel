# Rapport final — reconstruction vierge MAISON AUREL

Date : 22 décembre 2026

## Sauvegardes

- Projet : `C:\Users\USER\Downloads\MAISON_AUREL_BACKUP_20261222_173006.zip`
- Base active : `C:\Users\USER\Downloads\maison_aurel_backup_20261222_173005.dump`

La base active `maison_aurel` n'a pas été modifiée.

## Reconstruction PostgreSQL vierge

Base créée : `maison_aurel_fresh_20261222_1830`.

Résultat des scripts `db/*.sql` :

- 33 tables publiques visibles (32 tables du cahier + `hero_clip`)
- 11 vues publiques
- 24 triggers actifs
- 10 comptes de démonstration

Le compte `demo.operations` a été ajouté au script de comptes.

## Tests exécutés

- Maven hors ligne : 58 tests, 0 échec, 0 erreur.
- Base vierge : scripts T1–T11 exécutés.
- T1 disponibilité : PASS
- T2 surréservation / limite : PASS
- T3 capacité : PASS
- T4 acompte unique : PASS
- T5 chambre sale/mauvaise catégorie puis chambre prête : PASS
- T6 restaurant, spa, blanchisserie express : PASS
- T7 consommation après séjour terminé : PASS
- T8 check-out impayé : PASS
- T9 remboursement anticipé/tardif : PASS
- T10 occupation, ADR, RevPAR : PASS
- T11 disponibilité multi-chambres : PASS
- Vérificateur frontend/backend : 65 routes, 66 appels, 0 route absente.
- Playwright base fraîche : 32 réussis, 2 live client préparés après données réelles,
  1 OTP ignoré dans le lot; 35 tests ciblés au total.

## SMTP

L'implémentation SMTP existe dans `MailService.java`, mais un envoi réel n'a pas été
exécuté faute d'identifiants externes. Les variables restent dans
`application/.env.example` uniquement.

Variables nécessaires :

- `SMTP_HOST`
- `SMTP_PORT`
- `SMTP_USERNAME`
- `SMTP_PASSWORD`
- `SMTP_SENDER`
- `SMTP_AUTH`
- `SMTP_STARTTLS`
- `SMTP_SSL`
- `OTP_MODE=smtp`

## Restant non vérifié

- Envoi SMTP réel.
- Fournisseur PSP/paiement réel.
- Vérification OTP avec code reçu réellement par e-mail.
