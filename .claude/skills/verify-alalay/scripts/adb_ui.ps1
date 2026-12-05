# verify-alalay Android lane: read and tap Alalay's UI through uiautomator.
#   List labels:   .\.claude\skills\verify-alalay\scripts\adb_ui.ps1 -Serial <s>
#   Tap a label:   ... -Serial <s> -Tap 'Susunod'          (exact text/content-desc,
#                  or the first line of a multi-line content-desc; last match wins)
#   Type text:     ... -Serial <s> -Field 0 -Text 'Nasaan ang salamin ko?'
#                  (-Field n = n-th text box on screen; listed as field:n)
#   Wait for one:  ... -Serial <s> -WaitFor 'Hakbang 2 sa 8' [-Timeout 15]
#   Evidence:      ... -Serial <s> -Shot build/verify-alalay/<run>/<step>  (writes .png + .ui.xml)
param(
  [Parameter(Mandatory)] [string] $Serial,
  [string] $Tap,
  [string] $Text,
  [string] $WaitFor,
  [int] $Timeout = 15,
  [string] $Shot,
  # Text fields carry no text/content-desc in the dump (the label is a hint,
  # which uiautomator omits), so address them by on-screen order, from 0.
  [int] $Field = -1
)
$ErrorActionPreference = 'Stop'

function Get-Nodes {
  # A failed dump (mid-transition: "null root node") must not leave the
  # previous screen's file behind to match against.
  adb -s $Serial shell rm -f /sdcard/alalay-ui.xml
  # PowerShell 5.1 turns native stderr into a terminating error under Stop.
  $dump = & { $ErrorActionPreference = 'Continue'; adb -s $Serial shell uiautomator dump /sdcard/alalay-ui.xml 2>&1 }
  if ("$dump" -notmatch 'dumped to') { return }
  $xml = [xml](adb -s $Serial exec-out cat /sdcard/alalay-ui.xml)
  $fieldIndex = 0
  foreach ($n in $xml.SelectNodes('//node')) {
    $labels = @(@($n.text, $n.'content-desc') | Where-Object { $_ })
    if ($n.class -eq 'android.widget.EditText') { $labels += "field:$fieldIndex"; $fieldIndex++ }
    if (-not $labels) { continue }
    $b = [regex]::Match($n.bounds, '\[(\d+),(\d+)\]\[(\d+),(\d+)\]')
    [pscustomobject]@{
      Label   = ($labels -join ' / ')
      Names   = $labels + @($labels | ForEach-Object { ($_ -split "`n")[0] })
      Enabled = $n.enabled
      X = ([int]$b.Groups[1].Value + [int]$b.Groups[3].Value) / 2
      Y = ([int]$b.Groups[2].Value + [int]$b.Groups[4].Value) / 2
    }
  }
}

function Find-Node($label) { Get-Nodes | Where-Object { $_.Names -contains $label } | Select-Object -Last 1 }

# uiautomator lists only on-screen nodes: swipe the page up and retry.
function Find-NodeScrolling($label) {
  $size = [regex]::Match((adb -s $Serial shell wm size), '(\d+)x(\d+)')
  $w = [int]$size.Groups[1].Value; $h = [int]$size.Groups[2].Value
  for ($i = 0; $i -le 4; $i++) {
    $node = Find-Node $label
    if ($node) { return $node }
    adb -s $Serial shell input swipe ([int]($w / 2)) ([int]($h * 0.65)) ([int]($w / 2)) ([int]($h * 0.35)) 300
    Start-Sleep -Milliseconds 500
  }
}

if ($WaitFor) {
  $end = (Get-Date).AddSeconds($Timeout)
  while (-not (Find-Node $WaitFor)) {
    if ((Get-Date) -gt $end) { throw "Timed out after ${Timeout}s waiting for '$WaitFor'" }
    Start-Sleep -Milliseconds 700
  }
  "FOUND  $WaitFor"
}
if ($Field -ge 0) { $Tap = "field:$Field" }
if ($Tap) {
  $node = Find-NodeScrolling $Tap
  if (-not $node) { throw "No node labelled '$Tap', even after scrolling. Run without -Tap to list labels." }
  adb -s $Serial shell input tap ([int]$node.X) ([int]$node.Y)
  "TAPPED $Tap at $([int]$node.X),$([int]$node.Y) enabled=$($node.Enabled)"
  if ($Text) {
    Start-Sleep -Milliseconds 600
    # input text needs %s for spaces; strip characters adb's shell would eat.
    $escaped = ($Text -replace '[\\"''`$&|;<>()]', '') -replace ' ', '%s'
    adb -s $Serial shell input text $escaped
    "TYPED  $Text"
  }
}
if ($Shot) {
  New-Item -ItemType Directory -Force (Split-Path $Shot) | Out-Null
  adb -s $Serial shell screencap -p /sdcard/alalay.png
  adb -s $Serial pull /sdcard/alalay.png "$Shot.png" | Out-Null
  adb -s $Serial shell uiautomator dump /sdcard/alalay-ui.xml | Out-Null
  adb -s $Serial pull /sdcard/alalay-ui.xml "$Shot.ui.xml" | Out-Null
  "SHOT   $Shot.png $Shot.ui.xml"
}
if (-not ($Tap -or $WaitFor -or $Shot)) {
  Get-Nodes | ForEach-Object { '{0,5},{1,-5} {2} {3}' -f [int]$_.X, [int]$_.Y, ($(if ($_.Enabled -eq 'true') { ' ' } else { 'x' })), ($_.Label -replace "`n", ' \n ') }
}
