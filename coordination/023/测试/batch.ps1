param([string]$Tag='_v',[int]$Group=0)
$ErrorActionPreference='Stop'
$cases=@('single','door','late','phone','trap','early','delay','walls','sms','exit','jam')
if($Group -eq 0){$cases=@('gaze')}
foreach($suite in $cases){
    $rate=if($Group -eq 2){60}else{30}
    try { & "$PSScriptRoot/run.ps1" -Suite $suite -Fps $rate -Tag $Tag | Out-Null }
    catch { Write-Warning "$suite $rate $_" }
}
