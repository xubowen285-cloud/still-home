# Run one diagnostic only. Never set --fixed-fps, never replace a previous trace.
param([ValidateSet('memorial','shortcut')][string]$Route='memorial')
$ErrorActionPreference='Stop'
Set-Location (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent)
$exe=(Resolve-Path -LiteralPath 'release/老宅/她还在家.exe').Path
$tag=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$folder=New-Item -ItemType Directory -Path "qa/老宅/帧诊断-$tag"
$branch=if ($Route -eq 'memorial'){'--long'}else{'--short'}
$opts="--windowed --position -3200,-3200 --resolution 1920x1080 --disable-vsync -- --walk-test --full --bench $branch --capture-frames --wall-clock"
$meta=[ordered]@{Run=$tag;Route=$Route;Arguments=$opts;Version=(Get-Content qa/验收/当前版本.txt -Raw).Trim();PCK=(Get-FileHash 'release/老宅/她还在家.pck').Hash;CPU=(Get-CimInstance Win32_Processor).Name;GPU=(Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion);PowerPlan=(powercfg.exe /GETACTIVESCHEME | Out-String).Trim();OtherGameCount=@(Get-Process -Name '她还在家' -ErrorAction SilentlyContinue).Count;Purpose='Automated diagnostic. No formal grade.'}
$meta | ConvertTo-Json -Depth 4 | Set-Content "$folder/launch.json" -Encoding utf8NoBOM
if ($meta.OtherGameCount -gt 0) {Write-Warning '其他游戏实例仍在运行，结果仅用于判断并行负载。'}
$process=Start-Process -FilePath $exe -ArgumentList $opts -WindowStyle Hidden -RedirectStandardOutput "$folder/run.log" -RedirectStandardError "$folder/run.err" -PassThru
$metrics=New-Object System.Collections.Generic.List[object]
while (!$process.WaitForExit(1000)) {
    $process.Refresh()
    if (!$process.HasExited) {$metrics.Add([pscustomobject]@{millis=[long]((Get-Date)-$process.StartTime).TotalMilliseconds;working=$process.WorkingSet64;private=$process.PrivateMemorySize64;handles=$process.HandleCount})}
}
$process.WaitForExit()
$metrics | Export-Csv -Path "$folder/process.csv" -Encoding utf8NoBOM -NoTypeInformation
$files=@(Get-ChildItem -LiteralPath "$env:APPDATA/StillHome/Chapter01" -Filter "frames-$($process.Id)-*.csv" | Where-Object LastWriteTime -ge $folder.CreationTime)
if ($files.Count -ne 1) {throw "Missing or ambiguous trace under $folder"}
Copy-Item -LiteralPath $files[0].FullName -Destination "$folder/frames.csv"
& "$HOME/.cache/huijia-3d/env/Scripts/python.exe" -X utf8 tools/qa/frame_report.py "$folder/frames.csv" --json "$folder/summary.json"
if($LASTEXITCODE -ne 0 -or $process.ExitCode -ne 0 -or (Get-Item "$folder/run.err").Length -gt 0 -or !(Select-String -Path "$folder/run.log" -Pattern '^PASS NIGHT')){throw "Inspect incomplete run in $folder"}
Write-Output $folder.FullName
