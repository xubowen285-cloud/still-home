param([switch]$Pack, [string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$Steps = if ($Pack) { @('pack','check') } else { @('check') }
foreach ($step in $Steps) {
    $log = Join-Path $PSScriptRoot "$step.log"
    $out = Join-Path $PSScriptRoot "$step-console.txt"
    & $Godot --headless --path $PSScriptRoot --log-file $log --quit-after 600 -s "res://$step.gd" *> $out
    $status=$LASTEXITCODE
    $text = Get-Content -LiteralPath $out -Raw -Encoding UTF8
    $text -split "`n" | Where-Object {$_ -match 'ERROR|FAIL|RESULT|pack status|WARNING|^   at:'} | Select-Object -First 12
    if ($status -ne 0 -or $text -cmatch 'ERROR:|FAIL ' -or ($step -eq 'check' -and $text -notmatch 'RESULT checks=\d+ failed=0')) {throw "T023 step $step failed. See $out"}
}



