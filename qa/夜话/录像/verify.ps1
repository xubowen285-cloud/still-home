param([string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$game=(Resolve-Path (Join-Path $PSScriptRoot '../../../game')).Path
$probe=(Join-Path $PSScriptRoot 'probe.gd')
$log=(Join-Path $PSScriptRoot 'probe.log'); $errors=(Join-Path $PSScriptRoot 'probe.err')
$process=Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$game`" --fixed-fps 30 --script `"$probe`"" -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $errors -PassThru
if(-not $process.WaitForExit(80000)){Stop-Process -Id $process.Id;throw 'timed out'}
Get-Content $log | Where-Object {$_ -match 'RESULT|ROUTE|FAIL'} | Select-Object -First 10
if($process.ExitCode -ne 0 -or (Get-Item $errors).Length -gt 0 -or -not (Select-String -Path $log -Pattern '^RESULT checks=\d+ failed=0$' -Quiet)){Get-Content $errors -First 12;throw 'Check probe.err and probe.log'}
foreach($fps in 30,60){
    $slot=if ($fps -eq 30){'walk'}else{'walk_short'}
    $flags=if ($fps -eq 30){'--night-test --tape --full'}else{'--night-test --tape --full --short'}
    $probe=Join-Path $PSScriptRoot 'walk.gd'
    $log=Join-Path $PSScriptRoot "$slot.log"; $errors=Join-Path $PSScriptRoot "$slot.err"
    $process=Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$game`" --fixed-fps $fps --script `"$probe`" -- $flags" -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $errors -PassThru
    if(-not $process.WaitForExit(150000)){Stop-Process -Id $process.Id;throw 'timed out'}
    Get-Content $log | Where-Object {$_ -match 'PASS|FAIL'} | Select-Object -First 10
    if($process.ExitCode -ne 0 -or (Get-Item $errors).Length -gt 0 -or -not (Select-String -Path $log -Pattern '^PASS NIGHT' -Quiet)){Get-Content $errors -First 12;throw "Check $slot.err and $slot.log"}
}
