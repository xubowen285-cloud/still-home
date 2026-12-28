param([string]$Tag='_v',[int]$Fps=30)
$ErrorActionPreference='Stop'
$failed=@()
foreach($scenario in 'doors','shop','backtrack','road','west','late','east','stand','double'){
    try { & "$PSScriptRoot/run.ps1" -Suite $scenario -Fps $Fps -Tag $Tag | Out-Null }
    catch { $failed+=$scenario; Write-Warning "$scenario $Fps $_" }
}
if ($failed.Count){throw "Failed: $failed"}
