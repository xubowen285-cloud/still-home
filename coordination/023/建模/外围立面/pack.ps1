param([string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
& $Godot --headless --path $root --log-file "$root/pack.log" -s res://pack.gd --quit-after 300 *> "$root/pack.txt"
if ($LASTEXITCODE -ne 0 -or (Get-Content "$root/pack.txt" -Raw) -notmatch 'pack status 0 meshes 12') {Get-Content "$root/pack.txt" -Tail 8;throw 'Facade packing failed'}
Get-Content "$root/pack.txt" -Tail 3
Copy-Item -LiteralPath "$root/outer_houses.res" -Destination "$root/../../../../game/facades/outer_houses.res" -Force
