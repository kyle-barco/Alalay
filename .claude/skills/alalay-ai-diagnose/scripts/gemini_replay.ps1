# Checks the Gemini key and model from this PC and times one intent request
# (JSON schema) and one everyday request, like Lai sends them. The key goes
# only in the x-goog-api-key header and is never printed.
param([string]$Root = (Get-Location).Path, [int]$Rounds = 1)
$ErrorActionPreference = 'Stop'

$key = [string]((Get-Content (Join-Path $Root 'secrets.json') -Raw | ConvertFrom-Json).GEMINI_API_KEY)
if (-not $key) { Write-Output 'GEMINI_API_KEY is empty in secrets.json'; exit 1 }
$cfg = Get-Content (Join-Path $Root 'lib\config\app_config.dart') -Raw
$model = [regex]::Match($cfg, "geminiModel\s*=\s*'([^']+)'").Groups[1].Value
$base = 'https://generativelanguage.googleapis.com/v1beta'
$headers = @{ 'x-goog-api-key' = $key }

function Invoke-Gemini([string]$label, [string]$method, [string]$uri, [string]$body) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  try {
    $req = @{ UseBasicParsing = $true; Method = $method; Uri = $uri; Headers = $headers; TimeoutSec = 30 }
    if ($body) { $req.ContentType = 'application/json; charset=utf-8'; $req.Body = [Text.Encoding]::UTF8.GetBytes($body) }
    $r = Invoke-WebRequest @req
    $text = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
    Write-Host ("{0}: HTTP {1} in {2} ms" -f $label, $r.StatusCode, $sw.ElapsedMilliseconds)
    return $text
  } catch {
    $resp = $_.Exception.Response
    $code = if ($resp) { [int]$resp.StatusCode } else { 'no response' }
    Write-Host ("{0}: ERROR {1} in {2} ms" -f $label, $code, $sw.ElapsedMilliseconds)
    if ($resp) {
      try {
        $err = ((New-Object IO.StreamReader($resp.GetResponseStream())).ReadToEnd() | ConvertFrom-Json).error
        Write-Host ("  status={0} reason={1}" -f $err.status, (($err.details | ForEach-Object { $_.reason }) -join ','))
      } catch {}
    } else { Write-Host ("  {0}" -f $_.Exception.Message) }
    return $null
  }
}

Write-Output "Model in AppConfig: $model (app timeout 8 s)"
$null = Invoke-Gemini 'GET model' 'GET' "$base/models/$model" $null
$list = Invoke-Gemini 'GET model list' 'GET' "$base/models?pageSize=200" $null
if ($list) { Write-Output ('  flash models: ' + ((($list | ConvertFrom-Json).models.name -match 'flash') -join ', ')) }

$nullable = @{ type = 'STRING'; nullable = $true }
$schema = @{
  type = 'OBJECT'
  properties = @{
    intent = @{ type = 'STRING'; format = 'enum'; enum = @('save_item_location', 'recall', 'set_reminder', 'everyday_question', 'medical_advice', 'urgent', 'unknown') }
    item = $nullable; place = $nullable; datetime = $nullable; originalText = @{ type = 'STRING' }
  }
  required = @('intent', 'originalText')
  propertyOrdering = @('intent', 'item', 'place', 'datetime', 'originalText')
}
$intentBody = @{
  systemInstruction = @{ parts = @(@{ text = 'You convert one spoken sentence from a Filipino senior into JSON for a memory-support app. A general question that is not about the senior''s saved things is intent "everyday_question". If unsure, use "unknown".' }) }
  contents = @(@{ role = 'user'; parts = @(@{ text = "Ngayon: Sunday, 2026-12-06T10:00:00+08:00 (Asia/Manila)`nSinabi ngayon: `"Ano ang kabisera ng Japan?`"" }) })
  generationConfig = @{ temperature = 0; responseMimeType = 'application/json'; responseSchema = $schema }
} | ConvertTo-Json -Depth 20
$replyBody = @{
  systemInstruction = @{ parts = @(@{ text = 'You are Lai, a kind helper for a Filipino senior. Reply in simple everyday Filipino, with ''po'', in at most three short sentences. No lists, no markdown, no emoji: the reply is read aloud.' }) }
  contents = @(@{ role = 'user'; parts = @(@{ text = 'Ano ang kabisera ng Japan?' }) })
  generationConfig = @{ temperature = 0 }
} | ConvertTo-Json -Depth 20

for ($i = 1; $i -le $Rounds; $i++) {
  foreach ($pair in @(@('intent', $intentBody), @('everyday', $replyBody))) {
    $res = Invoke-Gemini "POST $($pair[0]) #$i" 'POST' "$base/models/${model}:generateContent" $pair[1]
    if ($res) {
      $text = (($res | ConvertFrom-Json).candidates[0].content.parts | ForEach-Object { $_.text }) -join ''
      $po = if ($pair[0] -eq 'everyday') { " | has 'po': " + ($text -match '\b(po|opo)\b') } else { '' }
      Write-Output ("  text: {0}{1}" -f ($text -replace '\s+', ' '), $po)
    }
  }
}
