# ─────────────────────────────────────────────────────────────
# 소도리할망 내 컴퓨터 AI 테스트 서버
#
# 하는 일
#   1. 시제품 화면을 http://127.0.0.1:8780/ 에서 보여 줘요.
#   2. 이 주소에서만 config.js를 '테스트 서버로 보내기'(mode: 'server')로 바꿔서 줘요.
#      (시제품/config.js 파일은 건드리지 않아요. GitHub 웹 시제품도 그대로 '연결 안 함')
#   3. 화면이 보낸 AI 요청을 queue/requests 에 파일로 놓아 둬요.
#   4. 하위 에이전트(AI 역할)가 queue/answers 에 답 파일을 쓰면, 그 답을 화면에 돌려줘요.
#   5. 가입·로그인과 '내 기록'은 이제 Supabase가 맡아요 (supabase/schema.sql). 이 서버는 계정을 다루지 않아요.
#
# 실행:  powershell -NoProfile -File server.ps1
# 멈춤:  창을 닫거나, 브라우저로 http://127.0.0.1:8780/__stop
# ─────────────────────────────────────────────────────────────
param([int]$Port = 8780, [int]$WaitSec = 170)

$Here = $PSScriptRoot
$Site = [IO.Path]::GetFullPath((Join-Path (Split-Path $Here -Parent) '시제품'))
$Q = Join-Path $Here 'queue'
$ReqDir = Join-Path $Q 'requests'
$WorkDir = Join-Path $Q 'working'
$AnsDir = Join-Path $Q 'answers'
$DoneDir = Join-Path $Q 'done'
foreach ($d in @($ReqDir, $WorkDir, $AnsDir, $DoneDir)) { New-Item -ItemType Directory -Force $d | Out-Null }
$stopFile = Join-Path $Q 'STOP'
if (Test-Path $stopFile) { Remove-Item $stopFile -Force }

$utf8 = New-Object System.Text.UTF8Encoding($false)
$Root = [IO.Path]::GetFullPath((Split-Path $Here -Parent))
$ImgDir = [IO.Path]::GetFullPath((Join-Path $Root 'images'))

$types = @{
  '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8'; '.css' = 'text/css; charset=utf-8'
  '.md' = 'text/markdown; charset=utf-8'; '.json' = 'application/json; charset=utf-8'
  '.png' = 'image/png'; '.webp' = 'image/webp'; '.jpg' = 'image/jpeg'; '.svg' = 'image/svg+xml'; '.mp3' = 'audio/mpeg'
}

# 이 테스트 주소에서만 쓰는 AI 설정. 하위 에이전트가 답을 쓰는 데 시간이 걸려서 기다리는 시간을 넉넉히 줘요.
$configJs = @"
// 테스트 서버가 만들어 준 설정 (local-test/server.ps1). 시제품/config.js 파일과는 따로예요.
window.HALMANG_AI_CONFIG = {
  mode: 'server',
  server: { url: '/ai' },
  systemPromptFile: 'prompts/system-prompt.md',
  tasks: { explain: true, quiz: true, answer: true, story: true },
  timeoutMs: { explain: $($WaitSec * 1000 + 5000), quiz: $($WaitSec * 1000 + 5000), answer: $($WaitSec * 1000 + 5000), story: 25000 },
  modelTier: { explain: 'quick', quiz: 'quick', answer: 'quick', story: 'default' },
  testServer: true
};
"@

function Send-Bytes($ctx, [int]$code, [string]$type, [byte[]]$bytes) {
  $r = $ctx.Response
  $r.StatusCode = $code
  $r.ContentType = $type
  $r.Headers['Cache-Control'] = 'no-store'
  $r.OutputStream.Write($bytes, 0, $bytes.Length)
  $r.Close()
}
function Send-Text($ctx, [int]$code, [string]$type, [string]$text) { Send-Bytes $ctx $code $type $utf8.GetBytes($text) }
function Write-Log([string]$msg) { Write-Host ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg) }

$pending = New-Object System.Collections.ArrayList

function Handle-Request($ctx) {
  $req = $ctx.Request
  $rel = [Uri]::UnescapeDataString($req.Url.AbsolutePath.TrimStart('/'))

  if ($rel -eq '__stop') { Send-Text $ctx 200 'text/plain; charset=utf-8' 'stopped'; $script:running = $false; return }
  if ($rel -eq '__status') {
    $waiting = @(Get-ChildItem $ReqDir -Filter *.json).Count
    Send-Text $ctx 200 'application/json; charset=utf-8' ('{"waiting_for_agent":' + $waiting + ',"open_requests":' + $pending.Count + '}')
    return
  }

  # 화면이 보낸 AI 요청: 파일로 놓아 두고, 답이 올 때까지 연결을 붙잡아 둬요
  if ($rel -eq 'ai' -and $req.HttpMethod -eq 'POST') {
    $body = (New-Object IO.StreamReader($req.InputStream, $utf8)).ReadToEnd()
    try { $j = $body | ConvertFrom-Json } catch { Send-Text $ctx 400 'text/plain' 'bad json'; return }
    $task = [string]$j.task
    if ($task -notmatch '^[a-z]+$' -or -not $j.prompt) { Send-Text $ctx 400 'text/plain' 'bad request'; return }
    $id = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + (Get-Random -Minimum 1000 -Maximum 9999)
    # prompt는 화면이 JSON.stringify로 만든 요청(JSON 글)이라 그대로 끼워 넣어요
    $file = '{"id":"' + $id + '","task":"' + $task + '","request":' + [string]$j.prompt + '}'
    $tmp = Join-Path $Q "$id.tmp"
    [IO.File]::WriteAllText($tmp, $file, $utf8)
    Move-Item $tmp (Join-Path $ReqDir "$id.json")
    [void]$pending.Add(@{ id = $id; task = $task; ctx = $ctx; deadline = (Get-Date).AddSeconds($WaitSec) })
    Write-Log "요청 들어옴  $id  ($task) - 하위 에이전트를 기다려요"
    return
  }

  # 장면 그림: 화면이 ../images/ 로 찾는 그림을 프로젝트의 images 폴더에서 줘요
  if ($rel.StartsWith('images/')) {
    $ip = [IO.Path]::GetFullPath((Join-Path $Root $rel))
    if ($ip.StartsWith($ImgDir) -and (Test-Path -LiteralPath $ip -PathType Leaf)) {
      $ext = [IO.Path]::GetExtension($ip).ToLower()
      Send-Bytes $ctx 200 $(if ($types[$ext]) { $types[$ext] } else { 'application/octet-stream' }) ([IO.File]::ReadAllBytes($ip)); return
    }
    Send-Text $ctx 404 'text/plain' 'not found'; return
  }

  if ($rel -eq '' -or $rel.EndsWith('/')) { $rel += 'index.html' }
  if ($rel -eq 'config.js') { Send-Text $ctx 200 'text/javascript; charset=utf-8' $configJs; return }

  $path = [IO.Path]::GetFullPath((Join-Path $Site $rel))
  if ($path.StartsWith($Site) -and (Test-Path -LiteralPath $path -PathType Leaf)) {
    $ext = [IO.Path]::GetExtension($path).ToLower()
    $type = $(if ($types[$ext]) { $types[$ext] } else { 'application/octet-stream' })
    Send-Bytes $ctx 200 $type ([IO.File]::ReadAllBytes($path))
  } else { Send-Text $ctx 404 'text/plain' 'not found' }
}

function Check-Answers {
  foreach ($p in @($pending)) {
    $ans = Join-Path $AnsDir "$($p.id).json"
    if (Test-Path $ans) {
      $txt = [IO.File]::ReadAllText($ans, $utf8).Trim()
      try { $null = $txt | ConvertFrom-Json } catch { continue }   # 아직 쓰는 중이면 다음에 다시 봐요
      $out = '{"text":' + (ConvertTo-Json -InputObject $txt -Compress) + '}'
      try { Send-Text $p.ctx 200 'application/json; charset=utf-8' $out } catch {}
      Move-Item $ans (Join-Path $DoneDir "$($p.id).answer.json") -Force
      $w = Join-Path $WorkDir "$($p.id).json"
      if (Test-Path $w) { Move-Item $w (Join-Path $DoneDir "$($p.id).request.json") -Force }
      $pending.Remove($p)
      Write-Log "답 보냄      $($p.id)  ($($p.task))"
    } elseif ((Get-Date) -gt $p.deadline) {
      try { Send-Text $p.ctx 504 'text/plain' 'agent timeout' } catch {}
      foreach ($f in @((Join-Path $ReqDir "$($p.id).json"), (Join-Path $WorkDir "$($p.id).json"))) {
        if (Test-Path $f) { Move-Item $f (Join-Path $DoneDir "$($p.id).expired.json") -Force }
      }
      $pending.Remove($p)
      Write-Log "시간 넘김    $($p.id)  - 화면은 고정 문구로 대신해요"
    }
  }
}

$listener = New-Object Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()
Write-Log "테스트 서버 켜짐: http://127.0.0.1:$Port/"
Write-Log "요청 폴더: $ReqDir"

$script:running = $true
$next = $listener.GetContextAsync()
while ($script:running) {
  # 브라우저가 연결을 도중에 끊어도 서버가 꺼지지 않게, 한 바퀴씩 따로 지켜요
  try {
    if ($next.Wait(250)) {
      $ctx = $null
      try { $ctx = $next.Result } catch { Write-Log "연결 하나가 끊겼어요 (계속 켜 둘게요)" }
      $next = $listener.GetContextAsync()
      if ($ctx) { try { Handle-Request $ctx } catch { try { Send-Text $ctx 500 'text/plain' $_.Exception.Message } catch {} } }
    }
  } catch {
    Write-Log ("문제가 생겼지만 계속 켜 둘게요: " + $_.Exception.Message)
    try { $next = $listener.GetContextAsync() } catch {}
  }
  try { Check-Answers } catch { Write-Log ("답 확인 중 문제: " + $_.Exception.Message) }
}
New-Item -ItemType File -Force $stopFile | Out-Null   # 하위 에이전트에게 그만하라고 알려요
$listener.Stop()
Write-Log "테스트 서버 꺼짐"
