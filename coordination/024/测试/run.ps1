param([string]$Suite='road',[int]$Fps=30,[string]$Tag='', [string]$Godot="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe")
$ErrorActionPreference='Stop'
if($Tag -notmatch '^[A-Za-z0-9_-]*$' -or $Suite -notmatch '^[a-z]+$' -or $Fps -notin 30,60){throw 'Invalid run identifier or fps'}
$root=(Resolve-Path -LiteralPath "$PSScriptRoot/../../..").Path
$run="r_${Suite}_${Fps}${Tag}"
$dir=Join-Path $PSScriptRoot $run
if(Test-Path -LiteralPath $dir){throw "Existing evidence. Use a new -Tag ($dir)"}
New-Item -Path $dir -ItemType Directory | Out-Null
$files=@('game/supper.gd','game/supper_actor.gd','game/hud.gd','game/repair.gd','game/stride.gd','game/shop_props.gd','game/streetscape.gd','game/village.gd','game/assets/cover_023.glb','game/house_memory.gd','game/secret_call.gd','game/main.gd','game/stalk_map.gd','game/collision.gd','game/night_book.gd','game/assets/homestead.glb','game/project.godot','coordination/024/测试/retest.gd','coordination/024/测试/run.ps1')
function Get-RunFingerprint {foreach($file in $files){"$file $((Get-FileHash -LiteralPath (Join-Path $root $file)).Hash)"}}
$before=Get-RunFingerprint
$before | Set-Content -LiteralPath "$dir/fingerprint.log" -Encoding utf8
$command="--headless --path `"$root/game`" --fixed-fps $Fps --quit-after 150000 --log-file `"$dir/engine.log`" --script `"$PSScriptRoot/retest.gd`" -- --night-test --low $Suite $Fps $run"
$proc=Start-Process -FilePath $Godot -ArgumentList $command -WindowStyle Hidden -RedirectStandardOutput "$dir/events.log" -RedirectStandardError "$dir/stderr.log" -PassThru -Wait
$diff=Compare-Object $before (Get-RunFingerprint)
if($diff){$diff | Out-String | Add-Content "$dir/fingerprint.log"; Write-Warning 'Source changed during run. See fingerprint.log'}
Get-Content -LiteralPath "$dir/events.log" -Encoding utf8 | Select-String '^(CHECK|REPRO|END|OBS|ABORT)' | Select-Object -Last 48
Get-Content -LiteralPath "$dir/stderr.log" -Encoding utf8 | Select-Object -First 16
if($proc.ExitCode -ne 0 -or -not (Select-String -Path "$dir/events.log" -Pattern '^END ' -Quiet) -or (Select-String -Path "$dir/stderr.log" -Pattern 'ERROR:' -Quiet)){throw "Test harness error $($proc.ExitCode)"}
