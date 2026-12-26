# Rapport d'audit v5 — MAISON AUREL

**Relevé :** 20 décembre 2026  
**Périmètre de ce lot :** RG12, F11, factures, avis/réclamations, planning, audit, gestion des employés et navigation blanchisserie.  
**Statut global :** résultats ciblés vérifiés; projet non déclaré terminé.

## 1. Résumé

Le lot a vérifié la copie PostgreSQL `maison_aurel_payment_sim_validation_20261220_025958_c616a013` servie par le JAR Spring Boot sur 8083. Le port 8080 et la base active `maison_aurel` n'ont pas été utilisés en écriture. Les scénarios RG12 passent après correction d'une contrainte SQL qui bloquait la création d'un remboursement en attente. L'écran F11 affiche des métriques dont les valeurs API ont été comparées à une recomputation SQL. Les écrans staff/client factures, réclamations/avis, planning, audit, employés et blanchisserie ont été parcourus dans Playwright.

Le remboursement créé est une **demande en attente**, pas un transfert d'argent. Les 10 scénarios Playwright sont ciblés et ne remplacent pas une validation complète de tous les workflows T1–T10 ou de toutes les permissions. La contrainte d'un unique port applicatif sur toute la machine n'est pas satisfaite : une application Python externe au dépôt écoute sur 5000.

## 2. Sécurité et périmètre d'exécution

- Cible PostgreSQL vérifiée : `maison_aurel_payment_sim_validation_20261220_025958_c616a013`.
- JAR Spring Boot du projet : `8083`; `GET /` et `GET /api/configuration` répondent 200.
- Aucun listener sur 8080 au relevé; aucune requête ni écriture sur `maison_aurel`; aucune migration exécutée dans ce lot.
- Un processus Python hors dépôt, lancé depuis `C:\Users\USER\Desktop\app\venv\Scripts\python.exe app.py`, écoute sur 5000. Il n'a pas été arrêté dans cet environnement partagé.
- Les mots de passe temporaires utilisés pour les essais ont été générés en mémoire. Les empreintes des trois comptes de validation temporairement réinitialisés ont été restaurées; aucun mot de passe, hash, OTP ou jeton n'est inclus dans ce rapport. Les deux comptes employés créés par l'interface restent bloqués sur le staging.

## 3. Matrice de couverture et orphelins

Comparaison avec le relevé de matrice précédent, puis compteurs recalculés par `generate_coherence_matrix_v5.py` :

| Mesure statique | Avant | Après / relevé courant |
|---|---:|---:|
| Appels API front sans route Spring détectée | 0 | 0 |
| Routes Spring sans appel API front détecté | 2 | 1 |
| Tables sans référence SQL/Java détectée | 2/31 | 2/31 |
| Fonctionnalités F01–F15 sans fichier d'écran associé | 0/15 | 0/15 |
| Routes détectées / tables / vues | — | 77 / 31 / 7 |

Éléments nominativement listés (tous, car chaque catégorie contient moins de 20 éléments) :

- **Front sans route :** aucun.
- **Route sans appel front statique :** `POST /api/reservations/{id}/confirmer` — route de compatibilité historique.
- **Tables sans référence SQL/Java :** `fusion_archive_reservation_validation` — archive à conserver; `parametre` — ancienne table, la configuration courante est portée par `hotel`.
- **Fonctionnalités sans fichier d'écran :** aucune parmi F01–F15.

La matrice est un rapprochement statique par motifs de code. Un fichier d'écran ne prouve ni l'autorisation, ni l'appel réussi, ni la persistance. Le décompte de 77 routes dépasse l'ancien artefact de permissions à 72 routes; la matrice complète 77 routes × rôles n'a pas été rejouée dans ce lot.

## 4. RG12 — annulation et remboursement en attente

Le premier appel réel d'annulation admissible a échoué en HTTP 400. PostgreSQL signalait `ck_paiement_transaction_simulee` : la ligne de remboursement héritait `carte_simulee` sans métadonnées d'une transaction simulée réussie. La transaction a été annulée; la réservation 12 et son acompte sont restés présents.

Correction : une ligne de remboursement issue d'un acompte `carte_simulee` est créée avec le mode de destination `carte`, sans référence ni statut de transaction simulée. Elle demeure `a_traiter`; aucune opération de remboursement réelle n'est appelée.

| Cas | Arrivée / départ | Acompte simulé | Réponse API d'annulation | Vérification SQL |
|---|---|---:|---|---|
| Annulation au-delà du délai | 2026-12-27 / 2026-12-29 | 138,00 € | HTTP 200; `remboursements_crees=1`; `a_traiter` | Une ligne `remboursement`, 138,00 €, mode `carte`, origine paiement 8 |
| Annulation sous 48 h | 2026-12-21 / 2026-12-22 | 69,00 € | HTTP 200; `remboursements_crees=0`; `aucun` | Aucun remboursement; acompte conservé |

Les deux réservations annulées restent visibles dans `GET /api/reservations` pour le même client après rechargement. Les dates ont été recherchées avec les paramètres exacts `arrivee`, `depart`, `personnes=2`.

**Limite importante :** « remboursé » n'est pas le résultat de ces tests. Le montant est enregistré comme à traiter; aucun PSP ni transfert financier réel n'est configuré.

## 5. F11 — métriques vérifiées par API et SQL

`GET /api/stats/occupation` et `GET /api/stats/services` ont répondu 200 avec un compte admin. Les mêmes filtres de démonstration et formules que le contrôleur ont été rejoués en SQL. Résultat : **F11_API_SQL_COMPARISON=PASS**.

| Mois | Nuitées vendues / disponibles | Taux | ADR | RevPAR |
|---|---:|---:|---:|---:|
| 2026-11 | 2 / 570 | 0,35 % | 240,00 € | 0,84 € |
| 2026-12 | 3 / 589 | 0,51 % | 213,33 € | 1,09 € |
| 2027-01 | 4 / 589 | 0,68 % | 180,00 € | 1,22 € |
| 2027-02 | 4 / 532 | 0,75 % | 180,00 € | 1,35 € |

CA service non nul retourné par les deux calculs : **Petit-déjeuner 44,00 €** et **Pressing (pièce) 7,00 €**. Les autres services de la réponse affichent 0,00 € pour cette copie.

## 6. Factures, avis, réclamations, planning, audit et employés

Réponses HTTP réelles avec les rôles prévus :

| Endpoint | Rôle | HTTP | Lignes observées |
|---|---|---:|---:|
| `/api/admin/employes` | admin | 200 | 3 avant les deux créations UI |
| `/api/admin/role-permissions` | admin | 200 | 42 |
| `/api/admin/audit` | admin | 200 | 117 après les essais |
| `/api/factures` | admin et client titulaire | 200 | 1 |
| `/api/reclamations` | admin | 200 | 1 |
| `/api/reclamations` | client Alice / client Louis | 200 | 1 / 0 |
| `/api/avis` | client titulaire du séjour terminé | 200 | 1 |
| `/api/shifts` | admin | 200 | 2 |
| `/api/laundry/orders` | admin | 200 | 2 |

Le tableau admin affiche aussi le planning, les factures, les réclamations et le journal d'audit. Dans le navigateur connecté, un compte employé a été créé, passé au rôle `housekeeping`, puis bloqué. La vérification SQL a trouvé deux comptes créés par les essais avec rôle `housekeeping` et statut `bloque`.

## 7. Tests et captures

`mvn -o package` : **33 tests, 0 échec, 0 erreur, 0 ignoré**.  
`node --check` sur `staff.js` et `workspace-navigation.spec.cjs` : réussi.  
Playwright sur `http://127.0.0.1:8083` : **10/10 réussis** — 4 tests d'affichage avec API simulées et 6 tests connectés à la base de validation. Les tests live vérifient F11, les navigations blanchisserie client/staff, factures/avis/réclamations, écrans admin planning/audit, puis création/changement de rôle/blocage employé.

Captures live intégrées au PDF :

[[SCREENSHOT: screens/f11-dashboard-live.png|F11 — données réelles chargées depuis l'API 8083]]

[[SCREENSHOT: screens/laundry-client-live.png|Espace client — navigation vers les services et formulaire blanchisserie]]

[[SCREENSHOT: screens/laundry-staff-live.png|Espace staff — file de blanchisserie]]

[[SCREENSHOT: screens/admin-employee-created-blocked.png|Admin — employé créé, rôle modifié et compte bloqué]]

[[SCREENSHOT: screens/admin-workflow-modules-live.png|Admin — écrans factures, réclamations, shifts et audit]]

## 8. Données de démonstration et OTP

La reconstruction vierge déjà consignée au Lot H vérifie 31 tables et 7 vues; `db/03_donnees_activite.sql` crée deux clients, deux employés fonctionnels, trois réservations, deux séjours, quatre consommations, trois paiements, une facture, une réclamation, un avis et deux shifts. Les mots de passe seed sont aléatoires et hachés à l'exécution par `crypt()`; aucun hash fixe n'est stocké dans le script.

Le relevé courant est différent d'une reconstruction vierge, car les tests ont créé des écritures de validation : 6 clients, 5 employés, 13 réservations, 2 séjours, 4 consommations, 10 paiements, 1 facture, 1 réclamation, 1 avis, 2 shifts et 117 lignes d'audit.

Le lancement de démonstration `OTP_MODE=log` est décrit dans `docs/audit/OTP_mode_validation.md`. Dans ce mode aucun courriel n'est envoyé; le code apparaît dans les journaux locaux. Le JAR laissé en écoute sur 8083 utilise ici `OTP_MODE=smtp`; aucun test de livraison SMTP externe n'a été exécuté dans ce lot.

## 9. Non vérifié / non fait

- Pas de remboursement financier réel, de PSP ou de preuve de mouvement bancaire.
- Pas de test des 77 routes × rôles, ni de couverture complète des scénarios T1–T10.
- Pas de commande de blanchisserie soumise depuis le navigateur dans ce lot (navigation, chargement, liste et formulaire vérifiés).
- Pas de test d'impression/téléchargement PDF de facture, ni de livraison SMTP par un fournisseur réel.
- Pas de reconstruction PostgreSQL complète après les corrections de ce lot; aucune migration n'était requise ou exécutée.
- Pas de validation sur 8080 ou `maison_aurel`; leur interdiction a été respectée.
- La machine a aussi un service Python externe sur 5000. L'affirmation « un seul port applicatif écoute sur toute la machine » est donc fausse au relevé, et ce processus n'a pas été arrêté.
- La matrice statique n'est pas une preuve d'absence exhaustive d'orphelins; les éléments non justifiés ci-dessus restent une limite au statut « terminé ».

## 10. Sorties réelles résumées

```text
HTTP GET /: 200
HTTP GET /api/configuration: 200
HTTP POST /api/auth/connexion: 200 role=admin
HTTP POST /api/auth/connexion: 200 role=client
HTTP GET /api/stats/occupation: 200 rows=4
HTTP GET /api/stats/services: 200 rows=8
HTTP POST /api/reservations/12/annuler early: 200 remboursements_crees=1 statut=a_traiter
HTTP POST /api/reservations/13/annuler late: 200 remboursements_crees=0 statut=aucun
F11_API_SQL_COMPARISON=PASS
Playwright workspace-navigation.spec.cjs: 10 passed
Maven package: 33 tests, 0 failures, 0 errors, 0 skipped
```

Le journal de progression détaillé est dans `docs/audit/PROGRESS.md`; les compteurs et les listes statiques sont dans `docs/audit/Matrice_coherence_front_back_db.md` et `.csv`.
