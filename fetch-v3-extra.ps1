$envFile = Get-Content "application\.env" -Raw
if ($envFile -match 'UNSPLASH_ACCESS_KEY=(.*)') { $key = $matches[1].Trim() }
$auth = "Authorization: Client-ID $key"
$script:sql = New-Object System.Collections.ArrayList

$placements = @(
  @{ section="Expériences"; file="exp-chef.jpg"; query="chef herbs garden" },
  @{ section="Spa"; file="spa-pool.jpg"; query="indoor pool spa" },
  @{ section="Spa"; file="spa-hammam.jpg"; query="hammam steam" },
  @{ section="Rooftop"; file="rooftop-sunset.jpg"; query="paris rooftops sunset" },
  @{ section="Rooftop"; file="rooftop-garden.jpg"; query="rooftop vegetable garden" }
)

foreach ($p in $placements) {
  $searchUrl = "https://api.unsplash.com/search/photos?query=" + [Uri]::EscapeDataString($p.query) + "&orientation=landscape&per_page=1&client_id=$key"
  $json = & curl.exe -s -H $auth "$searchUrl"
  if ($LASTEXITCODE -ne 0) { Write-Host "ERR curl $($p.query)"; continue }
  if ($json -match "Rate") { Write-Host "RATE LIMITED $($p.query), attente 10s..."; Start-Sleep -Seconds 10; $json = & curl.exe -s -H $auth "$searchUrl" }
  $res = $json | ConvertFrom-Json
  if (-not $res.results -or $res.results.Count -eq 0) { Write-Warning "No results for $($p.query)"; continue }
  $photo = $res.results[0]
  $photoId = $photo.id
  $photoPage = $photo.links.html
  [void]$script:sql.Add("INSERT INTO images_used(image_id, source_url, section) VALUES ('$photoId', '$photoPage', '$($p.section)') ON CONFLICT (image_id) DO NOTHING;")
  Write-Host "OK $($p.file) : $photoId - $($p.section)"
  Start-Sleep -Seconds 3
}

$script:sql | Out-File "v3-images-sql-extra.txt" -Encoding UTF8
Write-Host "=== $($script:sql.Count) inserts generés ==="
