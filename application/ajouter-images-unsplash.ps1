$ErrorActionPreference = "Stop"
$folder = Join-Path $PSScriptRoot "public\images"
New-Item -ItemType Directory -Force -Path $folder | Out-Null

$photos = @{
    "exp1.jpg" = "https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1600&q=85"
    "exp2.jpg" = "https://images.unsplash.com/photo-1514933651103-005eec06c04b?auto=format&fit=crop&w=1600&q=85"
}

foreach ($name in $photos.Keys) {
    Write-Host "Telechargement : $name"
    Invoke-WebRequest -Uri $photos[$name] -OutFile (Join-Path $folder $name)
    Write-Host "OK : $name"
}
Write-Host "Termine !"
