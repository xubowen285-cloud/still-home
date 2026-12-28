param(
    [ValidateSet('preview','sample','benchmark','record','encode','check')]
    [string]$Mode = 'preview',
    [string]$Only = '',
    [switch]$SkipActor,
    [string]$Godot = "$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe",
    [string]$Video = "$PSScriptRoot/../previews/tour.mp4"
)
$ErrorActionPreference = 'Stop'
$art = (Resolve-Path -LiteralPath "$PSScriptRoot/..").Path
$qa = Join-Path $art 'qa/tour'
$frames = Join-Path $HOME '.cache/huijia-3d/frames'
$null = New-Item -ItemType Directory -Path $qa -Force
$null = New-Item -ItemType Directory -Path "$art/previews" -Force
if ($Only -and ($Mode -notin @('preview','sample') -or $Only -notmatch '^[a-z]+(,[a-z]+)*$')) {
    throw '-Only accepts comma-separated shot names in preview or sample mode.'
}
if ($Mode -ne 'encode') {
    $log = Join-Path $qa "$Mode.log"
    $errLog = Join-Path $qa "$Mode.err"
    $options = @('--disable-vsync','--audio-driver','Dummy','--position','-30000,-30000','--',"--mode=$Mode")
    if ($Mode -eq 'check') { $options = @('--headless', '--', '--mode=check') }
    if ($Only) { $options += "--only=$Only" }
    if ($SkipActor) { $options += '--no-actor' }
    $started = [DateTime]::UtcNow
    $proc = Start-Process -FilePath $Godot -WindowStyle Hidden -WorkingDirectory $PSScriptRoot `
        -ArgumentList $options -RedirectStandardOutput $log -RedirectStandardError $errLog -PassThru -Wait
    if (($proc.ExitCode -ne 0) -or !(Select-String -LiteralPath $log -Pattern "^DONE $Mode" -Quiet) `
            -or (Select-String -LiteralPath $errLog -Pattern 'SCRIPT ERROR|^ERROR' -Quiet)) {
        Get-Content -LiteralPath $errLog -Tail 20
        throw "Godot failed. Check $errLog and $log."
    }
    Get-Content -LiteralPath $log -Tail 3
}
if ($Mode -in @('preview','sample')) {
    $selected = @(Get-ChildItem -LiteralPath $qa -Filter '??_*_?.jpg' |
        Where-Object { $_.LastWriteTimeUtc -ge $started } | Sort-Object Name)
    $expected = if ($Only) { $Only.Split(',').Count * 3 } else { 72 }
    if ($selected.Count -ne $expected) { throw "Rendered $($selected.Count) of $expected samples." }
    $group = if ($Only) { 'subset' } elseif ($Mode -eq 'sample') { 'hd' } else { 'sheet' }
    $list = Join-Path $qa "$group-list.txt"
    [IO.File]::WriteAllLines($list, [string[]]($selected | ForEach-Object { "file '$($_.Name)'" }))
    & ffmpeg -y -nostdin -loglevel error -f concat -safe 0 -i $list -vf 'scale=384:216,tile=3x6:padding=4:margin=4' `
        -fps_mode vfr -q:v 3 (Join-Path $qa "$group-%d.jpg")
    if ($LASTEXITCODE) { throw 'Contact sheet layout failed' }
    Write-Output "Contact sheets in $qa"
}
if ($Mode -in @('record','encode')) {
    for ($j=0; $j -lt 2304; $j++) {
        $frame = Get-Item -LiteralPath (Join-Path $frames ('{0:D5}.jpg' -f $j))
        if (($frame.Length -lt 1024) -or (($Mode -eq 'record') -and ($frame.LastWriteTimeUtc -lt $started))) {
            throw "Invalid frame $j"
        }
    }
    & ffmpeg -y -nostdin -loglevel error -framerate 24 -start_number 0 -i (Join-Path $frames '%05d.jpg') `
        -frames:v 2304 -an -vf 'scale=in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p' `
        -color_primaries bt709 -color_trc bt709 -colorspace bt709 -c:v libx264 -crf 16 -preset fast `
        -g 96 -force_key_frames 'expr:gte(t,n_forced*4)' -movflags +faststart $Video
    if ($LASTEXITCODE) { throw 'Encoding failed' }
    $probe = & ffprobe -v error -select_streams v:0 -show_entries stream=width,height,codec_name,duration,nb_frames,avg_frame_rate -of json $Video
    if ($LASTEXITCODE) { throw 'ffprobe failed' }
    $stream = ($probe | ConvertFrom-Json).streams[0]
    if ($stream.width -ne 1920 -or $stream.height -ne 1080 -or $stream.nb_frames -ne '2304' -or
        $stream.avg_frame_rate -ne '24/1' -or [math]::Abs(([double]$stream.duration)-96) -gt 0.001) {
        throw 'Video does not match the 24 fps 96s specification.'
    }
    $probe | Set-Content -LiteralPath (Join-Path $qa 'movie.json') -Encoding utf8
    Write-Output "Verified 1920x1080, 2304 frames, 96s at 24 fps. $Video"
}
