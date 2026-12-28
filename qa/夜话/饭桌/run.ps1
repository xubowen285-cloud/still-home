param([switch]$Television,[switch]$Risk,[switch]$Seen,[int]$Fps=30)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$exe="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$flags='--night-test --meal-only'
$name='bowl'
if($Television){$flags+=' --short'; $name='television'}
if($Risk){$flags+=' --meal-risk';$name+='-retry'}
if($Seen){$flags+=' --meal-seen';$name+='-seen'}
$name+="-$Fps"
$proc=Start-Process -FilePath $exe -WorkingDirectory $root -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot/$name.log" -RedirectStandardError "$PSScriptRoot/$name.err" -ArgumentList "--headless --path game --fixed-fps $Fps -- $flags" -PassThru
if(!$proc.WaitForExit(150000)){throw '测试超时'}
Get-Content "$PSScriptRoot/$name.err" -First 10
Get-Content "$PSScriptRoot/$name.log" -Tail 16
if($proc.ExitCode -ne 0 -or (Get-Item "$PSScriptRoot/$name.err").Length -ne 0 -or !(Select-String -LiteralPath "$PSScriptRoot/$name.log" -SimpleMatch 'PASS chapters 2+3')){throw '测试未通过'}
