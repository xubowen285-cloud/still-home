param([string]$Folder='release/回家',[switch]$Screenshots)
$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$exe=(Resolve-Path -LiteralPath (Join-Path $Folder '她还在家.exe')).Path
foreach ($route in @('memorial','shortcut')) {
    $tag=if($Screenshots){"visual-$route"}else{"final-$route"}
    $options='--windowed --position -3200,-3200 --resolution 1920x1080 --disable-vsync -- --walk-test'
    if (!$Screenshots){$options+=' --bench'}
    if ($route -eq 'shortcut'){$options+=' --short'}
    $log="qa/$tag.log"
    $err="qa/$tag.err"
    $proc=Start-Process -FilePath $exe -ArgumentList $options -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $err -PassThru
    if(!$proc.WaitForExit(240000)){throw "Timed out $route (process $($proc.Id))"}
    $proc.WaitForExit()
    Get-Content $log -Tail 4
    if ($proc.ExitCode -ne 0 -or !(Select-String -LiteralPath $log -SimpleMatch "PASS route=$route") -or (Get-Item $err).Length -gt 0) {throw "Check $log and $err"}
}
