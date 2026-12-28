param([string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
& $Godot --headless --path $root --log-file "$root/check.log" -s res://check.gd --quit-after 200 *> "$root/check.txt"
$code=$LASTEXITCODE
Get-Content "$root/check.txt" | Where-Object {$_ -cmatch 'ERROR:|WARNING:|FAIL |RESULT|at:|open=true|warm ms'} | Select-Object -First 12
if ($code -ne 0 -or (Get-Content "$root/check.txt" -Raw) -notmatch 'RESULT checks=\d+ failed=0') { throw 'Facade test failed' }
