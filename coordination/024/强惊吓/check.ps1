param([switch]$Slow)
$engine="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$game=(Resolve-Path -LiteralPath "$PSScriptRoot/../../../game").Path
$log=if($Slow){"$PSScriptRoot/check24.log"}else{"$PSScriptRoot/check60.log"}
$options=if($Slow){@('--','--24')}else{@()}
& $engine --headless --audio-driver Dummy --path $game --quit-after 100 --log-file $log --script "$PSScriptRoot/check.gd" @options 2>&1 | Out-Null
$rc=$LASTEXITCODE
Get-Content -LiteralPath $log | Select-String 'ERROR|^FAIL|WARNING|^BOUND|^CASE|^RESULT' | Select-Object -First 16 | ForEach-Object {$_.Line}
if($rc -ne 0 -or (Select-String -Quiet -LiteralPath $log -CaseSensitive -Pattern 'ERROR|^FAIL') -or !(Select-String -Quiet -LiteralPath $log -Pattern '^RESULT .*failed=0')){exit 1}
