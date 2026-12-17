# 소도리할망 발표 PPT 만들기 (PowerPoint가 직접 슬라이드를 만들어요)
# 실행: powershell -ExecutionPolicy Bypass -File make_ppt.ps1
param([string]$Out = (Join-Path $PSScriptRoot '소도리할망_발표.pptx'), [string]$PreviewDir = '')

$ErrorActionPreference = 'Stop'
$IMG = Join-Path $PSScriptRoot 'img'
$FONT = '맑은 고딕'

function C([string]$hex) { $r=[Convert]::ToInt32($hex.Substring(0,2),16); $g=[Convert]::ToInt32($hex.Substring(2,2),16); $b=[Convert]::ToInt32($hex.Substring(4,2),16); return $r + 256*$g + 65536*$b }
# 색: 시제품과 같은 바다색 + 감귤색
$SEA='135D7A'; $DEEP='0D3F53'; $SKY='EAF6FA'; $SKY2='D3EBF2'; $TAN='FF8A1F'; $TANSOFT='FFF1E3'; $TANINK='B85C00'; $INK='1D2B33'; $MUTE='5B6B73'; $WHITE='FFFFFF'; $GREEN='2E7D5B'; $GREENSOFT='E3F4EC'

$app = New-Object -ComObject PowerPoint.Application
$pres = $app.Presentations.Add(0)
$pres.PageSetup.SlideWidth = 960; $pres.PageSetup.SlideHeight = 540
$W = 960; $H = 540

function New-Slide([string]$bg) {
  $s = $pres.Slides.Add($pres.Slides.Count + 1, 12)
  $s.FollowMasterBackground = 0
  $s.Background.Fill.Solid(); $s.Background.Fill.ForeColor.RGB = (C $bg)
  return $s
}
function T($s, [string]$text, [single]$l, [single]$t, [single]$w, [single]$h, [single]$size, [string]$color, [switch]$Bold, [int]$Align = 1, [int]$Anchor = 1, [double]$Spacing = 1.15, [string]$Name = '') {
  $sh = $s.Shapes.AddTextbox(1, $l, $t, $w, $h)
  $tf = $sh.TextFrame; $tf.WordWrap = -1; $tf.AutoSize = 0
  $tf.MarginLeft = 0; $tf.MarginRight = 0; $tf.MarginTop = 0; $tf.MarginBottom = 0; $tf.VerticalAnchor = $Anchor
  $r = $tf.TextRange; $r.Text = $text
  $r.Font.Name = $FONT; $r.Font.NameFarEast = $FONT; $r.Font.Size = $size; $r.Font.Color.RGB = (C $color); $r.Font.Bold = $(if ($Bold) { -1 } else { 0 })
  $r.ParagraphFormat.Alignment = $Align; $r.ParagraphFormat.SpaceWithin = $Spacing; $r.ParagraphFormat.WordWrap = -1
  if ($Name) { $sh.Name = $Name }
  Fix-Wrap $sh
  return $sh
}
# 한글 낱말이 줄 끝에서 반으로 잘리면, 그 낱말 앞 띄어쓰기에서 줄을 바꿔요
function Fix-Wrap($sh) {
  $r = $sh.TextFrame.TextRange
  for ($guard = 0; $guard -lt 40; $guard++) {
    $changed = $false; $k = 1
    while ($true) {
      $ln = $r.Lines($k, 1); $nx = $r.Lines($k + 1, 1)
      if ($ln.Length -eq 0 -or $nx.Length -eq 0) { break }
      $lt = $ln.Text; $nt = $nx.Text
      $last = $lt[$lt.Length - 1]; $first = $nt[0]
      if ($last -notmatch '[\s\r\n\u000B]' -and $first -notmatch '[\s,.\)]' -and $last -match '[가-힣\w%~]') {
        $sp = $lt.LastIndexOf(' ')
        if ($sp -gt 0) { $r.Characters($ln.Start + $sp, 1).Text = [string][char]11; $changed = $true; break }
      }
      $k++
    }
    if (-not $changed) { break }
  }
}
function Box($s, [int]$type, [single]$l, [single]$t, [single]$w, [single]$h, [string]$fill, [string]$line = '', [double]$radius = 0.12) {
  $sh = $s.Shapes.AddShape($type, $l, $t, $w, $h)
  $sh.Fill.Solid(); $sh.Fill.ForeColor.RGB = (C $fill)
  if ($line) { $sh.Line.Visible = -1; $sh.Line.ForeColor.RGB = (C $line); $sh.Line.Weight = 1.25 } else { $sh.Line.Visible = 0 }
  if ($type -eq 5) { $sh.Adjustments.Item(1) = $radius }
  $sh.Shadow.Visible = 0
  $sh.TextFrame.TextRange.Text = ''
  return $sh
}
function Shadowed($sh) { $sh.Shadow.Visible = -1; $sh.Shadow.ForeColor.RGB = (C '0D3F53'); $sh.Shadow.Transparency = 0.88; $sh.Shadow.Blur = 14; $sh.Shadow.OffsetX = 0; $sh.Shadow.OffsetY = 4 }
function Title($s, [string]$text, [string]$color = $INK) { T $s $text 56 38 848 50 30 $color -Bold -Name 'Title' | Out-Null }
function Kicker($s, [string]$text, [string]$color = $TANINK) { T $s $text 56 18 600 20 13 $color -Bold | Out-Null }
function Notes($s, [string]$text) { $s.NotesPage.Shapes.Placeholders(2).TextFrame.TextRange.Text = $text }
function Pic($s, [string]$file, [single]$l, [single]$t, [single]$w, [single]$h) { $p = $s.Shapes.AddPicture((Join-Path $IMG $file), 0, -1, $l, $t, $w, $h); return $p }
function Framed($s, [string]$file, [single]$l, [single]$t, [single]$w) {
  $h = $w * 475 / 800
  $f = Box $s 5 ($l-6) ($t-6) ($w+12) ($h+12) $WHITE '' 0.04; Shadowed $f
  Pic $s $file $l $t $w $h | Out-Null
  return $h
}
function Circle($s, [single]$l, [single]$t, [single]$d, [string]$fill, [string]$text, [string]$color = $WHITE, [single]$size = 18) {
  $c = Box $s 9 $l $t $d $d $fill
  $r = $c.TextFrame.TextRange; $r.Text = $text; $r.Font.Name = $FONT; $r.Font.NameFarEast = $FONT; $r.Font.Size = $size; $r.Font.Bold = -1; $r.Font.Color.RGB = (C $color)
  $c.TextFrame.MarginLeft = 0; $c.TextFrame.MarginRight = 0; $c.TextFrame.WordWrap = 0; $r.ParagraphFormat.Alignment = 2; $c.TextFrame.VerticalAnchor = 3
  return $c
}

# ───────── 1. 표지 ─────────
$s = New-Slide $DEEP
$p = Pic $s 'cover.png' 400 0 560 540
$cr = $p.PictureFormat.Crop; $cr.PictureWidth = 960; $cr.PictureHeight = 540.3; $cr.ShapeLeft = 400; $cr.ShapeTop = 0; $cr.ShapeWidth = 560; $cr.ShapeHeight = 540; $cr.PictureOffsetX = 120; $cr.PictureOffsetY = 0
T $s '제주 콘텐츠 AI 부트캠프 3기' 56 150 330 22 14 $TAN -Bold | Out-Null
T $s '소도리할망' 56 180 340 80 54 $WHITE -Bold | Out-Null
T $s 'AI 할망이 들려주는 제주어 옛이야기' 56 266 330 30 19 $WHITE | Out-Null
T $s "소도리 = 이야기·소식`n할망 = 할머니" 56 318 320 50 14 'B9D9E4' -Spacing 1.3 | Out-Null
T $s '2026. 12. 23  최종 발표' 56 470 320 20 13 'B9D9E4' | Out-Null
Notes $s '안녕하세요. 제가 만든 서비스는 "소도리할망"입니다. 소도리는 제주어로 이야기나 소식, 할망은 할머니라는 뜻이에요. 그러니까 "이야기 들려주는 할머니"입니다. AI 할망이 제주 아이들에게 제주어를 섞어 옛이야기를 들려주는 서비스예요.'

# ───────── 2. 한 줄 소개 ─────────
$s = New-Slide $WHITE
Kicker $s '한 줄 소개'
Title $s '사라져 가는 할망의 말을, AI 할망이 다시 들려줍니다'
$y = 150
$a = Box $s 5 56 $y 250 150 $TANSOFT; T $s '소도리' 76 ($y+28) 210 40 32 $TANINK -Bold | Out-Null; T $s '이야기 · 소식' 76 ($y+82) 210 24 17 $INK | Out-Null
T $s '+' 316 ($y+48) 40 50 36 $MUTE -Bold -Align 2 | Out-Null
$b = Box $s 5 366 $y 250 150 $TANSOFT; T $s '할망' 386 ($y+28) 210 40 32 $TANINK -Bold | Out-Null; T $s '할머니' 386 ($y+82) 210 24 17 $INK | Out-Null
T $s '=' 626 ($y+48) 40 50 36 $MUTE -Bold -Align 2 | Out-Null
$c = Box $s 5 676 $y 228 150 $SEA; T $s '이야기 할머니' 696 ($y+40) 190 40 26 $WHITE -Bold | Out-Null; T $s '소도리할망' 696 ($y+86) 190 24 16 'B9D9E4' | Out-Null
$y2 = 345
T $s '무엇을 하나요?' 56 $y2 400 24 18 $SEA -Bold | Out-Null
T $s "아이가 듣고 싶은 이야기를 고르면, AI 할망이 제주 옛이야기에 제주어를 알맞게 섞어 들려줘요.`n이야기가 끝나면 제주어 단어 퀴즈를 내고, 결과를 기억해 다음 이야기에 반영해요." 56 ($y2+34) 848 70 17 $INK -Spacing 1.35 | Out-Null
Notes $s '한 줄로 소개하면 "사라져 가는 할망의 말을, AI 할망이 다시 들려준다"입니다. 아이는 이야기만 고르면 되고, 나머지는 AI 할망이 스스로 알아서 합니다. 제주어를 얼마나 섞을지 정하고, 퀴즈를 내고, 기억해서 다음 이야기에 반영합니다.'

# ───────── 3. 왜 필요한가요 ─────────
$s = New-Slide $SKY
Kicker $s '왜 필요한가요?'
Title $s '제주어는 지금, 사라지기 직전입니다'
$k = Box $s 5 56 120 330 360 $DEEP
T $s '유네스코 2010년' 84 150 280 22 15 'B9D9E4' -Bold | Out-Null
T $s "아주 심각한`n소멸 위기 언어" 84 182 290 110 34 $WHITE -Bold -Spacing 1.1 | Out-Null
T $s '완전히 사라진 언어의 바로 앞 단계예요. 제주어를 자연스럽게 쓰는 분들은 대부분 할머니·할아버지 세대입니다.' 84 320 280 120 15 'D7EAF1' -Spacing 1.4 | Out-Null
$items = @(
  @('1','집에서 듣기 어려워요','부모 세대부터 표준어를 주로 써서, 아이들이 집에서 제주어를 들을 일이 줄었어요.'),
  @('2','배울 자료가 딱딱해요','사전과 교재는 있지만, 아이가 스스로 즐길 만한 형태는 적어요.'),
  @('3','옛이야기도 멀어졌어요','설문대할망·자청비 이야기에는 제주의 말과 삶이 담겼지만, 아이 눈높이로 들려주는 곳이 드물어요.')
)
$yy = 120
foreach ($it in $items) {
  $cd = Box $s 5 410 $yy 494 108 $WHITE; Shadowed $cd
  Circle $s 432 ($yy+30) 46 $TAN $it[0] | Out-Null
  T $s $it[1] 498 ($yy+20) 390 24 18 $INK -Bold | Out-Null
  T $s $it[2] 498 ($yy+50) 390 48 14 $MUTE -Spacing 1.3 | Out-Null
  $yy += 126
}
Notes $s '유네스코는 2010년에 제주어를 "아주 심각한 소멸 위기 언어"로 분류했습니다. 사라진 언어 바로 앞 단계입니다. 아이들이 제주어를 만나기 어려운 이유는 세 가지예요. 집에서 듣기 어렵고, 배울 자료가 딱딱하고, 옛이야기도 멀어졌기 때문입니다.'

# ───────── 4. 누가 쓰나요 ─────────
$s = New-Slide $WHITE
Kicker $s '누가 쓰나요?'
Title $s '제주 초등학생이 주인공, 어른은 옆에서 함께'
$users = @(
  @('아이','제주 초등학생 (8~12살)','바라요: 재미있는 이야기, 칭찬','받아요: 할망 옛이야기, 퀴즈',$TAN),
  @('부모','부모님','바라요: 아이가 제주어를 알기','받아요: 들은 이야기·단어 기록',$SEA),
  @('교사','초등학교 선생님','바라요: 지역 문화 수업 자료','받아요: 반이 함께 듣는 옛이야기',$GREEN)
)
$x = 56
foreach ($u in $users) {
  $cd = Box $s 5 $x 114 268 214 $SKY
  Circle $s ($x+22) 134 54 $u[4] $u[0] $WHITE 15 | Out-Null
  T $s $u[1] ($x+22) 202 230 24 17 $INK -Bold | Out-Null
  T $s "$($u[2])`n$($u[3])" ($x+22) 236 230 76 14 $MUTE -Spacing 1.45 | Out-Null
  $x += 290
}
$pb = Box $s 5 56 348 848 144 $TANSOFT
T $s '예시 사용자  하윤이 (10살, 제주시)' 80 366 500 24 17 $TANINK -Bold | Out-Null
T $s "할머니가 `"하영 먹어`"라고 하면 무슨 뜻인지 멈칫해요. 사전 찾기와 긴 글은 싫지만 이야기, 퀴즈, 칭찬은 좋아해요.`n→ 이야기에서 들은 제주어를 할머니께 써 보며 대화가 늘어나길 바라요." 80 398 800 80 15 $INK -Spacing 1.45 | Out-Null
Notes $s '주로 쓰는 사람은 제주에 사는 초등학생입니다. 부모님은 아이 기록을 보고, 선생님은 지역 문화 수업에 함께 들을 수 있어요. 예를 들어 하윤이는 할머니가 "하영 먹어"라고 하면 멈칫하는 아이예요. 소도리할망으로 들은 제주어를 할머니께 써 보며 대화가 늘었으면 합니다.'

# ───────── 5. 무엇이 다른가요 ─────────
$s = New-Slide $SKY
Kicker $s '무엇이 다른가요?'
Title $s '기다리는 자료가 아니라, 아이에게 맞춰 주는 할망'
$rows = @(
  @('비교','아이가 하는 일','아이 수준에 맞춰 주나','제주어는 정확한가'),
  @('제주어 사전','모르는 단어를 직접 찾아봄','아니요','정확함'),
  @('학습 영상·교재','정해진 순서대로 봄','아니요','정확함'),
  @('일반 AI 대화','궁금한 것을 직접 물어봄','물어볼 때만','틀린 말을 지어낼 수 있음'),
  @('소도리할망','듣고 싶은 이야기만 고름','네, 퀴즈 결과를 보고 스스로','사전에 있는 단어만 써요')
)
$tb = $s.Shapes.AddTable(5, 4, 56, 122, 848, 330)
$tbl = $tb.Table
$cw = @(170, 240, 220, 218); for ($ci=1; $ci -le 4; $ci++) { $tbl.Columns.Item($ci).Width = $cw[$ci-1] }
for ($ri=1; $ri -le 5; $ri++) { for ($ci=1; $ci -le 4; $ci++) {
  $cell = $tbl.Cell($ri,$ci); $sh = $cell.Shape
  $sh.Fill.Solid()
  if ($ri -eq 1) { $sh.Fill.ForeColor.RGB = (C $DEEP); $fc = $WHITE; $bold = -1 }
  elseif ($ri -eq 5) { $sh.Fill.ForeColor.RGB = (C $TAN); $fc = $WHITE; $bold = -1 }
  else { $sh.Fill.ForeColor.RGB = (C $WHITE); $fc = $INK; $bold = [int]($ci -eq 1) }
  $r = $sh.TextFrame.TextRange; $r.Text = $rows[$ri-1][$ci-1]; $r.Font.Name = $FONT; $r.Font.NameFarEast = $FONT; $r.Font.Size = 15; $r.Font.Color.RGB = (C $fc); $r.Font.Bold = $bold
  $sh.TextFrame.MarginLeft = 14; $sh.TextFrame.MarginRight = 10; $sh.TextFrame.VerticalAnchor = 3; $r.ParagraphFormat.WordWrap = -1
  foreach ($bi in 1..4) { $bd = $cell.Borders.Item($bi); $bd.ForeColor.RGB = (C $SKY2); $bd.Weight = 1 }
} }
for ($ri=1; $ri -le 5; $ri++) { $tbl.Rows.Item($ri).Height = 62 }
Notes $s '비슷한 것과 비교해 봤습니다. 사전과 교재는 정확하지만 아이 수준에 맞춰 주지 않습니다. 일반 AI 대화는 물어볼 때만 답하고, 없는 제주어를 지어낼 수도 있습니다. 소도리할망은 아이가 이야기만 고르면 퀴즈 결과를 보고 스스로 맞춰 주고, 사전에 있는 단어만 씁니다.'

# ───────── 6. AI 할망은 어떻게 움직이나요 ─────────
$s = New-Slide $WHITE
Kicker $s 'AI 할망은 어떻게 움직이나요?'
Title $s '시키지 않아도 4단계를 스스로 반복해요'
$steps = @(
  @('찾기','"바다 이야기 들려줘"라고 하면 이야기 목록에서 알맞은 옛이야기를 찾아요',$SEA),
  @('판단하기','아이의 지난 퀴즈 기록을 보고 제주어를 몇 % 섞을지 정해요',$TAN),
  @('들려주기','할망 말투로 장면마다 들려주고, 소리로 읽고, 퀴즈를 내요',$GREEN),
  @('기억하기','맞힌 단어, 틀린 단어, 지금 수준을 적어 두고 다음에 다시 봐요','7A4FB3')
)
$x = 56; $i = 1
foreach ($st in $steps) {
  $cd = Box $s 5 $x 130 196 250 $SKY
  Circle $s ($x+70) 150 56 $st[2] "$i" $WHITE 22 | Out-Null
  T $s $st[0] ($x+14) 222 168 30 21 $INK -Bold -Align 2 | Out-Null
  T $s $st[1] ($x+18) 262 160 100 14 $MUTE -Align 2 -Spacing 1.35 | Out-Null
  if ($i -lt 4) { $ar = Box $s 33 ($x+200) 236 18 22 $SKY2 }
  $x += 218; $i++
}
$lp = Box $s 5 56 404 848 74 $TANSOFT
T $s '↻  기억한 내용으로 다시 판단해요' 80 418 420 26 18 $TANINK -Bold | Out-Null
T $s '이야기를 들을수록 그 아이에게 꼭 맞는 이야기가 돼요. 화면 오른쪽 "AI 할망의 생각" 칸에서 이 과정을 그대로 볼 수 있어요.' 80 446 810 24 14 $INK | Out-Null
Notes $s 'AI 할망은 네 단계를 스스로 반복합니다. 찾고, 판단하고, 들려주고, 기억합니다. 그리고 기억한 내용으로 다음에 다시 판단합니다. 그래서 들을수록 그 아이에게 맞는 이야기가 됩니다. 시제품 화면 오른쪽 "AI 할망의 생각" 칸에서 이 과정이 실시간으로 보입니다.'

# ───────── 7. 판단 규칙 ─────────
$s = New-Slide $SKY
Kicker $s 'AI 할망의 판단 규칙'
Title $s '잘하면 제주어를 더, 어려우면 덜 섞어요'
$base = 440; $lv = @(@('20%','3개',70),@('40%','6개',130),@('60%','9개',190),@('80%','12개',250))
$x = 76
foreach ($l in $lv) {
  $bh = $l[2]
  $bar = Box $s 5 $x ($base-$bh) 76 $bh $SEA '' 0.08
  T $s $l[0] $x ($base-$bh-34) 76 28 20 $SEA -Bold -Align 2 | Out-Null
  T $s "제주어`n$($l[1])" $x ($base+10) 76 40 12.5 $MUTE -Align 2 | Out-Null
  $x += 96
}
T $s '제주어 15개가 담긴 이야기라면, 실제로 섞는 수' 76 120 380 22 14 $MUTE | Out-Null
$rules = @(
  @('처음 온 아이','20%부터 천천히 시작'),
  @('퀴즈를 80% 이상 맞힘','다음 이야기는 한 단계 더 섞기'),
  @('퀴즈를 절반도 못 맞힘','한 단계 줄이고 같은 단어 다시'),
  @('같은 단어를 두 번 틀림','다음 이야기에 일부러 다시 넣기'),
  @('사전에 없는 말이 필요함','지어내지 않고 표준어 그대로')
)
$yy = 122
foreach ($ru in $rules) {
  $cd = Box $s 5 486 $yy 418 62 $WHITE
  T $s $ru[0] 506 ($yy+10) 380 20 13 $TANINK -Bold | Out-Null
  T $s $ru[1] 506 ($yy+32) 380 22 16 $INK -Bold | Out-Null
  $yy += 72
}
Notes $s 'AI 할망의 판단 규칙입니다. 처음에는 20%만 섞어서 제주어 15개가 담긴 이야기라면 3개만 나옵니다. 퀴즈를 80% 이상 맞히면 40%, 60%, 80%로 올라가서 12개까지 늘어납니다. 절반도 못 맞히면 한 단계 내리고, 두 번 틀린 단어는 다음 이야기에 다시 넣습니다. 사전에 없는 말은 지어내지 않습니다.'

# ───────── 8. 옛이야기 6편 ─────────
$s = New-Slide $WHITE
Kicker $s '들려주는 옛이야기'
Title $s '제주 신화와 전설 6편, 버튼 하나로 골라요'
$tales = @(
  @('산','설문대할망','거인 할망이 치마로 흙을 날라 제주도와 한라산을 만들었어요'),
  @('바람','영등할망','바람의 신이 음력 2월에 찾아와 바다에 씨앗을 뿌려요'),
  @('농사','자청비','문도령과 사랑하고, 하늘에서 곡식 씨앗을 가져온 용감한 아이'),
  @('나라','삼성혈 이야기','땅에서 솟아난 세 사람이 바다 건너 온 공주들과 탐라를 열어요'),
  @('동물','백록담 흰 사슴','신선들이 흰 사슴을 타고 한라산 꼭대기 연못에 내려와요'),
  @('바위','외돌개 할망바위','하르방을 기다리던 할망이 바닷가에서 바위가 되었어요')
)
for ($i=0; $i -lt 6; $i++) {
  $col = $i % 3; $row = [math]::Floor($i / 3)
  $x = 56 + $col * 290; $y = 118 + $row * 178
  $cd = Box $s 5 $x $y 268 160 $TANSOFT
  $chip = Box $s 5 ($x+20) ($y+18) 64 30 $TAN '' 0.5
  $r = $chip.TextFrame.TextRange; $r.Text = $tales[$i][0]; $r.Font.Name = $FONT; $r.Font.NameFarEast = $FONT; $r.Font.Size = 14; $r.Font.Bold = -1; $r.Font.Color.RGB = (C $WHITE); $r.ParagraphFormat.Alignment = 2; $chip.TextFrame.MarginLeft = 0; $chip.TextFrame.MarginRight = 0; $chip.TextFrame.VerticalAnchor = 3
  T $s $tales[$i][1] ($x+20) ($y+60) 230 26 19 $INK -Bold | Out-Null
  T $s $tales[$i][2] ($x+20) ($y+94) 230 56 13.5 $MUTE -Spacing 1.35 | Out-Null
}
T $s '버튼에 없는 말(예: 섬, 바다, 사랑, 기다림)로 물어봐도 찾아요.  "아무거나"를 누르면 아직 안 들은 이야기 중에서 할망이 골라 줘요.' 56 478 848 40 13 $MUTE -Spacing 1.3 | Out-Null
Notes $s '지금은 제주 신화와 전설 6편이 들어 있습니다. 첫 화면에서 산, 바람, 농사, 나라, 동물, 바위 버튼 하나로 고를 수 있어요. "사랑 이야기"처럼 버튼에 없는 말로 물어봐도 찾고, "아무거나"를 누르면 아직 안 들은 이야기 중에서 무작위로 골라 줍니다.'

# ───────── 9. 제주어는 사전에서 ─────────
$s = New-Slide $SKY
Kicker $s '믿을 수 있는 제주어'
Title $s '제주어는 사전에 있는 단어만 써요'
$k = Box $s 5 56 120 300 360 $DEEP
T $s '52' 84 140 250 110 88 $WHITE -Bold | Out-Null
T $s '이야기에 쓰는 제주어 단어' 84 262 250 24 17 'D7EAF1' -Bold | Out-Null
T $s '제주학연구센터 《찾아보카 제주어 기본어휘》 초급 단어 450개 가운데서 골랐어요.' 84 300 250 90 14 'B9D9E4' -Spacing 1.4 | Out-Null
T $s '이야기 한 편에 14~17개씩 들어가요' 84 420 250 40 14 $TAN -Bold | Out-Null
$words = @(@('ᄇᆞ름','바람'),@('바당','바다'),@('하영','많이'),@('ᄒᆞᆫ디','함께'),@('할락산','한라산'),@('궤기','물고기'),@('하르방','할아버지'),@('곱닥ᄒᆞᆫ','고운'))
$OLD = 'Noto Sans KR'   # 아래아(ㆍ) 옛 글자를 한 글자로 바르게 보여 주는 글꼴
for ($i=0; $i -lt 8; $i++) {
  $col = $i % 4; $row = [math]::Floor($i / 4)
  $x = 384 + $col * 132; $y = 120 + $row * 104
  $cd = Box $s 5 $x $y 120 90 $WHITE; Shadowed $cd
  $wt = T $s $words[$i][0] $x ($y+12) 120 40 24 $TANINK -Bold -Align 2
  $wt.TextFrame.TextRange.Font.Name = $OLD; $wt.TextFrame.TextRange.Font.NameFarEast = $OLD
  T $s $words[$i][1] $x ($y+56) 120 22 14 $MUTE -Align 2 | Out-Null
}
$nb = Box $s 5 384 340 520 140 $WHITE
T $s '옛 글자 ㆍ(아래아)도 사전 그대로' 404 356 480 24 17 $SEA -Bold | Out-Null
$nt = T $s "화면에는 ᄇᆞ름, ᄒᆞᆫ디처럼 사전 표기 그대로 보여 주고, 소리로 읽을 때만 요즘 발음(보름, 혼디)으로 읽어요.`n아이가 제주어를 누르면 뜻을 알려 주고 소리로도 들려줘요." 404 388 486 84 14 $INK -Spacing 1.35
$nt.TextFrame.TextRange.Font.Name = $OLD; $nt.TextFrame.TextRange.Font.NameFarEast = $OLD
Notes $s '일반 AI는 없는 제주어를 지어낼 수 있어서, 제주학연구센터의 《찾아보카 제주어 기본어휘》 초급 단어 450개 가운데 52개만 골라 쓰게 했습니다. 이야기 한 편에 14~17개가 들어갑니다. 옛 글자 아래아도 사전 표기 그대로 보여 주고, 소리로 읽을 때만 요즘 발음으로 읽습니다.'

# ───────── 10. 시제품 ① ─────────
$s = New-Slide $WHITE
Kicker $s '시제품 화면 ①'
Title $s '이야기를 고르면, 할망이 제주어를 섞어 들려줘요'
$h1 = Framed $s 'home.jpg' 62 136 404
$h2 = Framed $s 'story.jpg' 494 136 404
Circle $s 52 126 30 $TAN '1' $WHITE 14 | Out-Null
Circle $s 484 126 30 $TAN '2' $WHITE 14 | Out-Null
T $s '첫 화면' 62 (136+$h1+20) 404 22 17 $INK -Bold | Out-Null
T $s '버튼을 누르거나 듣고 싶은 이야기를 써요. "아무거나"도 있어요.' 62 (136+$h1+46) 404 44 14 $MUTE -Spacing 1.3 | Out-Null
T $s '이야기 듣기' 494 (136+$h2+20) 404 22 17 $INK -Bold | Out-Null
T $s '제주어는 색이 달라요. 누르면 뜻을 알려 주고, 오른쪽에 AI 할망의 생각이 보여요.' 494 (136+$h2+46) 404 44 14 $MUTE -Spacing 1.3 | Out-Null
Notes $s '실제 시제품 화면입니다. 첫 화면에서 버튼을 누르거나 듣고 싶은 이야기를 쓰면 됩니다. 이야기 화면에서는 제주어가 다른 색으로 보이고, 누르면 "ᄇᆞ름은 표준어로 바람이라는 뜻이야"처럼 알려 줍니다. 오른쪽에는 AI 할망이 무엇을 찾고 어떻게 판단했는지가 그대로 보입니다. (여기서 시연을 보여 줘도 좋아요.)'

# ───────── 11. 시제품 ② ─────────
$s = New-Slide $WHITE
Kicker $s '시제품 화면 ②'
Title $s '퀴즈를 풀면, 할망이 기억하고 다음을 정해요'
$h1 = Framed $s 'quiz.jpg' 62 136 404
$h2 = Framed $s 'result.jpg' 494 136 404
Circle $s 52 126 30 $TAN '3' $WHITE 14 | Out-Null
Circle $s 484 126 30 $TAN '4' $WHITE 14 | Out-Null
T $s '제주어 퀴즈' 62 (136+$h1+20) 404 22 17 $INK -Bold | Out-Null
T $s '이야기에 나온 제주어로 2~3문제를 내요. 틀리면 정답을 다시 알려 줘요.' 62 (136+$h1+46) 404 44 14 $MUTE -Spacing 1.3 | Out-Null
T $s '마무리 "속았수다!"' 494 (136+$h2+20) 404 22 17 $INK -Bold | Out-Null
T $s '오늘 만난 제주어를 보여 주고, 결과에 따라 제주어 비율을 20%에서 40%로 바꿔요.' 494 (136+$h2+46) 404 44 14 $MUTE -Spacing 1.3 | Out-Null
Notes $s '이야기가 끝나면 이야기에 나온 제주어로 퀴즈를 냅니다. 다 맞히면 "속았수다!", 수고했다는 칭찬과 함께 오늘 만난 제주어를 보여 주고, 다음 이야기에서는 제주어를 20%에서 40%로 더 섞겠다고 스스로 정합니다. 이 기록은 다음에 다시 와도 남아 있습니다.'

# ───────── 12. 어떻게 만들었나요 ─────────
$s = New-Slide $SKY
Kicker $s '어떻게 만들었나요?'
Title $s '코딩이 처음이어도, Claude와 함께 웹 화면 하나로'
$parts = @(
  @('화면','웹 페이지 하나','인터넷 주소만 있으면 휴대폰·컴퓨터 어디서나 열려요',$SEA),
  @('머리','AI 할망 (Claude)','이야기를 찾고, 제주어를 섞을 양을 정하고, 질문에 답해요',$TAN),
  @('목록','이야기·단어 목록','옛이야기 6편과 제주어 52개. AI는 이 안에서만 꺼내 써요',$GREEN),
  @('기록','목소리와 기록','이야기를 소리로 읽고, 퀴즈 결과와 수준을 저장해요','7A4FB3')
)
$x = 56
foreach ($pt in $parts) {
  $cd = Box $s 5 $x 122 196 236 $WHITE; Shadowed $cd
  Circle $s ($x+20) 142 52 $pt[3] $pt[0] $WHITE 14 | Out-Null
  T $s $pt[1] ($x+20) 210 160 26 17 $INK -Bold | Out-Null
  T $s $pt[2] ($x+20) 244 160 100 14 $MUTE -Spacing 1.35 | Out-Null
  $x += 218
}
$sb = Box $s 5 56 380 848 100 $DEEP
T $s 'AI 연결이 안 될 때도 멈추지 않아요' 84 398 600 26 19 $WHITE -Bold | Out-Null
T $s '준비해 둔 이야기와 규칙으로 그대로 작동해서, 발표장 인터넷이 불안해도 시연할 수 있어요.' 84 432 800 30 15 'D7EAF1' | Out-Null
Notes $s '만드는 방법은 최대한 단순하게 했습니다. 웹 페이지 하나에 Claude를 AI 할망의 머리로 연결했고, 이야기와 제주어 단어는 정해 둔 목록에서만 꺼내 쓰게 했습니다. 그리고 AI 연결이 안 될 때도 준비해 둔 이야기와 규칙으로 그대로 작동하게 만들었습니다.'

# ───────── 13. 일정과 다음 단계 ─────────
$s = New-Slide $WHITE
Kicker $s '일정과 다음 단계'
Title $s '시제품은 완성, 이제 아이들과 다듬어요'
$tl = @(
  @('12/14','주제·이름·기획서',$true),@('12/14','시제품·이야기 6편',$true),@('12/17','핵심 표현 녹음',$false),
  @('12/21','아이 1~2명 써 보기',$false),@('12/22','발표·시연 준비',$false),@('12/23','최종 발표',$false)
)
$ln = $s.Shapes.AddLine(80, 186, 880, 186); $ln.Line.ForeColor.RGB = (C $SKY2); $ln.Line.Weight = 3
for ($i=0; $i -lt 6; $i++) {
  $x = 80 + $i * 160
  $done = $tl[$i][2]
  $fill = $(if ($done) { $SEA } else { $WHITE }); $line = $(if ($done) { '' } else { $SEA })
  $d = Box $s 9 ($x-12) 174 24 24 $fill $line
  if ($done) { $r = $d.TextFrame.TextRange; $r.Text = '✓'; $r.Font.Size = 12; $r.Font.Bold = -1; $r.Font.Color.RGB = (C $WHITE); $r.ParagraphFormat.Alignment = 2; $d.TextFrame.MarginLeft = 0; $d.TextFrame.MarginRight = 0; $d.TextFrame.MarginTop = 0; $d.TextFrame.MarginBottom = 0; $d.TextFrame.VerticalAnchor = 3 }
  T $s $tl[$i][0] ($x-60) 132 120 24 16 $(if ($done) { $SEA } else { $MUTE }) -Bold -Align 2 | Out-Null
  T $s $tl[$i][1] ($x-70) 210 140 44 14 $INK -Align 2 -Spacing 1.25 | Out-Null
}
$nb = Box $s 5 56 290 848 190 $TANSOFT
T $s '발표 뒤에 할 일' 80 308 400 26 19 $TANINK -Bold | Out-Null
$next = @(
  @('제주어 화자 검수','이야기와 제주어 문장을 제주어를 잘 아는 분께 확인받기'),
  @('진짜 할망 목소리','중요한 제주어는 제주 어르신 목소리로 녹음'),
  @('이야기 늘리기','제주 신화·전설을 더 모아 아이 눈높이로'),
  @('나의 단어장·부모님 알림','배운 단어 모아 보기, 가족과 함께 보기')
)
for ($i=0; $i -lt 4; $i++) {
  $col = $i % 2; $row = [math]::Floor($i / 2)
  $x = 80 + $col * 412; $y = 350 + $row * 60
  T $s $next[$i][0] $x $y 380 22 16 $INK -Bold | Out-Null
  T $s $next[$i][1] $x ($y+24) 380 22 13.5 $MUTE | Out-Null
}
Notes $s '일정입니다. 기획서와 시제품, 이야기 6편은 이미 완성했습니다. 남은 기간에는 핵심 표현을 녹음하고, 실제 아이들에게 써 보게 한 뒤 고쳐서 발표합니다. 발표 뒤에는 제주어 화자의 검수, 진짜 할망 목소리 녹음, 이야기 늘리기, 단어장과 부모님 알림을 더하려고 합니다.'

# ───────── 14. 마무리 ─────────
$s = New-Slide $DEEP
$p = Pic $s 'cover.png' 0 0 960 540.3
$ov = Box $s 1 0 0 960 540 $DEEP; $ov.Fill.Transparency = 0.3
$pn = Box $s 5 230 150 500 240 $DEEP '' 0.08; $pn.Fill.Transparency = 0.08
T $s '고맙수다!' 230 186 500 70 50 $WHITE -Bold -Align 2 | Out-Null
T $s '"고맙습니다"라는 뜻의 제주어' 230 262 500 24 16 'B9D9E4' -Align 2 | Out-Null
T $s '소도리할망  ·  이야기 들려주는 AI 할망' 230 320 500 24 16 $TAN -Bold -Align 2 | Out-Null
T $s '시제품: claude.ai/artifact/AT3KETTBP5nTDDBMSV42so' 230 350 500 20 12 'B9D9E4' -Align 2 | Out-Null
Notes $s '들어 주셔서 고맙수다! 고맙습니다라는 뜻의 제주어입니다. 사라져 가는 할망의 말을 AI 할망이 다시 들려주는 소도리할망이었습니다. 질문 있으시면 편하게 해 주세요.'

# 저장
if (Test-Path $Out) { Remove-Item $Out -Force }
$pres.SaveAs($Out, 24)
if ($PreviewDir) {
  New-Item -ItemType Directory -Force $PreviewDir | Out-Null
  for ($i=1; $i -le $pres.Slides.Count; $i++) { $pres.Slides.Item($i).Export((Join-Path $PreviewDir ("s{0:D2}.png" -f $i)), 'PNG', 1280, 720) }
}
"saved $Out ($($pres.Slides.Count) slides)"
$pres.Close(); $app.Quit()
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($app) | Out-Null
