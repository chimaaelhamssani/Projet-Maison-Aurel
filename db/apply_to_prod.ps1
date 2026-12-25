param([switch]$ConfirmApply)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not $ConfirmApply) {
    throw "Application de production bloquee. Relancez avec -ConfirmApply uniquement apres approbation explicite."
}

$project = "C:\Users\USER\Downloads\MAISON_AUREL"
$pgDump = "C:\Program Files\PostgreSQL\19\bin\pg_dump.exe"
$psql = "C:\Program Files\PostgreSQL\19\bin\psql.exe"
$maven = "C:\Users\USER\.m2\wrapper\dists\apache-maven-3.10.1\0533dd77e4cdfed563aa13aebe806065f2920a12f2ab9be1d5ecae2042eae982\bin\mvn.cmd"
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$backupDir = Join-Path $project "backups"
$backup = Join-Path $backupDir "maison_aurel_before_apply_${stamp}.dump"
New-Item -ItemType Directory -Force $backupDir | Out-Null

& $pgDump -h localhost -U postgres -Fc -f $backup maison_aurel
if ($LASTEXITCODE -ne 0) { throw "Sauvegarde echouee." }

& $psql -h localhost -U postgres -d maison_aurel -v ON_ERROR_STOP=1 -f (Join-Path $project "db\04_complements.sql")
if ($LASTEXITCODE -ne 0) { throw "Migration echouee; restaurer $backup avec pg_restore." }

& $psql -h localhost -U postgres -d maison_aurel -v ON_ERROR_STOP=1 -f (Join-Path $project "db\05_content_images.sql")
if ($LASTEXITCODE -ne 0) { throw "Migration 05 echouee; restaurer $backup avec pg_restore." }

& $psql -h localhost -U postgres -d maison_aurel -v ON_ERROR_STOP=1 -f (Join-Path $project "db\07_paiement_simule.sql")
if ($LASTEXITCODE -ne 0) { throw "Migration 07 echouee; restaurer $backup avec pg_restore." }

& $psql -h localhost -U postgres -d maison_aurel -v ON_ERROR_STOP=1 -f (Join-Path $project "db\08_remove_orphan_parametre.sql")
if ($LASTEXITCODE -ne 0) { throw "Migration 08 echouee (table parametre non vide ou dependance); restaurer $backup avec pg_restore." }

Set-Location (Join-Path $project "backend")
& $maven package
if ($LASTEXITCODE -ne 0) { throw "Build/tests echoues; restaurer $backup si necessaire." }

Write-Output "Sauvegarde: $backup"
Write-Output "Retour arriere: pg_restore --clean --if-exists --no-owner --dbname=maison_aurel `"$backup`""
Write-Output "ATTENTION: ce script n'a pas ete execute par l'audit; une approbation explicite reste obligatoire."
