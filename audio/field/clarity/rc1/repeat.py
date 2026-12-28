"""Repeat the same four windows without modifying a previous capture."""
from pathlib import Path
import os, subprocess, json
T=Path(__file__).resolve().parent; W=T/'_probe';exe=Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'
script=(T/'meter.gd').read_text(encoding='utf-8-sig').replace('res://measured.json','res://release_check.json').replace('res://"+id+','res://release_"+id+')
(W/'release.gd').write_text(script,encoding='utf8')
p=subprocess.run([str(exe),'--headless','--audio-driver','Dummy','--max-fps','90','--verbose','--path',str(W),'--log-file',str(W/'release.log'),'--script','res://release.gd'],cwd=W,capture_output=True,timeout=60,env=dict(os.environ,APPDATA=str(W/'app'),LOCALAPPDATA=str(W/'app')))
p.check_returncode()
log=(p.stdout+p.stderr).decode('utf8','replace'); assert 'ERROR:' not in log and 'Leaked instance:' not in log
for row in json.loads((W/'release_check.json').read_text(encoding='utf8'))['cases'].values():
    assert not any(row['discard'].values()) and len(set(row['frames'].values()))==1
