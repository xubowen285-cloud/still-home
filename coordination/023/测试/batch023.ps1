param([string]$Tag='_dev',[int]$Fps=30)
$ErrorActionPreference='Stop'
$failed=@()
foreach($scenario in 'flank','road','west','east','stand','late','double','sms','redial'){
    try { & "$PSScriptRoot/run023.ps1" -Suite $scenario -Fps $Fps -Tag $Tag | Out-Null }
    catch { $failed+=$scenario; Write-Warning "$scenario $Fps $_" }
}
if ($failed.Count){throw "Failed: $failed"}
