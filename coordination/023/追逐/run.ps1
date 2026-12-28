param([Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Tag,[ValidateSet(30,60,120)][int]$Fps=60,[ValidatePattern('^[a-z_,]+$')][string]$Cases='west,east,stand,late,walk,crawl,hold,split,budget,road,burst,loop,side,retry,sense',[ValidateRange(0,5)][double]$Chase=0,[string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$game=(Resolve-Path -LiteralPath "$PSScriptRoot/../../../game").Path
$out=Join-Path $PSScriptRoot $Tag
if(Test-Path -LiteralPath $out){throw 'Choose a fresh tag for isolated evidence'}
New-Item -ItemType Directory -Path $out | Out-Null
function Get-SourceManifest {
 foreach($f in @('main.gd','secret_call.gd','stride.gd','collision.gd','stalk_map.gd','village.gd','village_trees.gd','night_book.gd','project.godot','assets/homestead.glb','../coordination/023/追逐/probe.gd','../coordination/023/追逐/run.ps1')){
  $path=Join-Path $game $f
  if(Test-Path -LiteralPath $path){"$f $((Get-FileHash -LiteralPath $path).Hash)"}
 }
}
$before=Get-SourceManifest
$before | Set-Content -LiteralPath "$out/source.txt" -Encoding utf8
$arguments="--headless --audio-driver Dummy --path `"$game`" --fixed-fps $Fps --quit-after 300000 --log-file `"$out/engine.log`" --script `"$PSScriptRoot/probe.gd`" -- --night-test --low $Fps $Cases $Tag $Chase"
$p=Start-Process -FilePath $Godot -ArgumentList $arguments -WindowStyle Hidden -RedirectStandardOutput "$out/events.log" -RedirectStandardError "$out/stderr.log" -PassThru -Wait
$diff=Compare-Object $before (Get-SourceManifest)
if($diff){$diff | Out-String | Set-Content -LiteralPath "$out/changes.txt"; Write-Warning 'Sources changed during run'}
Select-String -Path "$out/events.log" -Pattern '^(FAIL|RESULT|DONE|VERSION)' | ForEach-Object Line
Get-Content -LiteralPath "$out/stderr.log" -TotalCount 10
if($p.ExitCode -ne 0 -or !(Select-String -Path "$out/events.log" -Pattern '^DONE ' -Quiet) -or (Select-String -Path "$out/stderr.log" -Pattern 'ERROR:' -Quiet)){throw "Probe failed ($($p.ExitCode))"}



