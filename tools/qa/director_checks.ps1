param([string]$Folder="qa/导演专项", [string[]]$Cases=@('scheduler_test','perception_test','sight_acceptance','checkpoint_history','ending_order','branches','response_test','grandmother_test','gate_cycles','effects','director_props','cadence','stress'))
$ErrorActionPreference='Stop'
Set-Location (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent)
$engine="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
if ($Folder -notmatch '^qa/[\w/-]+$'){throw 'Invalid QA folder'}
New-Item -ItemType Directory -Path $folder -Force | Out-Null
$ok=$true
foreach ($case in $Cases) {
    if ($case -notmatch '^[a-z_]+$') {throw 'Invalid script name'}
    $source=if ($case.StartsWith('director_')) {"tools/qa/$case.gd"} else {"game/horror_director/tests/$case.gd"}
    if ($case -eq 'stress') {$source='game/horror_director/tests/route.gd'}
    $text=Get-Content -Raw -LiteralPath $source
    $text.Replace('res://horror_director/verification',"res://../$folder") | Set-Content -LiteralPath "$folder/$case.gd" -Encoding utf8NoBOM
    $params="--headless --path game --fixed-fps 60 --script ../$folder/$case.gd"
    if ($case -in @('gate_cycles','effects')) {$params+=' -- --director-debug --director-seed=27'}
    if ($case -eq 'stress') {$params=$params.Replace('--fixed-fps 60','--fixed-fps 20')+' -- --route=stress --director-seed=27'}
    $p=Start-Process -FilePath $engine -ArgumentList $params -WindowStyle Hidden -RedirectStandardOutput "$folder/$case.log" -RedirectStandardError "$folder/$case.err" -PassThru
    if (!$p.WaitForExit(360000)){throw "Timeout $case"}
    $p.WaitForExit()
    $status=$p.ExitCode -eq 0 -and (Get-Item "$folder/$case.err").Length -eq 0
    if(!$status){$ok=$false}
    Write-Output "$case exit=$($p.ExitCode) clean=$status"
    Get-Content "$folder/$case.log" -Tail 1
}
if(!$ok){throw 'Checks need review'}
