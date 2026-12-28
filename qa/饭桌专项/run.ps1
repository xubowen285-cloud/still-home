$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Join-Path $PSScriptRoot '../..')
$exe="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$proc=Start-Process -FilePath $exe -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot/check.log" -RedirectStandardError "$PSScriptRoot/check.err" -ArgumentList '--headless --path game --fixed-fps 30 --script ../tools/qa/meal_check.gd' -PassThru
if(!$proc.WaitForExit(45000)){throw '饭桌专项超时'}
Get-Content "$PSScriptRoot/check.err" -First 12
Get-Content "$PSScriptRoot/check.log" -Tail 3
if($proc.ExitCode -ne 0 -or (Get-Item "$PSScriptRoot/check.err").Length -ne 0){throw '饭桌专项失败'}
