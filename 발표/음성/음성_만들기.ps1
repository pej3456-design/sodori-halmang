# 대본.tsv의 문장마다 윈도우 한국어 목소리(Heami)로 WAV 파일을 만들고 길이(초)를 재요.
# 실행: powershell -ExecutionPolicy Bypass -File 음성_만들기.ps1
param([int]$Rate = 0)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$fmt = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo 22050, ([System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen), ([System.Speech.AudioFormat.AudioChannel]::Mono)
$rows = Get-Content (Join-Path $dir '대본.tsv') -Encoding UTF8 | Where-Object { $_.Trim() }
$out = @(); $n = 0
foreach ($r in $rows) {
  $id, $part, $text = ($r -split "`t")[0..2]
  $n++
  $file = ('{0:00}_{1}.wav' -f $n, $id)
  $path = Join-Path $dir $file
  $s = New-Object System.Speech.Synthesis.SpeechSynthesizer
  $s.SelectVoice('Microsoft Heami Desktop'); $s.Rate = $Rate
  $s.SetOutputToWaveFile($path, $fmt); $s.Speak($text); $s.SetOutputToNull(); $s.Dispose()
  $sec = ((Get-Item $path).Length - 44) / (22050 * 2)
  $out += [pscustomobject]@{ 번호 = $id; 부분 = $part; 초 = [math]::Round($sec, 1); 파일 = $file; 문장 = $text }
}
$out | Export-Csv (Join-Path $dir '길이.csv') -NoTypeInformation -Encoding UTF8
$out | ForEach-Object { "{0}`t{1}`t{2}`t{3}" -f $_.번호, $_.부분, $_.초, $_.파일 }
"합계`t$([math]::Round(($out | Measure-Object 초 -Sum).Sum, 1))"
