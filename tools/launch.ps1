param([string]$Tag="run", [string]$Options="--windowed --position -3100,-3100 --resolution 1280x720",[string]$Exe="")
$ErrorActionPreference="Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
if(!$Exe){$Exe="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"; $Options="--path game $Options"}
$p=Start-Process -FilePath $Exe -WindowStyle Hidden -ArgumentList $Options -RedirectStandardOutput "qa/$Tag.log" -RedirectStandardError "qa/$Tag.err" -PassThru
$p.Id | Set-Content "qa/$Tag.pid"
$p.Id
