param([Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9_-]+$')][string]$Tag,[ValidateSet(30,60)][int]$Fps=60,[ValidatePattern('^[a-z,]+$')][string]$Chapter,[string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$game=(Resolve-Path -LiteralPath "$PSScriptRoot/../../../game").Path
$out=Join-Path $PSScriptRoot $Tag
New-Item -ItemType Directory -Path $out | Out-Null
function Get-PursuitManifest {
 foreach($f in 'main.gd','secret_call.gd','village.gd','stalk_map.gd','collision.gd','station_detail.gd','repair.gd','shop_props.gd','stride.gd','night_book.gd','project.godot','../coordination/024/追逐/village_pursuit.gd','../coordination/024/追逐/paths.gd','../coordination/024/追逐/chapter.gd','../coordination/023/追逐/probe.gd','../coordination/024/追逐/run.ps1'){
    $path=Join-Path $game $f
    "$f $((Get-FileHash -LiteralPath $path).Hash)"
 }
}
$before=Get-PursuitManifest
$before | Set-Content -LiteralPath "$out/source.txt" -Encoding utf8
$argsLine="--headless --audio-driver Dummy --path `"$game`" --fixed-fps $Fps --quit-after 36000 --log-file `"$out/engine.log`" --script `"$PSScriptRoot/paths.gd`" -- --night-test --low $Tag $Fps"
if($Chapter){$argsLine=$argsLine.Replace("paths.gd","chapter.gd").Replace("--low $Tag $Fps","--low $Fps $Chapter $Tag 0")}
$p=Start-Process -FilePath $Godot -ArgumentList $argsLine -WindowStyle Hidden -RedirectStandardOutput "$out/events.log" -RedirectStandardError "$out/stderr.log" -PassThru -Wait
$diff=Compare-Object $before (Get-PursuitManifest)
if($diff){$diff | Out-String | Set-Content -LiteralPath "$out/changes.txt"; Write-Warning 'Changes detected'}
Select-String -Path "$out/events.log" -Pattern '^(FAIL|END|DONE|RESULT|VERSION|ROUTE|HIDE|LURE|CROSS|MEMORY|BOUNDARY)' | ForEach-Object Line
Get-Content -LiteralPath "$out/stderr.log" -TotalCount 12
if($p.ExitCode -ne 0 -or !(Select-String -Path "$out/events.log" -Pattern '^(END|DONE) .*failures=0' -Quiet) -or (Select-String -Path "$out/stderr.log" -Pattern 'ERROR:' -Quiet)){throw "Probe failed ($($p.ExitCode))"}

