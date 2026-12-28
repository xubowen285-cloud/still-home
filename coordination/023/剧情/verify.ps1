param([string]$Godot = "$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    $catalog = (Resolve-Path -LiteralPath '../../../game/horror_director/events.json').Path
    $run = & $Godot --headless --log-file "$PSScriptRoot/engine.log" --script test_supper_clues.gd -- $catalog 2>&1
    $code = $LASTEXITCODE
    $run | Set-Content -LiteralPath 'test.log' -Encoding utf8
    $run | Where-Object { $_ -match 'RESULT|ERROR|FAIL|Godot Engine' }
    if ($code -ne 0 -or ($run -match 'ERROR|FAIL ') -or -not ($run -match '^RESULT checks=\d+ passed=\d+ failed=0$')) { throw "Godot exit $code. See test.log" }
    Get-FileHash -LiteralPath 'supper_clues.gd','test_supper_clues.gd','test.log',$catalog -Algorithm SHA256 | ForEach-Object { $_.Hash+'  '+[IO.Path]::GetFileName($_.Path) } | Set-Content -LiteralPath 'evidence.sha256' -Encoding ascii
} finally {
    Pop-Location
}
