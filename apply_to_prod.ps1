param(
    [switch]$ConfirmApply
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not $ConfirmApply) {
    throw "Application production bloquee. Relancez avec -ConfirmApply uniquement apres sauvegarde approuvee."
}

$project = "C:\Users\USER\Downloads\MAISON_AUREL"
$backupDir = Join-Path $project "backups"
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$backup = Join-Path $backupDir "maison_aurel_before_apply_${timestamp}.dump"
$rollback = Join-Path $backupDir "maison_aurel_rollback_${timestamp}.sql"

New-Item -ItemType Directory -Force $backupDir | Out-Null

$pgDump = "C:\Program Files\PostgreSQL\19\bin\pg_dump.exe"
$psql = "C:\Program Files\PostgreSQL\19\bin\psql.exe"
$java = "C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot\bin\java.exe"
$maven = "C:\Users\USER\.m2\wrapper\dists\apache-maven-3.10.1\0533dd77e4cdfed563aa13aebe806065f2920a12f2ab9be1d5ecae2042eae982\bin\mvn.cmd"

& $pgDump "-h" "localhost" "-U" "postgres" "-Fc" "-f" $backup "maison_aurel"
if ($LASTEXITCODE -ne 0) { throw "Sauvegarde pg_dump echouee." }

& $psql "-h" "localhost" "-U" "postgres" "-d" "maison_aurel" "-v" "ON_ERROR_STOP=1" "-f" (Join-Path $project "db\04_complements.sql")
if ($LASTEXITCODE -ne 0) { throw "Migration 04 echouee. Restaurer avec pg_restore depuis $backup." }

# Migrations idempotentes 05 a 10 (images, hero video, contenu editorial)
$files = @("05_content_images.sql","06_seed_admin.sql","07_paiement_simule.sql","08_remove_orphan_parametre.sql","09_homepage_content.sql","10_contenu.sql")
foreach ($f in $files) {
    & $psql "-h" "localhost" "-U" "postgres" "-d" "maison_aurel" "-v" "ON_ERROR_STOP=1" "-f" (Join-Path $project "db\$f")
    if ($LASTEXITCODE -ne 0) { throw "Migration $f echouee. Restaurer avec pg_restore depuis $backup." }
}

Set-Location (Join-Path $project "backend")
& $maven "package" "-DskipTests"
if ($LASTEXITCODE -ne 0) { throw "Build JAR echoue. La base reste migree; sauvegarde disponible." }

@"
Production apply termine.
Sauvegarde: $backup
Retour arriere: pg_restore --clean --if-exists --no-owner --dbname=maison_aurel ""$backup""
"@ | Set-Content -LiteralPath $rollback -Encoding UTF8
