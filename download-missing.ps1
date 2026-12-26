$ErrorActionPreference = "Continue"
$envFile = Get-Content "application\.env" -Raw
$key = ([regex]::Match($envFile,'UNSPLASH_ACCESS_KEY=(.*)').Groups[1].Value).Trim()
$outDir = "application\public\images\v3"
$authHdr = @{ "Authorization" = "Client-ID $key" }

$placements = @(
  @{ section="Experiences"; file="exp-chef.jpg"; query="fresh herbs kitchen"; w=900; q=40 },
  @{ section="Guide Marais"; file="guide-marais.jpg"; query="place des vosges paris"; w=900; q=40 },
  @{ section="Guide Montmartre"; file="guide-montmartre.jpg"; query="montmartre"; w=900; q=40 },
  @{ section="Guide Saint-Germain"; file="guide-saintgermain.jpg"; query="saint-germain-des-pres cafe"; w=900; q=40 },
  @{ section="Guide Quais de Seine"; file="guide-quais.jpg"; query="bouquinistes paris"; w=900; q=40 }
)

$sql = New-Object System.Collections.ArrayList
foreach ($p in $placements) {
  $searchUrl = "https://api.unsplash.com/search/photos?query=" + [Uri]::EscapeDataString($p.query) + "&orientation=landscape&per_page=3&client_id=$key"
  $r = & curl.exe -s "$searchUrl"
  if (-not $r) { Write-Host "ERR search $($p.query)"; continue }
  $res = $r | ConvertFrom-Json
  if (-not $res.results -or $res.results.Count -eq 0) { Write-Warning "No results for $($p.query)"; continue }
  $photo = $res.results[0]
  $photoId = $photo.id; $photog = $photo.user.name; $page = $photo.links.html; $raw = $photo.urls.raw
  & curl.exe -s -o $null -H $authHdr "$($photo.links.download_location)" | Out-Null
  $imgUrl = $raw + "?w=$($p.w)&q=$($p.q)&fm=jpg"
  $dest = Join-Path $outDir $p.file
  & curl.exe -s -L -H $authHdr "$imgUrl" -o "$dest" | Out-Null
  if (-not (Test-Path $dest)) { Write-Host "ERR download $($p.file)"; continue }
  $kb = [math]::Round(((Get-Item $dest).Length)/1KB,1)
  [void]$sql.Add("INSERT INTO images_used(image_id, source_url, section) VALUES ('$photoId', '$page', '$($p.section)') ON CONFLICT (image_id) DO NOTHING;")
  Write-Host "OK $($p.file) : $kb KB - $photog - ID=$photoId"
  Start-Sleep -Milliseconds 600
}
$sql | Out-File "v3-images-sql-extra.txt" -Encoding UTF8
Write-Host "SQL commands saved to v3-images-sql-extra.txt"

