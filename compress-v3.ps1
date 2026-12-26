Add-Type -AssemblyName System.Drawing
$outDir = "application\public\images\v3"
$totalBefore = 0; $totalAfter = 0
$files = Get-ChildItem $outDir -Filter *.jpg
foreach ($f in $files) {
  $before = $f.Length
  $totalBefore += $before
  $src = [System.Drawing.Image]::FromFile($f.FullName)
  $maxW = 1600
  $q = 60L
  if ($f.Name -eq "hero.jpg") { $maxW = 1600; $q = 65L }
  else { $maxW = 1100; $q = 55L }
  $newW = [math]::Min($src.Width, $maxW)
  $newH = [int]($src.Height * ($newW / $src.Width))
  $bmp = New-Object System.Drawing.Bitmap($newW, $newH)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.DrawImage($src, 0, 0, $newW, $newH)
  $g.Dispose()
  $enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.FormatID -eq [System.Drawing.Imaging.ImageFormat]::Jpeg.Guid }
  $par = New-Object System.Drawing.Imaging.EncoderParameters(1)
  $par.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, $q)
  $tmp = $f.FullName + ".tmp"
  $bmp.Save($tmp, $enc, $par)
  $par.Dispose(); $bmp.Dispose(); $src.Dispose()
  Move-Item -Force $tmp $f.FullName
  $after = (Get-Item $f.FullName).Length
  $totalAfter += $after
  Write-Host "$($f.Name) : $([math]::Round($before/1KB,1)) Ko → $([math]::Round($after/1KB,1)) Ko"
}
Write-Host "=== قبل: $([math]::Round($totalBefore/1MB,2)) Mo — بعد: $([math]::Round($totalAfter/1MB,2)) Mo ==="
