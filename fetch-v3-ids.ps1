$envFile = Get-Content "application\.env" -Raw
if ($envFile -match 'UNSPLASH_ACCESS_KEY=(.*)') { $key = $matches[1].Trim() } else { throw "Clé Unsplash introuvable" }
$auth = "Authorization: Client-ID $key"
$script:sql = New-Object System.Collections.ArrayList

$placements = @(
  @{ section="Hero"; file="hero.jpg"; query="marais paris street" },
  @{ section="Offre Noël"; file="offer-noel.jpg"; query="hot chocolate winter" },
  @{ section="Offre Renaissance"; file="offer-renaissance.jpg"; query="spa massage candles" },
  @{ section="Offre Potager"; file="offer-potager.jpg"; query="hotel breakfast" },
  @{ section="Chambre Classique"; file="room-classique.jpg"; query="minimalist hotel bedroom" },
  @{ section="Chambre Deluxe"; file="room-deluxe.jpg"; query="parisian hotel room" },
  @{ section="Chambre Supérieure"; file="room-superieure.jpg"; query="hotel bedroom armchair window" },
  @{ section="Suite Junior"; file="suite-junior.jpg"; query="haussmann apartment interior" },
  @{ section="Suite Aurel"; file="suite-aurel.jpg"; query="paris rooftops window" },
  @{ section="Restaurant"; file="rest-kitchen.jpg"; query="chef cooking" },
  @{ section="Restaurant"; file="rest-veg.jpg"; query="seasonal vegetables" },
  @{ section="Restaurant"; file="rest-cocktail.jpg"; query="craft cocktail" },
  @{ section="Restaurant"; file="rest-pastry.jpg"; query="croissants" },
  @{ section="Spa"; file="spa-pool.jpg"; query="indoor pool spa" },
  @{ section="Spa"; file="spa-hammam.jpg"; query="hammam steam" },
  @{ section="Rooftop"; file="rooftop-sunset.jpg"; query="paris rooftops sunset" },
  @{ section="Rooftop"; file="rooftop-garden.jpg"; query="rooftop vegetable garden" }
)

foreach ($p in $placements) {
  $searchUrl = "https://api.unsplash.com/search/photos?query=" + [Uri]::EscapeDataString($p.query) + "&orientation=landscape&per_page=1&client_id=$key"
  $json = & curl.exe -s -H $auth "$searchUrl"
  if ($LASTEXITCODE -ne 0) { Write-Host "ERR search $($p.query)"; continue }
  $res = $json | ConvertFrom-Json
  if (-not $res.results -or $res.results.Count -eq 0) { Write-Warning "No results for $($p.query)"; continue }
  $photo = $res.results[0]
  $photoId = $photo.id
  $photoPage = $photo.links.html
  [void]$script:sql.Add("INSERT INTO images_used(image_id, source_url, section) VALUES ('$photoId', '$photoPage', '$($p.section)') ON CONFLICT (image_id) DO NOTHING;")
  Write-Host "OK $($p.file) : $photoId - $($p.section)"
  Start-Sleep -Milliseconds 400
}

$script:sql | Out-File "v3-images-sql.txt" -Encoding UTF8
Write-Host "=== $($script:sql.Count) inserts generés dans v3-images-sql.txt ==="
