# MAISON AUREL — Guide de lancement (Spring Boot + PostgreSQL)

## Architecture réellement utilisée

| Dossier | Rôle |
|---|---|
| `backend/` | API REST **Spring Boot 3.4.1** (Java 17/21, Maven, JdbcTemplate, JavaMail, BCrypt) |
| `db/` | Scripts **PostgreSQL 19** (`01_schema.sql` → `16_align_work_hotel.sql`) |
| `application/public/` | Interface web HTML/CSS/JS servie par `application/server.js` (Node); `/api` est relayé à Spring Boot |
| `tools/test_mail.py` | Diagnostic SMTP lisant `application/.env` (sans afficher les secrets) |
| `docs/` & `conception/` | Cahier des charges, dossier Merise et matrice de conformité |

> **Note importante :** la version Flask/SQLite mentionnée dans le PDF initial ne correspond pas à ce dépôt (`backend/` est en Spring Boot + PostgreSQL). Le cahier des charges mis à jour et la matrice de conformité reflètent l'architecture réelle.

## Base finale

La base finale de développement/validation est `maison_aurel_final_20261222_2141`.
Ne pas déduire la cible de la valeur par défaut de Spring Boot : pour chaque validation, fixer
explicitement `DB_NAME` au nom de la base staging prévue. Ne pas remplacer ni supprimer les bases existantes.

Le seed reproductible est `db/23_seed_final_project_data.sql`. Les fixtures Playwright sont
séparées dans `db/tests/24_live_validation_fixtures.sql` et ne sont pas incluses dans le seed final.

## Copie de travail isolée

La copie de validation utilisée pour les corrections est `maison_aurel_work_20261222_014511`.
Elle est distincte de la base active `maison_aurel`, qui ne doit jamais être modifiée.
Les migrations `db/14_migration_work_validation.sql`, `db/15_fix_reservation_nb_chambres_work.sql`,
`db/16_align_work_hotel.sql`, `db/17_align_work_category_capacity.sql`,
`db/18_fix_work_reservation_availability.sql`, `db/19_add_work_complements_views.sql`
`db/20_add_work_compatibility_views.sql`, `db/21_fix_work_chambres_disponibles.sql`
et `db/22_add_work_client_refund_trigger.sql` sont idempotentes
et doivent être rejouées uniquement sur cette copie.

## Démarrage rapide (base de validation isolée)

### 1. Prérequis
- Java 17 ou 21 (`java -version`)
- Maven (`mvn -version`)
- Node.js 20 ou plus (`node --version`), pour le frontal et le chargement de `application/.env`
- PostgreSQL 19 (`psql`, `createdb`)
- Python 3 (optionnel, uniquement pour `tools/test_mail.py`)

### 2. Créer et alimenter la base de validation
```powershell
$psql = "C:\Program Files\PostgreSQL\19\bin\psql.exe"
$createdb = "C:\Program Files\PostgreSQL\19\bin\createdb.exe"
$db = "maison_aurel_work_20261222_014511"

& $createdb -U postgres -E UTF8 $db
$env:MAISON_AUREL_ADMIN_PASSWORD = "VotreMotDePasseAdmin12!"
Get-ChildItem db\*.sql | Sort-Object Name | ForEach-Object {
  & $psql -U postgres -d $db -v ON_ERROR_STOP=1 -f $_.FullName
}
Remove-Item Env:MAISON_AUREL_ADMIN_PASSWORD
```

### 3. Configuration SMTP (`application/.env`)
Copier `application/.env.example` vers `application/.env` puis renseigner :
- `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_SENDER`,
  `SMTP_AUTH`, `SMTP_STARTTLS`, `SMTP_SSL`, `OTP_MODE=smtp`.
- `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` pour PostgreSQL.
- `MAISON_AUREL_ADMIN_PASSWORD` sert uniquement à l'exécution du script
  `db/06_seed_admin.sql`, jamais au frontend ni à l'archive.
- Ne jamais commiter `.env` ni publier ses identifiants.
- Spring Boot ne charge pas automatiquement ce fichier dotenv. Au lancement, charger
  `application/.env` dans le processus backend; ne pas afficher ses valeurs.
- Test SMTP réel : `python tools/test_mail.py votre.adresse@exemple.com`

### 4. Compiler et lancer Spring Boot

Depuis la racine du dépôt, cette commande charge les paramètres SMTP en mémoire et lance
explicitement le backend contre la base staging. Les valeurs du fichier `.env` ne sont pas
imprimées; le nom de base et le port sont forcés après son chargement.

```powershell
Push-Location backend
mvn -o package
Pop-Location
node -e "require('node:process').loadEnvFile('application/.env'); process.env.SERVER_PORT='8084'; process.env.DB_NAME='maison_aurel_stage_hotel_20261224_1418'; process.env.OTP_MODE='smtp'; const {spawn}=require('node:child_process'); const child=spawn('java',['-jar','backend/target/maison-aurel-backend-1.0.jar'],{stdio:'inherit'}); child.on('exit',code=>process.exit(code===null?1:code));"
```

Dans un second terminal, lancer le frontend :

```powershell
$env:PORT = "5001"
$env:API_BACKEND = "http://localhost:8084"
node application\server.js
```

Ouvrir `http://127.0.0.1:5001`. Le backend seul sert son index technique, pas les pages
présentes dans `application/public/`.

## Comptes de démonstration (LOCAL / VALIDATION UNIQUEMENT)

Créés/réinitialisés par `db/12_demo_accounts.sql`. **À supprimer ou changer impérativement avant toute mise en production.**

| Utilisateur | E-mail (`@maison-aurel.test`) | Mot de passe | Rôle DB | Page après connexion |
|---|---|---|---|---|
| Client | `demo.client@maison-aurel.test` | `Test1234!` | `client` | `account.html` |
| Agent de réservation | `demo.reservation@maison-aurel.test` | `Test1234!` | `reservation` | `staff.html` |
| Réceptionniste | `demo.reception@maison-aurel.test` | `Test1234!` | `reception` | `staff.html` |
| Housekeeping | `demo.housekeeping@maison-aurel.test` | `Test1234!` | `housekeeping` | `staff.html` |
| Blanchisserie | `demo.blanchisserie@maison-aurel.test` | `Test1234!` | `laundry` | `staff.html` |
| F&B / Spa | `demo.services@maison-aurel.test` | `Test1234!` | `fnb` | `staff.html` |
| Finance | `demo.finance@maison-aurel.test` | `Test1234!` | `finance` | `staff.html` |
| Direction | `demo.direction@maison-aurel.test` | `Test1234!` | `dg` | `staff.html` |
| Opérations | `demo.operations@maison-aurel.test` | `Test1234!` | `operations` | `staff.html` |
| Administrateur | `demo.admin@maison-aurel.test` | `Test1234!` | `admin` | `staff.html` |

## Tests automatisés
```powershell
cd backend
mvn -o test

cd ..\application
.\node_modules\.bin\playwright.cmd test tests/e2e/all-pages.spec.cjs --workers=1
.\node_modules\.bin\playwright.cmd test tests/e2e/public-pages.spec.cjs tests/e2e/workspace-navigation.spec.cjs --workers=1 --grep-invert "admin can open|live admin"
.\node_modules\.bin\playwright.cmd test tests/e2e/hero-tour.spec.cjs tests/e2e/hero-video.spec.cjs --workers=1
.\node_modules\.bin\playwright.cmd test tests/e2e/role-permissions-live.spec.cjs --workers=1
python ..\tools\check_api_routes.py
```

Résultats de référence vérifiés :
- Maven : 58 tests, 0 échec, 0 erreur.
- Playwright : 45 pages chargées sans erreur JavaScript, liens internes vérifiés,
  responsive mobile vérifié, hero 5/5 réussi.
- Parcours client complet : 1/1 réussi.
- Parcours administrateur live : 11 réussis, 2 ignorés.
- Matrice des permissions : 10 rôles vérifiés sur les endpoints sensibles.
- Suite globale : 41 réussis, 3 ignorés pour credentials externes.
- Vérificateur des routes : 65 routes Spring, 66 appels frontend, 0 appel absent.
- Reconstruction vierge PostgreSQL : 33 tables visibles, 11 vues, 24 triggers.
- Scénarios SQL : T1–T11 vérifiés sur la base vierge.
