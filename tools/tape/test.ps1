$g="$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"
$p=Start-Process -FilePath $g -WindowStyle Hidden -ArgumentList '--path game --windowed --position -3500,-3500 --resolution 960x540 --script ../tools/tape/test.gd --quit-after 260' -RedirectStandardOutput tools/tape/run.log -RedirectStandardError tools/tape/run.err -PassThru
$p.WaitForExit(30000)
Get-Content tools/tape/run.err -First 36
Get-Content tools/tape/run.log -Tail 22
