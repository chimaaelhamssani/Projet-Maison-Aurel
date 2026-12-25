param([string]$AccessKey)
# Remplace les photos de la page Restaurant & Bars.
if (-not $AccessKey) { $AccessKey = Read-Host "Entrez votre Access Key Unsplash" }
if (-not $AccessKey) { Write-Host "Aucune cle. Arret."; exit 1 }
$h = @{ Authorization = "Client-ID $($AccessKey.Trim())" }
$dst = Join-Path $PSScriptRoot "public\images"
$old = Join-Path $PSScriptRoot ("images-avant\restaurant-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
New-Item -ItemType Directory -Force -Path $dst, $old | Out-Null
$items = @(
 @("menu-nouvelan","new year dinner table candles"),
 @("menu-carte","fine dining plate"),
 @("menu-salon","champagne glasses"),
 @("menu-petitdej","croissant coffee breakfast table"),
 @("menu-brunch","brunch spread"),
 @("menu-cocktails","cocktails on bar"),
 @("restaurant","elegant restaurant interior evening"),
 @("salon","hotel lounge interior"),
 @("rooftop","rooftop bar paris"),
 @("patisserie","french pastry display"),
 @("chef","chef plating dish"),
 @("exp1","gourmet restaurant")
)
$used = @()
foreach ($it in $items) {
  $name, $query = $it
  try {
    $q = [uri]::EscapeDataString($query)
    $r = Invoke-RestMethod -Uri "https://api.unsplash.com/search/photos?query=$q&per_page=20&orientation=landscape" -Headers $h
    $p = $r.results | Where-Object { $used -notcontains $_.id } | Get-Random
    if (-not $p) { Write-Host "RIEN TROUVE $name"; continue }
    Invoke-RestMethod -Uri $p.links.download_location -Headers $h | Out-Null
    $file = Join-Path $dst "$name.jpg"
    if (Test-Path $file) { Copy-Item $file $old }
    Invoke-WebRequest -UseBasicParsing -Uri $p.urls.regular -OutFile $file
    Add-Content (Join-Path $PSScriptRoot "CREDITS-PHOTOS.txt") "$name.jpg : $($p.user.name) - $($p.links.html)"
    $used += $p.id
    Write-Host "OK $name"
  } catch {
    Write-Host "ERREUR $name : $($_.Exception.Message)"
    if ("$($_.Exception.Message)" -match "401|403|429") { Write-Host "Cle refusee ou limite atteinte : reessayez dans une heure."; break }
  }
}
Write-Host "Termine. Rechargez la page avec Ctrl+F5."
