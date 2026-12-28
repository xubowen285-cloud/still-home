param([ValidateSet('shortcut','memorial','return','stress','effects')][string]$Route='shortcut',[int]$Seed=27,[int]$Fps=30,[switch]$Render,[switch]$Movie,[string]$Size='1280x720')
$ErrorActionPreference='Stop'
$base=(Resolve-Path "$PSScriptRoot/../..").Path
$exe="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$opts="--path game --fixed-fps $Fps --quit-after 100000 --headless"
if($Render -or $Movie){$opts="--path game --fixed-fps $Fps --quit-after 12000 --windowed --resolution $Size --position -3400,-3400 --disable-vsync"}
if($Movie){$opts+=" --write-movie ../qa/horror_director/$Route.avi"}
$script=if($Route -eq 'effects'){'effects'}else{'route'}
$opts+=" --script res://horror_director/tests/$script.gd -- --director-debug --route=$Route --director-seed=$Seed"
$p=Start-Process -FilePath $exe -WorkingDirectory $base -ArgumentList $opts -RedirectStandardOutput "$PSScriptRoot/$Route.log" -RedirectStandardError "$PSScriptRoot/$Route.err" -PassThru -WindowStyle Hidden
$p.Id
