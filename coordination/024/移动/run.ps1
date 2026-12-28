param(
    [ValidateSet('base','patch','both','live')][string]$Variant='live',
    [string]$Engine="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path "$PSScriptRoot/../../..").Path
$source=@('main.gd','stride.gd','village.gd','collision.gd','secret_call.gd','supper.gd','wake_escape.gd','tape.gd','tape_puzzle.gd','project.godot')
function Get-StrideSources {
    foreach($name in $source) { "$name $((Get-FileHash -LiteralPath "$root/game/$name").Hash)" }
}
$before=Get-StrideSources
$out=Join-Path $PSScriptRoot ('runs/'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -Path $out -ItemType Directory | Out-Null
$before | Set-Content "$out/sources.txt" -Encoding utf8
Write-Output $out
if($Variant -in 'both','patch'){
    $prefix=[IO.Path]::GetRelativePath($root,$out).Replace('\','/')
    $patch="$PSScriptRoot/indoor.patch"
    git -C $root apply --check -- $patch
    if($LASTEXITCODE){throw 'Patch no longer matches main.gd'}
    New-Item -Path "$out/game" -ItemType Directory | Out-Null
    Copy-Item -LiteralPath "$root/game/main.gd" -Destination "$out/game/main.gd"
    git -C $root apply "--directory=$prefix" -- $patch
    if($LASTEXITCODE){throw 'Could not apply to staged copy'}
    "patched.main.gd $((Get-FileHash -LiteralPath "$out/game/main.gd").Hash)" | Add-Content "$out/sources.txt"
}
$cases=if($Variant -eq 'both'){@('base','patch')}else{@($Variant)}
foreach($name in $cases){
    $log="$out/$name.log"
    & $Engine --headless --path "$root/game" --fixed-fps 60 --quit-after 9000 --log-file "$out/$name-engine.log" --script "$PSScriptRoot/check.gd" -- --night-test --low $name $out *> $log
    $rc=$LASTEXITCODE
    Select-String -Path $log -Pattern '^(FAIL|DONE|ERROR|SCRIPT ERROR|WARNING|ABORT)' | Select-Object -First 18 | ForEach-Object Line
    if($rc -or !(Select-String -Path $log -Pattern '^DONE .* failures=0' -Quiet) -or (Select-String -Path $log -Pattern 'ERROR:' -Quiet)){throw "$name failed ($rc). See $log"}
}
if(Compare-Object $before (Get-StrideSources)){throw 'Sources changed during the run'}
