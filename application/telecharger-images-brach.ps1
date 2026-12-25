param([string]$AccessKey)
# =====================================================================
#  MAISON AUREL - Telechargement des photos (Unsplash) pour les pages
#  Chambres, Spa, Restaurant, Experiences et Evenements.
#  Lancement :  .\telecharger-images-brach.ps1
#  La cle d'acces (Access Key) Unsplash vous est demandee si elle n'est pas fournie.
# =====================================================================
$ErrorActionPreference = "Continue"
if ([string]::IsNullOrWhiteSpace($AccessKey)) {
  $AccessKey = Read-Host "Entrez votre Access Key Unsplash"
}
if ([string]::IsNullOrWhiteSpace($AccessKey)) { Write-Host "Aucune cle saisie. Arret."; exit 1 }
$AccessKey = $AccessKey.Trim()

$h = @{ Authorization = "Client-ID $AccessKey" }
$dst = Join-Path $PSScriptRoot "public\images"
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$marker = Join-Path $dst ".unsplash-ok.txt"
$done = @(); if (Test-Path $marker) { $done = Get-Content $marker }

# nom du fichier, recherche Unsplash, numero du resultat
$items = @(
 @("chambres-intro","luxury hotel bedroom paris",1), @("suites-intro","hotel suite terrace paris",1),
 @("spa-club1","indoor swimming pool hotel",2), @("spa-club2","spa relaxation hotel",1), @("spa-club3","sauna hammam spa",1),
 @("spa-soins1","spa massage treatment room",1), @("spa-soins2","facial treatment spa",1),
 @("patisserie","pastry chocolate dessert",1), @("chef","chef portrait kitchen",1),
 @("menu-nouvelan","festive dinner table",1), @("menu-carte","restaurant dish gourmet",1), @("menu-salon","champagne glasses bar",1),
 @("menu-petitdej","hotel breakfast croissant",1), @("menu-brunch","brunch table",1), @("menu-cocktails","cocktail bar",2),
 @("exp-renaissance","spa wellness candles",1), @("exp-famille","family hotel pool",1), @("exp-sens","gourmet dinner wine",1), @("exp-duo","couple champagne hotel room",1),
 @("evt1","hotel suite living room terrace",1), @("evt2","rooftop terrace paris",2), @("evt3","restaurant private dining",1),
 @("evt4","hotel spa pool relax",2), @("evt5","hotel lounge bar evening",1), @("evt6","pastry workshop",1)
)

$ok = 0
foreach ($it in $items) {
  $name = $it[0]
  if ($done -contains $name) { Write-Host "DEJA FAIT  $name"; continue }
  $q = [uri]::EscapeDataString($it[1])
  try {
    $r = Invoke-RestMethod -Uri "https://api.unsplash.com/search/photos?query=$q&per_page=10&orientation=landscape" -Headers $h
    $i = $it[2] - 1
    if ($r.results.Count -gt $i) {
      $p = $r.results[$i]
      Invoke-RestMethod -Uri $p.links.download_location -Headers $h | Out-Null
      Invoke-WebRequest -Uri $p.urls.regular -OutFile (Join-Path $dst ($name + ".jpg"))
      Add-Content -Path $marker -Value $name
      $ok++
      Write-Host "OK         $name"
    } else { Write-Host "RIEN TROUVE  $name" }
  } catch {
    $msg = $_.Exception.Message
    Write-Host "ERREUR     $name : $msg"
    if ($msg -match "403|429") {
      Write-Host ""
      Write-Host "Limite Unsplash atteinte (50 requetes par heure en mode demo)."
      Write-Host "Attendez environ une heure puis relancez le script : il reprend la ou il s'est arrete."
      break
    }
    if ($msg -match "401") { Write-Host "Cle invalide : verifiez votre Access Key."; break }
  }
}
Write-Host ""
Write-Host "Termine : $ok nouvelle(s) photo(s). Rechargez le site avec Ctrl+F5."
Write-Host "Pour tout retelecharger, supprimez le fichier public\images\.unsplash-ok.txt"
