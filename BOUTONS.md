# Inventaire courant des pages et boutons — MAISON AUREL

> Le fichier `BOUTONS.md` initial était absent. Cet inventaire est reconstitué à partir des 46 fichiers HTML présents dans `application/public/`, du code des composants et des tests Playwright existants. Il ne prétend pas contenir un ancien cahier de boutons introuvable.

## Vérification des pages

Le test Playwright `application/tests/e2e/all-pages.spec.cjs` couvre les routes statiques et vérifie : réponse HTTP, erreurs JavaScript, liens internes, affichage mobile, images cassées et boutons sans libellé/nom accessible. Les quatre tests de cette spécification ont réussi lors du passage navigateur du 24/12/2026.

| Zone | Pages / vues représentatives | Contrôles/boutons constatés | Preuve |
|---|---|---|---|
| Site public | Accueil, Chambres & Suites, Chambres disponibles, Offres, Restaurant, Spa, Blanchisserie, Expériences, Événements, Guides, Contact, pages légales | Liens de navigation, réservation, formulaires contact/newsletter, filtres et demandes de brochure | `all-pages.spec.cjs`; `public-pages.spec.cjs` |
| Réservation | `booking.html`, `reservations.html` | Rechercher, sélectionner une catégorie, confirmer, ouvrir un dossier, modifier, annuler, simuler un paiement, imprimer la confirmation | `v6-client-lifecycle.spec.cjs`; capture `v6-client-booking-created.png` |
| Compte client | `account.html`, `sejour.html`, `services.html`, `releve.html`, `remarques.html`, `parametres.html` | Profil, paiements simulés, services, factures, avis et réclamations | `v6-client-lifecycle.spec.cjs`; captures de facture et de services |
| Personnel — réservations | Onglet « Réservations » | Confirmer, annuler, check-in, check-out | `v6-client-lifecycle.spec.cjs`; captures `v6-staff-checkin.png`, `v6-staff-checkout.png` |
| Personnel — séjours | Onglet « Séjours & consommations » | Ouvrir les consommations, ajouter restaurant/spa, modifier leur état | Captures `v6-staff-restaurant-spa-consumptions.png`, `v6-staff-restaurant-spa-delivered.png` |
| Personnel — blanchisserie | Onglet « Blanchisserie » et page client `blanchisserie.html` | Créer une commande, faire avancer son statut jusqu'à `livree` | Captures `v6-client-laundry-submitted.png`, `v6-staff-laundry-delivered.png` |
| Personnel — factures | Onglet « Factures & paiements » et espace client | Consulter facture/paiements, imprimer ou enregistrer en PDF | `v6-client-invoice-print-view.png`, `v6-facture-client.pdf` |
| Personnel — pilotage | Onglet « Tableau de bord » | Afficher occupation mensuelle, ADR, RevPAR et revenus des services | Capture `v6-staff-occupation-dashboard.png`; test `workspace-navigation.spec.cjs` |
| Administration | Onglet « Administration » | Configuration, employés, permissions, tarifs saisonniers, référentiels, audit | Capture `v6-admin-seasonal-tariffs.png`; code `application/public/js/staff.js` |
| Shifts et chambres | Onglets « Planning des shifts », « État des chambres », « Chambres disponibles » | Créer un shift, consulter les états et vérifier les disponibilités | `workspace-navigation.spec.cjs`; tests live dépendants des comptes de validation |

## Périmètre effectivement exercé

- **Pages et navigation :** les 4 contrôles de la spécification `all-pages.spec.cjs` ont réussi; le passage complet de 39 tests a ensuite relevé des tests de contenu obsolètes et des tests live sans variables d'environnement, détaillés dans [RAPPORT_FINAL.md](RAPPORT_FINAL.md).
- **Cycle hôtelier :** réservation créée, modifiée et annulée; check-in/check-out; consommations; acompte/solde simulés; facture PDF; dashboard.
- **Tarifs et services :** l'écran de grille saisonnière est visible; restaurant, spa et blanchisserie ont été suivis sur un séjour.
- **Non exécuté :** le bouton « Supprimer » de l'administration et le test E2E qui supprime une référence. Ce test destructif attend une autorisation explicite.

## Onglets du personnel

Selon le rôle connecté, le code déclare les onglets suivants dans `application/public/js/staff.js` :

1. Tableau de bord
2. Réservations
3. Séjours & consommations
4. Factures & paiements
5. Réclamations affectées
6. Demandes de service
7. Blanchisserie
8. Planning des shifts
9. État des chambres
10. Chambres disponibles
11. Administration (administrateur seulement)

Les contrôles sont filtrés selon le rôle; un onglet absent d'un compte non autorisé ne constitue pas un bouton manquant.
