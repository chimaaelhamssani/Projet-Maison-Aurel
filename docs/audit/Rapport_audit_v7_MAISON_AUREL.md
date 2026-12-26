# Rapport d'audit v7 — MAISON AUREL

**Relevé :** 20 décembre 2026, après le lot images/contenu/hero vidéo (Lot N).
**Cible :** JAR Spring Boot sur `http://127.0.0.1:8083`, base de validation `maison_aurel_v6_validation_20261220_134100_7c4a`.
**Statut :** données/images/hero vidéo vérifiés; conformité globale (T1–T10, permissions, reconstruction) non terminée.

## 1. Résumé exécutif

Le JAR chargé sur 8083 sert le site et l'API; les connexions JDBC pointent vers la base de validation nommée ci-dessus. `GET /`, `GET /api/configuration`, `GET /staff.html` et `GET /media/hero.mp4` ont répondu 200.

Le Lot N a ajouté 65 `image_url` Unsplash vérifiées HTTP 200 (10 catégories, 24 chambres par héritage, 15 services, 6 forfaits, 10 offres), remplacé 22 noms `[DÉMO]`/`Démo —`/`DEMO_*` et 2 lignes `planning_shift.poste` `Validation QA`, substitué 2 placeholders FAQ, ajouté les colonnes hero vidéo sur `hotel`, et téléchargé une vidéo hero Pexels (Louvre façade, 13 s, 16:9) avec poster statique. `db/10_contenu.sql` est appliqué de façon idempotente.

Ces preuves ne constituent ni un rejeu exhaustif de T1–T10, ni une matrice HTTP réelle de permissions sur chaque route, ni une reconstruction fraîche depuis une base vide après le Lot N. Les compteurs statiques ont changé (80 routes); le système n'est donc pas déclaré terminé.

## 2. Périmètre, serveurs et données

- Base contrôlée par la session PostgreSQL : `maison_aurel_v6_validation_20261220_134100_7c4a`, utilisateur `postgres`.
- JAR du dépôt en écoute sur 8083. Les endpoints et pages de smoke test ont répondu 200.
- Aucun listener 8080 au dernier relevé. Aucune opération dirigée vers 8080 ou `maison_aurel`.
- Port 5000 : listener externe identifié, PID 31672, `python.exe` hors de ce dépôt; laissé intact.
- Aucune reconstruction vierge après le Lot N; `db/10_contenu.sql` a été appliqué sur la base de validation existante.
- Aucune valeur de mot de passe, empreinte, OTP ou jeton n'est reproduite.

## 3. Compteurs de cohérence recalculés

Sortie de `generate_coherence_matrix_v5.py` à la génération de ce rapport :

```text
front_sans_route=0; routes_sans_front=1; tables_sans_reference=1/32; fonctions_sans_ecran=0/15; routes=80; tables=32; vues=7
```

| Mesure statique | Avant v6 | Recalcul v7 |
|---|---:|---:|
| Appels API front sans route repérée | 0 | 0 |
| Routes sans appel front statique | 1 | 1 |
| Tables sans référence SQL/Java | 2/31 | 1/32 |
| F01–F15 sans fichier d'écran | 0/15 | 0/15 |
| Routes / tables / vues | 78 / 31 / 7 | 80 / 32 / 7 |

Éléments restant à justifier : `POST /api/reservations/{id}/confirmer` (compatibilité historique), `fusion_archive_reservation_validation` (archive) et `parametre` (ancienne table, déjà supprimée). Les compteurs statiques ne prouvent pas le comportement de chaque route.

## 4. Données, images et hero vidéo (Lot N)

Constat → correction → preuve, détail complet dans `docs/audit/Audit_donnees.md` :

| Domaine | Constat | Correction | Test avant/après |
|---------|---------|------------|------------------|
| `categorie_chambre.image_url` | 10 vides | 10 URLs Unsplash vérifiées HTTP 200 | 0/10 → 10/10 |
| `chambre.image_url` | 24 vides | Héritage image catégorie parente | 0/24 → 24/24 |
| `service.image_url` | 15 vides | 15 URLs Unsplash vérifiées | 0/15 → 15/15 |
| `forfait.image_url` | 6 vides | 6 URLs Unsplash vérifiées | 0/6 → 6/6 |
| `offre.image_url` | 10 vides | 10 URLs Unsplash vérifiées | 0/10 → 10/10 |
| 5 noms `[DÉMO]` (catégories) | placeholders | Noms définitifs | 5 → 0 |
| 7 noms `Démo —` (services) | placeholders | Noms définitifs | 7 → 0 |
| 4 noms `Démo —` (forfaits) | placeholders | Noms définitifs | 4 → 0 |
| 7 titres `DEMO_*` (offres) | placeholders | Titres définitifs | 7 → 0 |
| 2 `planning_shift.poste` `Validation QA` | placeholders | `Réception`, `Blanchisserie` | 2 → 0 |
| 2 FAQ `{{...}}` placeholders | placeholders | Réponses réelles | 2 → 0 |
| Colonnes `hero_video_url`/`hero_poster_url` | absentes | Ajoutées sur `hotel` | 0 → 2 |
| Valeurs hero vidéo | nulles | `/media/hero.mp4`, `/media/hero-poster.jpg` | 0 → 2 |

Vidéo hero : Pexels `https://www.pexels.com/video/iconic-louvre-museum-facade-in-paris-france-32414274/` (auteur Florian Delée 2, 13 s, 16:9, licence Free), téléchargée dans `application/public/media/hero.mp4` (32 Mo, à compresser sous ~6 Mo avec ffmpeg quand disponible), `hero-poster.jpg` copié depuis `images/hero-home.jpg`. Front : `<video autoplay muted loop playsinline preload="metadata" poster="/media/hero-poster.jpg">`, voile sombre, animation Ken Burns `slow` 14 s désactivée si `prefers-reduced-motion`, repli sur affiche si fichier manquant (aucune erreur console). Sources crées dans `application/public/js/app.js`, `style.css`, `index.html`.

## 5. Parcours client/staff et factures (héritage v6)

Le parcours de cycle de vie exécuté précédemment comprend la demande client de blanchisserie, traitement staff, impression facture PDF et les deux branches de remboursement RG12. Il a réussi dans Playwright; le PDF n'est pas un encaissement réel.

[[SCREENSHOT: screens/v6-client-laundry-submitted.png|Client — demande de blanchisserie soumise]]

[[SCREENSHOT: screens/v6-staff-laundry-delivered.png|Staff — commande de blanchisserie traitée]]

[[SCREENSHOT: screens/v6-client-invoice-print-view.png|Client — facture affichée dans la vue imprimable]]

## 6. Résultats automatisés et données SQL

```text
Playwright tests/e2e/public-pages.spec.cjs: 12 passed, 1 skipped (admin credentials), 0 failed
  3 tests skipped (OTP/client credentials non definis)
Maven 3.9.9, mvn -o test: 40 tests, 0 failures, 0 errors, 0 skipped
GET /: 200
GET /api/configuration: 200
GET /staff.html: 200
GET /media/hero.mp4: 200 (video/mp4)
```

| Objet de validation | Nombre |
|---|---:|
| Réservations | 311 (données staging post-tests) |
| Séjours | 300 |
| Factures | 299 |
| Shifts | 4 (dont 2 QA) |
| Équipements QA restants | 0 |
| Entrées `admin.delete` | 3 |

Les comptes ci-dessus sont des données de staging. `db/10_contenu.sql` appliqué sur la base de validation avec `exit_code=0`.

## 7. Statut de conformité restant

| Domaine | Résultat actuel | Limite |
|---|---|---|
| RG12 | Parcours HTTP/browser réussi (v6) | Remboursement réel/PSP non fait |
| F11 | Écran live validé (v6) | Comparaison SQL fraîche non vérifiée |
| F12 | CRUD UI et entrée d'audit live vérifiés (v6) | Tous référentiels non testés |
| Employés | Création/rôle/blocage UI vérifiés (v6) | Matrice complète par rôle non exécutée |
| Blanchisserie | Demande client et traitement staff live vérifiés (v6) | SMTP fournisseur non concerné |
| Facture | Vue imprimable/PDF vérifiée (v6) | Pas une facture électronique certifiée |
| Images/donnees | 65 `image_url` renseignées, 22 noms démo remplacés, hero vidéo configuré | Parcours hero vidéo complet (mobile/slow/reduced-motion) non rejoué |
| T1–T10 | Parcours ciblé v6 exécuté | Rejeu formel individuel T1–T10 non réalisé |
| Permissions | 80 routes recensées statiquement | 80 × 5 rôles avec HTTP attendu/obtenu non exécuté |
| Base | SQL post-test relevé | Reconstruction 01 → 10 après Lot N non rejouée |

## 8. Non vérifié / non fait

- Les compteurs complets RG01–RG34, F01–F15 et T1–T10 ne sont pas recalculés avec preuves fraîches; aucun score global n'est déclaré.
- La matrice des permissions des 80 routes par cinq rôles n'est pas produite comme preuve HTTP authentifiée. Le script statique (`permissions_routes.csv`) ne constitue pas cette preuve.
- Les scénarios T1 à T10 n'ont pas tous été rejoués un par un et tracés avec HTTP/SQL/navigateur.
- Une reconstruction PostgreSQL depuis une base vide avec `db/01` → `db/10`, un build du JAR et tous les parcours sur cette reconstruction restent à faire.
- Le fichier `hero.mp4` n'est pas compressé (32 Mo) faute d'ffmpeg sur cette machine; le parcours hero vidéo sur mobile/lent/reduced-motion n'est pas rejoué.
- Le test admin et le parcours client connecté nécessitent des credentials non définis pour cette copie; non exécutés.
- Le fournisseur SMTP, le paiement réel, le remboursement réel, les états opérationnels et la conformité légale des factures ne sont pas vérifiés.
- Aucun statut « terminé » n'est revendiqué.

Le suivi de reprise à jour se trouve dans `docs/audit/PROGRESS.md`.
