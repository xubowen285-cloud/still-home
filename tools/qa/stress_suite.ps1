param([string[]]$Cases=@('watch','gate','menus','reload'))
$ErrorActionPreference='Stop'
Set-Location (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent)
$engine="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$dir='qa/极限专项'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$success=$true
foreach ($name in $Cases) {
    $rate=24
    $extra='--director-seed=27'
    if($name -eq 'watch'){$rate=10; $extra+=' --route=stress'}
    elseif ($name -eq 'gate'){$rate=60; $extra+=' --director-debug'}
    elseif ($name -notin @('menus','reload')){throw 'Unknown case'}
    $params="--headless --path game --fixed-fps $rate --log-file ../$dir/$name.engine.log --script ../tools/qa/stress_$name.gd -- $extra"
    $proc=Start-Process -FilePath $engine -ArgumentList $params -WindowStyle Hidden -RedirectStandardOutput "$dir/$name.log" -RedirectStandardError "$dir/$name.err" -PassThru
    if (!$proc.WaitForExit(600000)){throw "Timeout $name"}
    $proc.WaitForExit()
    $status=$proc.ExitCode -eq 0 -and (Get-Item "$dir/$name.err").Length -eq 0 -and !(Select-String -LiteralPath "$dir/$name.log" -Pattern '^FAIL') -and (Select-String -LiteralPath "$dir/$name.log" -Pattern '^ISOLATED')
    if(!$status){$success=$false}
    Write-Output "$name exit=$($proc.ExitCode) clean=$status"
    Get-Content "$dir/$name.log" -Tail 1
}
if(!$success){throw 'Review stress results'}
