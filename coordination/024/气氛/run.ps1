param(
    [switch]$Preview,
    [string]$Godot = "$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath "$PSScriptRoot/../../../game").Path
$entry = Join-Path $PSScriptRoot 'check_lane.gd'
if ($Preview) {
    & $Godot --path $project --audio-driver Dummy --windowed --resolution 1280x720 --max-fps 45 --log-file "$PSScriptRoot/preview.log" --script $entry -- --lane-preview
    if ($LASTEXITCODE -ne 0) { throw "Preview failed ($LASTEXITCODE)" }
    return
}
$log = Join-Path $PSScriptRoot 'console.log'
$common = @('--headless', '--audio-driver', 'Dummy', '--path', $project)
& $Godot @common --log-file "$PSScriptRoot/parse.log" --check-only --script "$PSScriptRoot/lane_air.gd"
if ($LASTEXITCODE -ne 0) { throw "Parse failed ($LASTEXITCODE)" }
& $Godot @common --log-file "$PSScriptRoot/check.log" --fixed-fps 60 --quit-after 180 --script $entry *> $log
$code = $LASTEXITCODE
Get-Content -LiteralPath $log -Encoding utf8 | Select-Object -First 16
if ($code -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|^FAIL ' -Quiet) -or
    -not (Select-String -LiteralPath $log -Pattern '^END LaneAir checks=\d+ failures=0' -Quiet)) {
    throw "LaneAir failed ($code). See $log"
}
