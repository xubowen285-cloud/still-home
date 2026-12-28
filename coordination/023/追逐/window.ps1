param([Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Tag)
$ErrorActionPreference='Stop'
$out=Join-Path $PSScriptRoot $Tag
$game=(Resolve-Path -LiteralPath "$PSScriptRoot/../../../game").Path
New-Item -ItemType Directory -Path $out | Out-Null
$godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$files=@("$PSScriptRoot/window.gd","$PSScriptRoot/probe.gd","$game/main.gd","$game/secret_call.gd","$game/stride.gd","$game/collision.gd","$game/stalk_map.gd","$game/village.gd")
$before=Get-FileHash -LiteralPath $files
$before | Select-Object Path,Hash | Export-Csv -LiteralPath "$out/source.csv" -NoTypeInformation
$arguments="--headless --audio-driver Dummy --path `"$game`" --fixed-fps 60 --quit-after 50000 --log-file `"$out/engine.log`" --script `"$PSScriptRoot/window.gd`" -- --night-test --low 60 250,350,400,550 $Tag 0"
$p=Start-Process -FilePath $godot -ArgumentList $arguments -WindowStyle Hidden -RedirectStandardOutput "$out/events.log" -RedirectStandardError "$out/stderr.log" -Wait -PassThru
Select-String -Path "$out/events.log" -Pattern '^(FAIL|WINDOW|FALLBACK|DONE)' | ForEach-Object Line
Get-Content "$out/stderr.log" -TotalCount 5
if(Compare-Object $before (Get-FileHash -LiteralPath $files) -Property Hash){throw 'Sources changed during run'}
if($p.ExitCode -ne 0 -or !(Select-String -Path "$out/events.log" -Pattern '^DONE ' -Quiet) -or (Select-String -Path "$out/stderr.log" -Pattern 'ERROR:' -Quiet)){throw 'Window probe failed'}
