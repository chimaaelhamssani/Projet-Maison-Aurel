param([Parameter(Mandatory=$true)][string]$AccessKey)
$h = @{ Authorization = "Client-ID $AccessKey" }
$dst = Join-Path $PSScriptRoot "public\images"
$tmp = Join-Path $env:TEMP "aurel-exp"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$items = @( @("exp1","chef cooking restaurant kitchen",1), @("exp2","cocktail bar drinks",1) )
foreach ($it in $items) {
  $q = [uri]::EscapeDataString($it[1])
  try {
    $r = Invoke-RestMethod -Uri "https://api.unsplash.com/search/photos?query=$q&per_page=10&orientation=landscape" -Headers $h
    $i = $it[2] - 1
    if ($r.results.Count -gt $i) {
      $p = $r.results[$i]
      Invoke-RestMethod -Uri $p.links.download_location -Headers $h | Out-Null
      $file = Join-Path $tmp ($it[0] + ".jpg")
      Invoke-WebRequest -Uri $p.urls.regular -OutFile $file
      Copy-Item $file (Join-Path $dst ($it[0] + ".jpg")) -Force
      Write-Host ("OK  " + $it[0])
    } else { Write-Host ("RIEN trouve pour " + $it[0]) }
  } catch { Write-Host ("ERREUR " + $it[0] + " : " + $_.Exception.Message) }
}
Write-Host "Termine. Recharge le site avec Ctrl+F5."
