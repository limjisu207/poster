# 오름 감귤연구소 · AI 추천 로컬 테스트 서버
#
#   실행: powershell -ExecutionPolicy Bypass -File test-server/server.ps1
#   주소: http://localhost:8790/app.html
#
# 하는 일
#   1) 프로젝트 파일(app.html, oreums.json, img …)을 그대로 보여 줌
#   2) POST /api/recommend (추천·글쓰기), POST /api/chat (대화창 챗봇) 으로 온 요청을 test-server/queue/requests/<id>.json 에 저장
#   3) "AI 역할" 하위 에이전트가 queue/responses/<id>.json 에 답을 쓰면 그 답을 앱에 돌려줌
#   4) TimeoutSec 안에 답이 없으면 504를 돌려줌 → 앱은 규칙 추천을 대신 보여 줌
#
# 가입·로그인과 '내 기록'은 Supabase로 옮겼습니다 (supabase/schema.sql, config.js의 supabase).
# 이 서버는 내 컴퓨터(localhost)에서만 열립니다. API 키는 쓰지 않습니다.
param([int]$Port = 8790, [int]$TimeoutSec = 170)

$ErrorActionPreference = 'Stop'
$Root  = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$Queue = Join-Path $PSScriptRoot 'queue'
$ReqDir = Join-Path $Queue 'requests'; $ResDir = Join-Path $Queue 'responses'; $DoneDir = Join-Path $Queue 'done'
foreach ($d in @($ReqDir, $ResDir, $DoneDir)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
$utf8 = New-Object System.Text.UTF8Encoding($false)

$types = @{ '.html'='text/html; charset=utf-8'; '.css'='text/css; charset=utf-8'; '.js'='application/javascript; charset=utf-8';
  '.json'='application/json; charset=utf-8'; '.md'='text/plain; charset=utf-8'; '.png'='image/png'; '.jpg'='image/jpeg';
  '.webp'='image/webp'; '.svg'='image/svg+xml'; '.ico'='image/x-icon'; '.mp4'='video/mp4'; '.wav'='audio/wav' }

function Send-Bytes($ctx, [int]$code, [string]$type, [byte[]]$bytes) {
  try {
    $ctx.Response.StatusCode = $code
    $ctx.Response.ContentType = $type
    $ctx.Response.Headers['Cache-Control'] = 'no-store'
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  } catch { Write-Host "send error: $_" } finally { $ctx.Response.Close() }
}
function Send-Json($ctx, [int]$code, [string]$json) { Send-Bytes $ctx $code 'application/json; charset=utf-8' $utf8.GetBytes($json) }

function Handle-Static($ctx) {
  $rel = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
  if ($rel -eq '') { $rel = 'app.html' }
  $full = [IO.Path]::GetFullPath((Join-Path $Root $rel))
  # 프로젝트 밖, 대기열 폴더, 숨김 폴더(.git, .claude), 비밀 설정 파일은 보여 주지 않음
  # test-server 폴더(서버 코드, 대기열)는 통째로 보여 주지 않음. Windows 파일 이름은 대소문자를 가리지 않으므로 비교도 똑같이
  $ic = [StringComparison]::OrdinalIgnoreCase
  $blocked = (-not $full.StartsWith($Root, $ic)) -or $full.StartsWith($PSScriptRoot, $ic) -or ($rel -match '(^|/)\.') -or ($rel -match '오늘뭐먹지/config\.js$') -or ($rel -match '\.env$')
  if ($blocked -or -not (Test-Path -LiteralPath $full -PathType Leaf)) { Send-Bytes $ctx 404 'text/plain' $utf8.GetBytes('not found'); return 404 }
  $ext = [IO.Path]::GetExtension($full).ToLower()
  $type = $(if ($types.ContainsKey($ext)) { $types[$ext] } else { 'application/octet-stream' })
  Send-Bytes $ctx 200 $type ([IO.File]::ReadAllBytes($full)); return 200
}

$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://localhost:$Port/")
$l.Start()
Write-Host "AI 추천 테스트 서버: http://localhost:$Port/app.html"
Write-Host "대기열: $Queue"

$pending = New-Object System.Collections.ArrayList   # 답을 기다리는 API 요청
$next = $l.GetContextAsync()
while ($l.IsListening) {
  # 1) 새 요청이 있으면 받기 (최대 0.3초 기다림)
  if ($next.Wait(300)) {
    $ctx = $next.Result; $next = $l.GetContextAsync()
    $path = $ctx.Request.Url.AbsolutePath
    try {
      if (($path -eq '/api/recommend' -or $path -eq '/api/chat') -and $ctx.Request.HttpMethod -eq 'POST') {
        $sr = New-Object IO.StreamReader($ctx.Request.InputStream, $utf8); $body = $sr.ReadToEnd(); $sr.Close()
        try { $null = $body | ConvertFrom-Json } catch { Send-Json $ctx 400 '{"error":"bad json"}'; Write-Host "400 $path"; continue }
        $id = $(if ($path -eq '/api/chat') { 'chat-' } else { '' }) + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + ([guid]::NewGuid().ToString('N').Substring(0, 6))
        $tmp = Join-Path $ReqDir "$id.tmp"
        [IO.File]::WriteAllText($tmp, $body, $utf8)
        Move-Item -LiteralPath $tmp -Destination (Join-Path $ReqDir "$id.json")   # 다 쓴 뒤에 이름을 바꿔, 반쯤 쓴 파일을 읽지 않게 함
        [void]$pending.Add(@{ id = $id; ctx = $ctx; t = Get-Date })
        Write-Host "요청 받음 $id → AI 역할 에이전트를 기다리는 중"
      } elseif ($path -eq '/api/health') {
        Send-Json $ctx 200 ('{"ok":true,"waiting":' + (@(Get-ChildItem -LiteralPath $ReqDir -Filter *.json).Count) + '}')
      } else {
        $code = Handle-Static $ctx
        if ($code -ne 200) { Write-Host "$code $path" }
      }
    } catch { Write-Host "error: $_"; try { $ctx.Response.Abort() } catch {} }
  }

  # 2) 기다리는 요청마다 답이 왔는지 확인
  for ($i = $pending.Count - 1; $i -ge 0; $i--) {
    $p = $pending[$i]
    $resFile = Join-Path $ResDir "$($p.id).json"
    if (Test-Path -LiteralPath $resFile) {
      Start-Sleep -Milliseconds 150
      $json = [IO.File]::ReadAllText($resFile, $utf8)
      Send-Json $p.ctx 200 $json
      Move-Item -LiteralPath $resFile -Destination (Join-Path $DoneDir "$($p.id).response.json") -Force
      $reqFile = Join-Path $ReqDir "$($p.id).json"
      if (Test-Path -LiteralPath $reqFile) { Move-Item -LiteralPath $reqFile -Destination (Join-Path $DoneDir "$($p.id).request.json") -Force }
      Write-Host ("답 보냄 {0} ({1:N0}초)" -f $p.id, ((Get-Date) - $p.t).TotalSeconds)
      $pending.RemoveAt($i)
    } elseif (((Get-Date) - $p.t).TotalSeconds -gt $TimeoutSec) {
      Send-Json $p.ctx 504 '{"error":"timeout"}'
      $reqFile = Join-Path $ReqDir "$($p.id).json"
      if (Test-Path -LiteralPath $reqFile) { Move-Item -LiteralPath $reqFile -Destination (Join-Path $DoneDir "$($p.id).timeout.json") -Force }
      Write-Host "시간 초과 $($p.id)"
      $pending.RemoveAt($i)
    }
  }
}
