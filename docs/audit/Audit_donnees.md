# Audit des données — MAISON AUREL

Base de validation : `maison_aurel_v6_validation_20261220_134100_7c4a`
Port : `8083` uniquement. Jamais `8080`, jamais `maison_aurel`.

## Constat initial (étape 1)

| Domaine | Constat | Couche | Nombre |
|---------|---------|--------|--------|
| `categorie_chambre.image_url` | Toutes vides (10/10) | Base | 10 |
| `chambre.image_url` | Toutes vides (24/24) | Base | 24 |
| `service.image_url` | Toutes vides (15/15) | Base | 15 |
| `forfait.image_url` | Toutes vides (6/6) | Base | 6 |
| `offre.image_url` | Toutes vides (10/10) | Base | 10 |
| `categorie_chambre.libelle` | 5 noms `[DÉMO]` | Base | 5 |
| `service.libelle` | 7 noms `Démo —` | Base | 7 |
| `forfait.libelle` | 4 noms `Démo —` | Base | 4 |
| `offre.titre` | 7 noms `DEMO_*` | Base | 7 |
| `planning_shift.poste` | 2 lignes `Validation QA` | Base | 2 |
| `faq.reponse` | Placeholders `{{...}}` non substitués | Base | 2 |
| `hotel.hero_video_url` / `hero_poster_url` | Colonnes absentes | Base | 0 |
| Total `image_url` vides | 65 | Base | 65 |

## Corrections appliquées (migration `db/10_contenu.sql`)

| Id | Constat | Couche | Correction | Test avant/après |
|----|---------|--------|------------|------------------|
| I01 | `categorie_chambre.image_url` vides | Base | 10 URLs Unsplash vérifiées HTTP 200, stockées en `image_url` | 0/10 → 10/10 |
| I02 | `chambre.image_url` vides | Base | Héritage de l'image de la catégorie parente (jointure) | 0/24 → 24/24 |
| I03 | `service.image_url` vides | Base | 15 URLs Unsplash vérifiées HTTP 200 | 0/15 → 15/15 |
| I04 | `forfait.image_url` vides | Base | 6 URLs Unsplash vérifiées HTTP 200 | 0/6 → 6/6 |
| I05 | `offre.image_url` vides | Base | 10 URLs Unsplash vérifiées HTTP 200 | 0/10 → 10/10 |
| T01 | 5 noms `[DÉMO]` | Base | Remplacés par noms définitifs (Chambre Executive, Premium, avec Balcon, avec Terrasse, Suite Prestige) | 5 → 0 |
| T02 | 7 noms `Démo —` (services) | Base | Remplacés par noms définitifs | 7 → 0 |
| T03 | 4 noms `Démo —` (forfaits) | Base | Remplacés par noms définitifs | 4 → 0 |
| T04 | 7 noms `DEMO_*` (offres) | Base | Remplacés par titres définitifs | 7 → 0 |
| T05 | `planning_shift` `Validation QA` | Base | Remplacé par `Réception` et `Blanchisserie` | 2 → 0 |
| T06 | FAQ `{{...}}` placeholders | Base | Substitués par réponses réelles (heure arrivée 15:00, acompte 30 %) | 2 → 0 |
| V01 | Colonnes hero video absentes | Base | Ajout `hero_video_url`, `hero_poster_url` sur `hotel` | 0 → 2 colonnes |
| V02 | Valeurs hero video nulles | Base | Renseignées `/media/hero.mp4` et `/media/hero-poster.jpg` | 0 → 2 |

## Fichiers ajoutés/modifiés

- `db/10_contenu.sql` — migration idempotente (images, textes, héro vidéo)
- `application/public/media/hero.mp4` — vidéo hero (Pexels, Louvre façade, 13 s, 16:9, Florian Delée 2)
- `application/public/media/hero-poster.jpg` — affiche de repli (copie de `images/hero-home.jpg`)
- `application/public/js/app.js` — src/poster du hero vidéo depuis `/api/configuration`, repli sur affiche en cas d'erreur, pas d'erreur console si fichier manquant
- `application/public/style.css` — animation Ken Burns (`slow`, 14 s), voile sombre, désactivée si `prefers-reduced-motion`
- `application/public/index.html` — `<video autoplay muted loop playsinline preload="metadata" poster="/media/hero-poster.jpg">` + overlay
- `docs/CREDITS_IMAGES.md` — crédits Unsplash (auteurs, URLs pages) et Pexels (vidéo hero)

## Contrôle de cohérence (script de contrôle)

Le script suivant peut être relancé sur la base de validation pour confirmer l'absence de défaut résiduel :

```sql
-- 1. Toutes les image_url renseignées
SELECT 'categorie_chambre' AS t, COUNT(*) AS tot, COUNT(image_url) AS renseignees FROM categorie_chambre
UNION ALL SELECT 'chambre', COUNT(*), COUNT(image_url) FROM chambre
UNION ALL SELECT 'service', COUNT(*), COUNT(image_url) FROM service
UNION ALL SELECT 'forfait', COUNT(*), COUNT(image_url) FROM forfait
UNION ALL SELECT 'offre', COUNT(*), COUNT(image_url) FROM offre;

-- 2. Aucun nom [DÉMO] / Démo — / DEMO_* / Validation QA
SELECT 'demo_categorie' AS t, COUNT(*) FROM categorie_chambre WHERE libelle LIKE '%[DÉMO]%' OR libelle LIKE '%Démo —%' OR libelle LIKE '%DEMO_%'
UNION ALL SELECT 'demo_service', COUNT(*) FROM service WHERE libelle LIKE '%Démo —%'
UNION ALL SELECT 'demo_forfait', COUNT(*) FROM forfait WHERE libelle LIKE '%Démo —%'
UNION ALL SELECT 'demo_offre', COUNT(*) FROM offre WHERE titre LIKE '%DEMO_%' OR titre LIKE '%Démo —%'
UNION ALL SELECT 'qa_shift', COUNT(*) FROM planning_shift WHERE poste ILIKE '%Validation QA%';

-- 3. FAQ sans placeholder
SELECT 'faq_placeholder', COUNT(*) FROM faq WHERE reponse LIKE '%{{%';

-- 4. Configuration hero vidéo
SELECT hero_video_url, hero_poster_url FROM hotel WHERE id_hotel = 1;
```

Résultat attendu : `image_url` = nombre de lignes pour toutes les tables ; 0 pour tous les compteurs de placeholders ; hero vidéo renseigné.

## Preuves d'exécution

- `db/10_contenu.sql` appliqué avec `psql -v ON_ERROR_STOP=1` sur `maison_aurel_v6_validation_20261220_134100_7c4a` : `exit_code=0`
- `mvn -o test` : 40 tests, 0 échec, 0 erreur
- Playwright `public-pages.spec.cjs` : 12 réussis, 1 ignoré (admin credentials), 3 skipped (OTP credentials) — 0 échec
- `GET /api/configuration` = 200, `GET /media/hero.mp4` = 200 (type MIME `video/mp4`)

## Limites connues

- Les 24 chambres héritent de l'image de leur catégorie ; aucune image individuelle par chambre n'a été ajoutée (volonté de cohérence catégorie → chambre).
- Le test admin (`MAISON_AUREL_ADMIN_EMAIL`/`PASSWORD`) n'est pas exécuté car les crédentials ne sont pas définis pour cette copie de validation.
- Le parcours client connecté (réservation, paiement, blanchisserie) nécessite `E2E_OTP_CODE` et des comptes client actifs ; non couvert ici.
