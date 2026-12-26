# Rapport d'audit v6 — MAISON AUREL

**Relevé :** 20 décembre 2026, après les essais Playwright et Maven de 14:16 UTC.  
**Cible :** JAR Spring Boot sur `http://127.0.0.1:8083`, base de validation `maison_aurel_v6_validation_20261220_134100_7c4a`.  
**Statut :** lot de parcours ciblés vérifié; conformité globale non terminée.

## 1. Résumé exécutif

Le JAR chargé sur 8083 sert le site et l'API; les connexions JDBC observées pointent vers la base de validation nommée ci-dessus. `GET /`, `GET /api/configuration` et `GET /staff.html` ont répondu 200. Le PID Java 5632 a démarré le 20 décembre 2026 à 14:03:11 UTC avec `java -jar target\maison-aurel-backend-1.0.jar`. Le JAR utilise une date interne reproductible de 1980; l'heure de démarrage du PID est le repère vérifié, et non l'horodatage interne de l'archive.

Les nouveaux tests live vérifient l'ajout d'un shift à une date libre, le CRUD d'un équipement de validation avec audit de suppression, l'administration d'employés, F11, les vues client/staff et l'accès aux factures, réclamations, planning et journal d'audit. Le parcours de cycle de vie v6 exécuté précédemment comprend la demande client de blanchisserie, traitement staff, impression facture PDF et les deux branches de remboursement RG12.

Ces preuves ne constituent ni un rejeu exhaustif de T1–T10, ni une matrice réelle de permissions sur chaque route. Les compteurs statiques comprennent encore des orphelins; le système n'est donc pas déclaré terminé.

## 2. Périmètre, serveurs et données

- Base contrôlée par la session PostgreSQL : `maison_aurel_v6_validation_20261220_134100_7c4a`, utilisateur de connexion `postgres`.
- JAR du dépôt en écoute sur 8083; PID 5632. Les endpoints et pages de smoke test ont répondu HTTP 200.
- Aucun listener 8080 au dernier relevé. Aucune opération n'a été dirigée vers 8080 ou la base `maison_aurel`.
- Port 5000 : listener externe identifié, PID 31672, `python.exe` (`C:\Users\USER\Desktop\app\venv\Scripts\python.exe app.py`), hors de ce dépôt; laissé intact. Aucun processus extérieur n'a été arrêté.
- Les mots de passe temporaires de tests ont été générés en mémoire; les empreintes des comptes de validation ont été rétablies à leur état antérieur aux essais. Aucune valeur de mot de passe, empreinte, OTP ou jeton n'est reproduite ici.
- Aucun script de migration n'a été lancé pendant ce lot; aucune reconstruction vierge n'a été exécutée.

## 3. Compteurs de cohérence recalculés

Sortie de `generate_coherence_matrix_v5.py` à la génération de ce rapport :

```text
front_sans_route=0; routes_sans_front=1; tables_sans_reference=2/31; fonctions_sans_ecran=0/15; routes=78; tables=31; vues=7
front_sans_route_20:
routes_sans_front_20:
- POST /api/reservations/{}/confirmer
tables_sans_reference_20:
- fusion_archive_reservation_validation
- parametre
fonctions_sans_ecran_20:
```

| Mesure statique | Avant v6 | Recalcul |
|---|---:|---:|
| Appels API front sans route repérée | 0 | 0 |
| Routes sans appel front statique | 1 | 1 |
| Tables sans référence SQL/Java | 2/31 | 2/31 |
| F01–F15 sans fichier d'écran associé | 0/15 | 0/15 |
| Routes / tables / vues | 77 / 31 / 7 | 78 / 31 / 7 |

Éléments restant à justifier ou traiter : `POST /api/reservations/{id}/confirmer` (compatibilité historique), `fusion_archive_reservation_validation` (archive), `parametre` (ancienne table). Les comptes ne couvrent que les motifs statiques reconnus par le script; un fichier présent ne prouve pas son comportement.

## 4. F12 — gestion de références et audit

Parcours navigateur admin réel sur 8083 : création d'un équipement d'essai, modification, suppression, puis vérification de l'entrée `admin.delete` dans le journal affiché. La suppression a répondu HTTP 200 et l'équipement n'était plus dans la liste. Une requête SQL post-test a observé **0 équipement QA résiduel** et **3 entrées `admin.delete`** au total. Le test ne supprime pas les références avec historique; celles-ci restent soumises aux protections de l'API.

[[SCREENSHOT: screens/v6-admin-reference-delete-audit.png|Administration — CRUD d'une référence, suppression et journal d'audit]]

## 5. F11 et planning

Le test live F11 ouvre le tableau de bord admin sur les données du backend et vérifie l'affichage du taux d'occupation, ADR, RevPAR et du chiffre d'affaires des services. Le jeu de valeurs API/SQL détaillé de l'audit précédent est conservé dans le rapport v5. La tentative de comparaison SQL fraîche pendant ce lot n'a pas abouti à une preuve valide; aucune nouvelle égalité API/SQL n'est revendiquée ici.

Le test navigateur crée un shift via le formulaire du planning et vérifie la réponse HTTP 200 puis la présence de la ligne affichée. Un premier rejeu a échoué car un shift du même employé occupait déjà l'heure choisie; le test a été corrigé pour choisir une date libre à partir des shifts retournés par l'API.

État SQL post-tests, sur la copie de validation uniquement : **4 shifts**, dont **2 shifts QA**; l'employé de test reste bloqué sous le rôle `housekeeping`.

[[SCREENSHOT: screens/v6-admin-shift-created.png|Planning admin — shift enregistré et affiché]]

## 6. Parcours client/staff et factures

Le parcours client/staff de cycle de vie exécuté en v6 a vérifié la réservation, le paiement simulé de l'acompte, check-in, demande de blanchisserie par le client, traitement jusqu'à `livree` par le staff, paiement du solde, check-out, vue imprimable de facture et les deux cas RG12. Il a réussi dans Playwright; le PDF téléchargé/généré ne représente pas un encaissement réel.

Le cas d'annulation au-delà du délai crée une demande de remboursement `a_traiter`; sous le délai, aucune demande n'est créée. Aucun PSP ni mouvement financier réel n'est raccordé.

[[SCREENSHOT: screens/v6-client-laundry-submitted.png|Client — demande de blanchisserie soumise]]

[[SCREENSHOT: screens/v6-staff-laundry-delivered.png|Staff — commande de blanchisserie traitée]]

[[SCREENSHOT: screens/v6-client-invoice-print-view.png|Client — facture affichée dans la vue imprimable]]

[[SCREENSHOT: screens/v6-client-cancellation-refund-48h.png|Annulation admissible — demande de remboursement en attente]]

[[SCREENSHOT: screens/v6-client-cancellation-no-refund-under-48h.png|Annulation sous le délai — aucun remboursement créé]]

## 7. Résultats automatisés et données SQL

```text
Playwright tests/e2e/workspace-navigation.spec.cjs: 13 passed, 0 failed
  5 tests de navigation/interaction avec API simulée
  8 tests live connectés à la base de validation
Maven 3.10.2, mvn -o test: 36 tests, 0 failures, 0 errors, 0 skipped
GET /: 200
GET /api/configuration: 200
GET /staff.html: 200
```

Une tentative de la suite avant correction du test de planning a reproduit la collision attendue; après sélection dynamique d'une date libre, les 13 tests ont passé. Les autres données mesurées après les tests live :

| Objet de validation | Nombre |
|---|---:|
| Réservations | 311 |
| Séjours | 300 |
| Factures | 299 |
| Shifts | 4 |
| Shifts créés par les essais QA | 2 |
| Équipements QA restants | 0 |
| Entrées `admin.delete` | 3 |

Les comptes et données ci-dessus sont des données de staging/de validation. Les 300 séjours incluent le seed de démonstration; ces volumes ne sont pas un résultat de reconstruction fraîche.

## 8. Statut de conformité restant

| Domaine | Résultat actuel | Limite |
|---|---|---|
| RG12 | Parcours HTTP/browser réussi pour les deux branches | Remboursement réel/PSP non fait |
| F11 | Écran live validé; valeur SQL/API précédente documentée | Comparaison SQL fraîche de ce lot non vérifiée |
| F12 | CRUD UI et entrée d'audit live vérifiés | Tous les référentiels et toutes leurs contraintes ne sont pas testés |
| Employés | Création, modification de rôle et blocage UI vérifiés | Matrice complète des droits par rôle non exécutée |
| Blanchisserie | Demande client et traitement staff live vérifiés | SMTP ou facturation fournisseur réelle non concernée |
| Facture | Vue imprimable/PDF de validation vérifiée | Le PDF n'est pas une facture électronique certifiée |
| T1–T10 | Parcours ciblé v6 exécuté | Rejeu formel individuel T1 à T10 non réalisé |
| Permissions | Routes statiquement recensées | 78 routes × 5 rôles avec HTTP attendu/obtenu non exécuté |
| Base | SQL de post-test relevé | Reconstruction complète 01 → dernier script non rejouée |

## 9. Non vérifié / non fait

- Les compteurs complets RG01–RG34, F01–F15 et T1–T10 ne sont pas recalculés avec preuves fraîches dans ce lot; aucun score global n'est déclaré.
- La matrice des permissions des 78 routes par cinq rôles n'est pas produite comme preuve HTTP. Le script historique à 72 routes ne constitue pas cette preuve.
- Les scénarios T1 à T10 n'ont pas tous été rejoués un par un et tracés avec HTTP/SQL/navigateur.
- Une reconstruction PostgreSQL depuis une base vide, les migrations 01 à la dernière, un build du JAR et tous les parcours sur cette reconstruction restent à faire.
- L'égalité API/SQL F11 est prouvée dans le rapport v5 pour son relevé, pas revalidée avec succès pendant ce lot.
- Le fournisseur SMTP, le paiement réel, le remboursement réel, les états opérationnels et la conformité légale des factures ne sont pas vérifiés.
- La matrice statique affiche encore une route sans écran/appel et deux tables sans référence; aucun statut « terminé » n'est revendiqué.

Le suivi de reprise à jour se trouve dans `docs/audit/PROGRESS.md`.
