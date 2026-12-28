param([string]$Folder='release/老宅',[string]$Version='0.2.1')
$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$exe=(Resolve-Path -LiteralPath (Join-Path $Folder '她还在家.exe')).Path
$window='--windowed --position -3200,-3200 --resolution 1920x1080 --disable-vsync'
$cases=@(
    @{Tag='final-book'; Options='--headless --fixed-fps 30 -- --night-test --book'; Expected=@('PASS BOOK checkpoint, separate slot, restart, 7 records, replay from page 2')},
    @{Tag='final-full-a'; Options="$window --fixed-fps 20 -- --walk-test --full --long"; Expected=@('PASS route=memorial','NIGHT road 2',"PASS NIGHT outcome=false history=1 version=$Version")},
    @{Tag='final-full-b'; Options="$window --fixed-fps 18 -- --walk-test --full --short --bench"; Expected=@('PASS route=shortcut','NIGHT breakfast',"PASS NIGHT outcome=true history=1 version=$Version")}
)
foreach ($case in $cases) {
    $log="qa/$Version-$($case.Tag).log"
    $err="qa/$Version-$($case.Tag).err"
    $proc=Start-Process -FilePath $exe -ArgumentList $case.Options -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $err -PassThru
    if(!$proc.WaitForExit(480000)){throw "Timed out $log (PID $($proc.Id))"}
    $proc.WaitForExit()
    if($proc.ExitCode -ne 0 -or (Get-Item $err).Length -gt 0 -or (Select-String -Path $log -Pattern '^FAIL')){throw "Check $log and $err"}
    foreach ($expected in $case.Expected) {
        if (!(Select-String -LiteralPath $log -SimpleMatch $expected)){throw "Missing $expected in $log"}
    }
    Get-Content $log -Tail 1
}
