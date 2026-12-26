# Rapport frontend final — MAISON AUREL

Date : 22 décembre 2026

## Reconstruction

- Le frontend existant a été sauvegardé avant toute reconstruction.
- La correspondance est documentée dans
  [`MAPPING_FRONTEND_TABLE_API_ROLE_PAGE.md`](./MAPPING_FRONTEND_TABLE_API_ROLE_PAGE.md).
- 45 pages ont été vérifiées.
- Toutes les données dynamiques sont chargées depuis Spring Boot/PostgreSQL.
- Les vues SQL ne sont jamais appelées directement depuis le navigateur.
- Les contrôles sont masqués ou désactivés selon le rôle côté serveur.
- Le style noir/blanc, les typographies Cormorant Garamond/Jost et les
  états chargement/vide/erreur sont conservés.

## Pages et éléments supprimés

- Aucune page HTML demandée par le cahier n'a été supprimée.
- Aucun bouton lié à une fonctionnalité F01–F15 n'a été supprimé.
- Les anciens liens ancrés décoratifs vers `rooms.html#deluxe`,
  `rooms.html#junior` et `rooms.html#aurel` ont été remplacés par des liens
  réels vers les fiches `room.html?id=...`.
- Les anciennes listes statiques d'offres et d'événements ont été remplacées
  par des chargements depuis `/api/offres` et `/api/evenements`.
- Les chiffres fixes de l'accueil ont été remplacés par les catégories et
  superficies réelles chargées depuis `/api/categories`.

## Images

- Toutes les images locales référencées ont été vérifiées sans image cassée.
- Les sources et auteurs sont documentés dans
  [`docs/CREDITS_IMAGES.md`](../CREDITS_IMAGES.md).
- Les images sont stockées dans `application/public/images`.
- Aucun lien Unsplash externe n'est utilisé comme source directe d'affichage
  des pages; les fichiers sont locaux.

## Résultats Playwright

- 44 tests exécutés.
- 41 réussis.
- 3 ignorés uniquement pour données externes absentes :
  - paiement accepté/refusé avec réservations `E2E_PAYMENT_*`;
  - vérification OTP avec code reçu `E2E_OTP_CODE`.
- Le cycle complet client, check-in, blanchisserie, facture, check-out,
  annulation et rôles live passe.
