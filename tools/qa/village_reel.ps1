param([string[]]$Routes=@('escape'),[string]$Folder='夜话',[string]$Tag='night23')
$ErrorActionPreference='Stop'
Set-Location (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent)
$exe=(Resolve-Path -LiteralPath "release/$Folder/她还在家.exe").Path
foreach($route in $Routes){
    $id="$Tag-gpu-$route"
    $dest=New-Item -ItemType Directory -Path "qa/$Folder/实录/$route" -Force
    $start=Get-Date
    $args="--windowed --position -3200,-3200 --resolution 1152x648 --disable-vsync --fixed-fps 15 --write-movie qa/$id.avi -- --walk-test --$route --mark --village --low"
    $args | Set-Content "$dest/parameters.txt" -Encoding utf8NoBOM
    $process=Start-Process -FilePath $exe -WindowStyle Hidden -ArgumentList $args -RedirectStandardOutput "qa/$id.log" -RedirectStandardError "qa/$id.err" -PassThru
    $process.Id | Set-Content "qa/$id.pid"
    if(!$process.WaitForExit(900000)){throw "Timeout $id"}
    $process.WaitForExit()
    Get-ChildItem "$env:APPDATA/StillHome/Chapter01/walk" -Filter '*.jpg' | Where-Object LastWriteTime -gt $start | Copy-Item -Destination $dest.FullName
    if((Test-Path "qa/$id.avi")){
        & ffmpeg -loglevel error -nostdin -y -i "qa/$id.avi" -c:v libx264 -threads 4 -preset veryfast -crf 17 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$dest/$route.mp4"
        if($LASTEXITCODE){throw "Encode failure $id"}
    }
    Write-Output "$id Exit=$($process.ExitCode)"
    Select-String -Path "qa/$id.log" -Pattern 'FAIL|PASS SECRET|PASS route=' | ForEach-Object Line
}

