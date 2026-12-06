# Reports whether the Gemini key from secrets.json was compiled into the
# Android APKs and the web build. Prints only True/False, never the key.
# control = the Gemini host string, proving the scan can see strings at all.
param([string]$Root = (Get-Location).Path)
$ErrorActionPreference = 'Stop'

$secrets = Join-Path $Root 'secrets.json'
if (-not (Test-Path $secrets)) { Write-Output 'secrets.json not found'; exit 1 }
$key = [string]((Get-Content $secrets -Raw | ConvertFrom-Json).GEMINI_API_KEY)
if ($key.Length -lt 12) { Write-Output "GEMINI_API_KEY empty or short (length $($key.Length))"; exit 1 }
$needle = $key.Substring(0, 12)
$control = 'generativelanguage.googleapis.com'
Write-Output ("secrets.json key: length={0} prefix={1}" -f $key.Length, $key.Substring(0, 3))

$newestLib = (Get-ChildItem (Join-Path $Root 'lib') -Recurse -Filter *.dart |
  Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime

function Test-Text([string]$text) {
  '  control={0} key={1}' -f $text.Contains($control), $text.Contains($needle)
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$apks = Get-ChildItem (Join-Path $Root 'build\app\outputs\flutter-apk\*.apk') -ErrorAction SilentlyContinue
foreach ($apk in $apks) {
  $stale = if ($apk.LastWriteTime -lt $newestLib) { ' (older than lib/)' } else { '' }
  Write-Output ("{0}  {1:yyyy-MM-dd HH:mm}{2}" -f $apk.Name, $apk.LastWriteTime, $stale)
  $zip = [IO.Compression.ZipFile]::OpenRead($apk.FullName)
  try {
    foreach ($e in $zip.Entries | Where-Object { $_.FullName -match 'kernel_blob\.bin$|arm64-v8a/libapp\.so$' }) {
      $ms = New-Object IO.MemoryStream
      $s = $e.Open(); $s.CopyTo($ms); $s.Close()
      Write-Output ("  {0}:" -f $e.FullName)
      Write-Output (Test-Text ([Text.Encoding]::ASCII.GetString($ms.ToArray())))
    }
  } finally { $zip.Dispose() }
}

$web = Join-Path $Root 'build\web\main.dart.js'
if (Test-Path $web) {
  Write-Output ("build/web/main.dart.js  {0:yyyy-MM-dd HH:mm} (web skips Gemini by design)" -f (Get-Item $web).LastWriteTime)
  Write-Output (Test-Text (Get-Content $web -Raw))
}
if (-not $apks -and -not (Test-Path $web)) { Write-Output 'No builds found.' }
