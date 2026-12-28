param([switch]$Slow,[switch]$Main)
$engine="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$project=(Resolve-Path -LiteralPath "$PSScriptRoot/../../../game").Path
$log=if($Main){"$PSScriptRoot/main.log"}elseif($Slow){"$PSScriptRoot/check24.log"}else{"$PSScriptRoot/check.log"}
$launchArgs=if($Main){@("--","--main")}elseif($Slow){@("--","--slow")}else{@()}
& $engine --headless --audio-driver Dummy --path $project --log-file $log --script "$PSScriptRoot/check.gd" @launchArgs 2>&1 | Out-Null
$rc=$LASTEXITCODE
Get-Content -LiteralPath $log | Select-String 'ERROR|WARNING|SHOCK|PHONE starts|RESULT|^FAIL|CHAPTER|PASS|METRIC' | Select-Object -First 42
if($rc -ne 0 -or (Select-String -Quiet -LiteralPath $log -Pattern 'ERROR|^FAIL') -or !(Select-String -Quiet -LiteralPath $log -Pattern 'RESULT ticks=')){exit 1}


