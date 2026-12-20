# Renders each theme HTML board in design/themes to a PNG in design/output (2x resolution).
param([string]$Only = "")
$edge = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$out = Join-Path $root "output"
New-Item -ItemType Directory -Force $out | Out-Null
$profileDir = Join-Path $env:TEMP "kashayam-render-profile"
Get-ChildItem (Join-Path $root "themes") -Filter "theme*.html" | Where-Object { $_.Name -like "*$Only*" } | ForEach-Object {
  $png = Join-Path $out ($_.BaseName + ".png")
  $url = "file:///" + ($_.FullName -replace '\\', '/')
  & $edge --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$profileDir" --force-device-scale-factor=2 --window-size=1760,1090 --virtual-time-budget=8000 --screenshot="$png" $url 2>$null | Out-Null
  Start-Sleep -Milliseconds 300
  if (Test-Path $png) { "{0} -> {1} KB" -f $_.Name, [math]::Round((Get-Item $png).Length / 1KB) } else { "FAILED: $($_.Name)" }
}
