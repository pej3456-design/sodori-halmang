# 발표에 넣을 그림을 JPG로 줄여서 발표\만들기\그림 폴더에 저장해요.
param([string]$Root)
Add-Type -AssemblyName System.Drawing
$out = Join-Path $Root '발표\만들기\그림'
New-Item -ItemType Directory -Force $out | Out-Null
$enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$ep = New-Object System.Drawing.Imaging.EncoderParameters 1
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]86)
function Save-Jpg($src, $name, $maxW, $crop) {
  $im = [System.Drawing.Image]::FromFile($src)
  if ($crop) { $r = New-Object System.Drawing.Rectangle $crop[0], $crop[1], $crop[2], $crop[3] } else { $r = New-Object System.Drawing.Rectangle 0, 0, $im.Width, $im.Height }
  $w = [Math]::Min($maxW, $r.Width); $h = [int]($r.Height * $w / $r.Width)
  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'HighQuality'; $g.PixelOffsetMode = 'HighQuality'
  $g.DrawImage($im, (New-Object System.Drawing.Rectangle 0, 0, $w, $h), $r, [System.Drawing.GraphicsUnit]::Pixel)
  $bmp.Save((Join-Path $out $name), $enc, $ep)
  $g.Dispose(); $bmp.Dispose(); $im.Dispose()
  "$name  $($r.Width)x$($r.Height) -> ${w}x$h"
}
$s = Join-Path $Root '발표\화면'
Save-Jpg (Join-Path $Root 'images\cover.png') 'cover.jpg' 1400 $null
Save-Jpg (Join-Path $Root 'images\oedolgae-1.png') 'oedolgae.jpg' 1000 $null
Save-Jpg (Join-Path $s '01_시작.png') 'p_start.jpg' 640 $null
Save-Jpg (Join-Path $s '03_이야기.png') 'p_story.jpg' 640 $null
Save-Jpg (Join-Path $s '04_제주어뜻.png') 'p_word.jpg' 640 $null
Save-Jpg (Join-Path $s '06_대화창.png') 'p_chat.jpg' 640 $null
Save-Jpg (Join-Path $s '08_퀴즈풀이.png') 'p_quiz.jpg' 640 $null
Save-Jpg (Join-Path $s '05_이야기_컴퓨터.png') 'think.jpg' 700 @(1955, 30, 690, 620)
