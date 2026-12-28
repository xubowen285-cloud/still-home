param([switch]$Headless)
$godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$argv=@('--windowed','--position','-4000,-4000','--resolution','960x540','--path','game','-s','../tools/supper/check.gd','--','--supper-test')
if($Headless){$argv=@('--headless')+$argv}
$proc=Start-Process -FilePath $godot -ArgumentList $argv -WorkingDirectory (Resolve-Path "$PSScriptRoot/../..") -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput "$PSScriptRoot/run.log" -RedirectStandardError "$PSScriptRoot/err.log"
Get-Content "$PSScriptRoot/run.log" -Encoding utf8 | Select-Object -Last 14
Get-Content "$PSScriptRoot/err.log" -Encoding utf8 | Select-Object -First 25
if ($proc.ExitCode -ne 0 -or (Select-String -Path "$PSScriptRoot/err.log" 'ERROR:')) {throw 'supper test failed'}
