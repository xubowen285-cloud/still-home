param([string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference = 'Stop'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "../../../../game/village_trees.gd") -Destination (Join-Path $PSScriptRoot "village_trees.gd") -Force
$out=Join-Path $PSScriptRoot 'trees-console.txt'
& $Godot --headless --path $PSScriptRoot --log-file "$PSScriptRoot/trees.log" -s res://trees.gd --quit-after 300 *> $out
$status=$LASTEXITCODE
Get-Content -LiteralPath $out | Select-Object -First 18
$text=Get-Content -LiteralPath $out -Raw
if ($status -ne 0 -or $text -cmatch 'ERROR:' -or $text -notmatch 'RESULT errors=0') {throw "Village trees check failed. See $out"}

