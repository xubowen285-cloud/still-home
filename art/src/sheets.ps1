param([string]$Name='scene')
$ErrorActionPreference='Stop'
$base=Join-Path $PSScriptRoot '..'
$check=Join-Path $base 'qa'
if($Name -eq 'scene'){
    Get-ChildItem "$base/previews/scene" -Filter *.png | Sort-Object Name | ForEach-Object {"file '../previews/scene/$($_.Name)'"} | Set-Content -Encoding ascii "$check/list.txt"
    ffmpeg -loglevel error -y -f concat -safe 0 -i "$check/list.txt" -vf 'setpts=N/(25*TB),scale=620:349,tile=2x3' -q:v 2 "$check/hdcheck%01d.jpg"
} else {
    foreach($part in 'front','side','back','face','hand','turn','lift','bend','fist'){
        $dir=if($part -in 'front','side','back','face','hand'){'../previews/people'}else{'people'}
        $file="${Name}_${part}.png"
        ffmpeg -loglevel error -y -i "$check/$dir/$file" -vf 'scale=480:590:force_original_aspect_ratio=decrease,pad=480:590:-1:-1:color=#262a2c' -q:v 2 -frames:v 1 "$check/people/inspect_$part.jpg"
    }
    @('front','side','back','face','hand','turn','lift','bend','fist') | ForEach-Object {"file 'people/inspect_$_.jpg'"} | Set-Content -Encoding ascii "$check/person.txt"
    ffmpeg -loglevel error -y -f concat -safe 0 -i "$check/person.txt" -vf 'setpts=N/(25*TB),tile=3x3' -q:v 2 -frames:v 1 "$check/${Name}_review.jpg"
}
