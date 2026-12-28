param([switch]$AbsoluteShapes)
$ErrorActionPreference='Stop'
$g=Join-Path $HOME '.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'
$qa=Join-Path $PSScriptRoot '../qa/chapter'
$argsGodot='--audio-driver Dummy --position -30000,-30000 --quit-after 650 res://chapter_test.tscn'
if($AbsoluteShapes){
    $qa=Join-Path $qa 'absolute'
    $argsGodot+=' -- --absolute-shapes'
}
$null=New-Item -ItemType Directory -Path $qa -Force
$proc=Start-Process -FilePath $g -WindowStyle Hidden -WorkingDirectory $PSScriptRoot -ArgumentList $argsGodot -RedirectStandardOutput "$qa/driver.log" -RedirectStandardError "$qa/driver.err" -PassThru -Wait
if ($proc.ExitCode -ne 0 -or !(Select-String -LiteralPath "$qa/driver.log" -Pattern '^DONE chapter' -Quiet)){throw "Check $qa/driver.err"}
@('chop','hand','reach','spin','bowl','smile','blink','speak') | ForEach-Object {"file '$_.jpg'"} | Set-Content -Encoding ascii "$qa/driver.txt"
ffmpeg -loglevel error -y -f concat -safe 0 -i "$qa/driver.txt" -vf 'setpts=N/(25*TB),scale=544:340,tile=2x4' -q:v 2 -frames:v 1 "$qa/driver.jpg"
