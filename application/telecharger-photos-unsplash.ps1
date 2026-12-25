param([Parameter(Mandatory=$true)][string]$AccessKey)
$h = @{ Authorization = "Client-ID $AccessKey" }
$items = @(
 @("hero","luxury hotel facade",1), @("salon","hotel salon interior design",1),
 @("room1","hotel bedroom",1), @("room2","hotel bedroom",2), @("room3","hotel bedroom",3),
 @("room4","hotel suite",1), @("room5","hotel suite",2),
 @("bath","hotel bathroom marble",1), @("terrace","hotel terrace",1),
 @("restaurant","restaurant interior open kitchen",1), @("bar","hotel bar",1),
 @("spa","hotel spa pool",1), @("pool","indoor pool",1),
 @("rooftop","rooftop terrace",1), @("garden","vegetable garden",1),
 @("laundry","folded towels",1)
)
$tmp = Join-Path $PSScriptRoot "public\images_new"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
foreach ($it in $items) {
  $q = [uri]::EscapeDataString($it[1])
  try {
    $r = Invoke-RestMethod -Uri "https://api.unsplash.com/search/photos?query=$q&per_page=10&orientation=landscape" -Headers $h
    $i = $it[2] - 1
    if ($r.results.Count -gt $i) {
      $p = $r.results[$i]
      Invoke-RestMethod -Uri $p.links.download_location -Headers $h | Out-Null
      Invoke-WebRequest -Uri $p.urls.regular -OutFile (Join-Path $tmp "$($it[0]).jpg")
      Write-Host "OK  $($it[0])"
    } else { Write-Host "RIEN trouve pour $($it[0])" }
  } catch { Write-Host "ERREUR $($it[0]) : $($_.Exception.Message)" }
}
Write-Host "Termine. Les photos sont dans public\images_new"
