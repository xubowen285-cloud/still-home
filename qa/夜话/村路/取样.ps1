param([string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$game=(Resolve-Path (Join-Path $PSScriptRoot '../../../game')).Path
foreach ($slot in 'route','escape','collision') {
    $probe=Join-Path $PSScriptRoot '取样.gd'
    $flags='-- --walk-test --village'
    if ($slot -eq 'escape') {$flags+=' --escape'}
    if ($slot -eq 'collision') {
        $probe=(Resolve-Path (Join-Path $PSScriptRoot '../../../tools/qa/cover_routes.gd')).Path
        $flags=''
    }
    $log=Join-Path $PSScriptRoot "$slot.log"; $errors=Join-Path $PSScriptRoot "$slot.err"
    $process=Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$game`" --fixed-fps 60 --script `"$probe`" $flags" -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $errors -PassThru
    if(-not $process.WaitForExit(150000)){Stop-Process -Id $process.Id;throw 'timed out'}
    Get-Content $log | Where-Object {$_ -match '^MAP DATA|^PASS MAP|^PASS route|^MAP SAMPLES|^FAIL|^Cover routes'} | Select-Object -First 10
    if($process.ExitCode -ne 0 -or (Get-Item $errors).Length -gt 0 -or -not (Select-String -Path $log -Pattern '^PASS route=|^Cover routes: .* 0 failures' -Quiet)){Get-Content $errors -First 12;throw "Check $slot.err and $slot.log"}
}
