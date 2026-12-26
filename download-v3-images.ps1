$ErrorActionPreference = "Continue"
$envFile = Get-Content "application\.env" -Raw
if ($envFile -match 'UNSPLASH_ACCESS_KEY=(.*)') { $key = $matches[1].Trim() } else { throw "مفتاح Unsplash غير موجود في .env" }

$outDir = Join-Path (Get-Location).Path "application\public\images\v3"
if (!(Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }

$auth = "Authorization: Client-ID $key"
$script:total = 0
$script:sql = New-Object System.Collections.ArrayList

function Save-OneImage {
  param($Section, $File, $Query, $W, $Q = 40)
  $searchUrl = "https://api.unsplash.com/search/photos?query=" + [Uri]::EscapeDataString($Query) + "&orientation=landscape&per_page=5&client_id=$key"
  $json = & curl.exe -s -H $auth "$searchUrl"
  if ($LASTEXITCODE -ne 0) { Write-Host "ERR search $Query (curl)"; return }
  $res = $json | ConvertFrom-Json
  if (-not $res.results -or $res.results.Count -eq 0) { Write-Warning "No results for $Query"; return }
  $photo = $res.results[0]

  $photoId = $photo.id
  $photographer = $photo.user.name
  $photoPage = $photo.links.html
  $raw = $photo.urls.raw

  # الامتثال: استدعاء links.download_location (GET) لكل صورة مستعملة
  & curl.exe -s -o $null -H $auth "$($photo.links.download_location)" | Out-Null

  $imgUrl = $raw + "?w=$W&q=$Q&fm=jpg"
  $dest = Join-Path $outDir $File
  & curl.exe -s -L -H $auth "$imgUrl" -o "$dest"
  if ($LASTEXITCODE -ne 0) { Write-Host "ERR تحميل $File"; return }
  if (-not (Test-Path $dest)) { Write-Host "ERR ملف غير منشأ $File"; return }
  $size = (Get-Item $dest).Length
  $kb = [math]::Round($size / 1KB, 1)
  $script:total += $size
  [void]$script:sql.Add("INSERT INTO images_used(image_id, source_url, section) VALUES ('$photoId', '$photoPage', '$Section') ON CONFLICT (image_id) DO NOTHING;")
  Write-Host "OK $File : $kb Ko - $photographer - $Query"
}

$placements = @(
  @{ section="Hero"; file="hero.jpg"; query="marais paris street"; w=1600; Q=55 },
  @{ section="Offre Noël"; file="offer-noel.jpg"; query="hot chocolate winter"; w=1200 },
  @{ section="Offre Renaissance"; file="offer-renaissance.jpg"; query="spa massage candles"; w=1200 },
  @{ section="Offre Potager"; file="offer-potager.jpg"; query="hotel breakfast"; w=1200 },
  @{ section="Chambre Classique"; file="room-classique.jpg"; query="minimalist hotel bedroom"; w=1200 },
  @{ section="Chambre Deluxe"; file="room-deluxe.jpg"; query="parisian hotel room"; w=1200 },
  @{ section="Chambre Supérieure"; file="room-superieure.jpg"; query="hotel bedroom armchair window"; w=1200 },
  @{ section="Suite Junior"; file="suite-junior.jpg"; query="haussmann apartment interior"; w=1200 },
  @{ section="Suite Aurel"; file="suite-aurel.jpg"; query="paris rooftops window"; w=1200 },
  @{ section="Restaurant"; file="rest-kitchen.jpg"; query="chef cooking"; w=1200 },
  @{ section="Restaurant"; file="rest-veg.jpg"; query="seasonal vegetables"; w=1200 },
  @{ section="Restaurant"; file="rest-cocktail.jpg"; query="craft cocktail"; w=1200 },
  @{ section="Restaurant"; file="rest-pastry.jpg"; query="croissants"; w=1200 },
  @{ section="Spa"; file="spa-pool.jpg"; query="indoor pool spa"; w=1200 },
  @{ section="Spa"; file="spa-hammam.jpg"; query="hammam steam"; w=1200 },
  @{ section="Rooftop"; file="rooftop-sunset.jpg"; query="paris rooftops sunset"; w=1200 },
  @{ section="Rooftop"; file="rooftop-garden.jpg"; query="rooftop vegetable garden"; w=1200 },
  @{ section="Expériences"; file="exp-chef.jpg"; query="chef herbs garden"; w=1200 },
  @{ section="Expériences"; file="exp-breakfast.jpg"; query="breakfast in bed hotel"; w=1200 },
  @{ section="Guide Marais"; file="guide-marais.jpg"; query="place des vosges paris"; w=1200 },
  @{ section="Guide Montmartre"; file="guide-montmartre.jpg"; query="montmartre"; w=1200 },
  @{ section="Guide Saint-Germain"; file="guide-saintgermain.jpg"; query="saint-germain-des-pres cafe"; w=1200 },
  @{ section="Guide Quais de Seine"; file="guide-quais.jpg"; query="bouquinistes paris"; w=1200 }
)

foreach ($p in $placements) {
  Save-OneImage -Section $p.section -File $p.file -Query $p.query -W $p.w
  Start-Sleep -Milliseconds 700
}

$totalMb = [math]::Round($script:total / 1MB, 2)
Write-Host "=== Total images : $([math]::Round($script:total/1KB,1)) KB ≈ $totalMb MB ==="
$script:sql | Out-File "v3-images-sql.txt" -Encoding UTF8
Write-Host "SQL commands saved to v3-images-sql.txt"
