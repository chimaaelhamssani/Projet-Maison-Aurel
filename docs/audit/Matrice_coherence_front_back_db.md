# Matrice de cohérence front / backend / PostgreSQL

> Inventaire statique déterministe. Une correspondance de route ou la présence d'un fichier ne prouve pas l'exécution, la persistance ou l'autorisation.

## Compteurs
- Appels API uniques du front sans route Spring détectée : **0**
- Routes Spring sans appel API statique détecté : **1**
- Tables du schéma sans référence SQL/Java détectée : **1 / 32**
- Fonctionnalités F01–F15 sans fichier d'écran associé : **0 / 15**
- Routes Java trouvées : **80** (80 couples méthode/URL uniques)
- Tables et vues de schéma : **32 tables, 7 vues**

## Éléments front sans route (tous si moins de 20)

## Routes sans appel front détecté (tous si moins de 20)
- POST /api/reservations/{}/confirmer — backend\src\main\java\ma\aurel\HotelController.java:447

## Tables sans référence SQL/Java détectée (tous si moins de 20)
- fusion_archive_reservation_validation

## Fonctionnalités sans fichier d'écran (tous si moins de 20)

## Limites de mesure
- Les appels construits dynamiquement, les wrappers tiers, les formulaires sans appel API direct et les usages via SQL dynamique peuvent ne pas être reliés.
- Une route absente de cette liste peut rester inutilisable ou non autorisée; une route non appelée peut être consommée par un client externe ou une page construite dynamiquement.
- « Table sans référence » signifie aucune occurrence dans les requêtes SQL Java ou dans les références SQL du schéma; les relations par FK seules ne comptent pas comme usage applicatif.
- « Fonctionnalité sans écran » mesure uniquement la présence des fichiers mappés; ce n'est pas un test navigateur.
