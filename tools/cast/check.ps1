param([switch]$World,[switch]$Headless,[string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$argv = @('--windowed','--position','-4000,-4000','--resolution','1024x768','--path','game','-s','../tools/cast/check.gd')
if ($Headless) {$argv=@('--headless')+$argv}
if ($World) {$argv+=@('--','--world')}
$log = Join-Path $PSScriptRoot 'log.txt'
$errlog = Join-Path $PSScriptRoot 'errors.txt'
$proc = Start-Process -FilePath $Godot -ArgumentList $argv -WorkingDirectory $repo -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput $log -RedirectStandardError $errlog
Get-Content -LiteralPath $log | Select-Object -First 14 -Last 4
if ($proc.ExitCode -ne 0 -or (Get-Content -LiteralPath $errlog | Select-String 'ERROR:')) {
    Get-Content -LiteralPath $errlog | Select-Object -First 15
    throw 'Cast animation test failed'
}

