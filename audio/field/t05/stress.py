"""Run probe.py without --window-trial before soak. No second mixer or host writes."""
from pathlib import Path
import json,hashlib,subprocess,shutil,os
T=Path(__file__).resolve().parent; W=T/'_probe'; G=T.parents[2]/'game'
inputs=json.loads((T/'inputs.json').read_text())['inputs']
for path,digest in inputs.items():
    assert hashlib.sha256((G/path).read_bytes()).hexdigest()==digest, f'Run probe.py to refresh {path}'
    if hashlib.sha256((W/path).read_bytes()).hexdigest()!=digest:shutil.copyfile(G/path,W/path)
shutil.copyfile(T/'stress.gd',W/'stress.gd')
exe=Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'
p=subprocess.run([str(exe),'--headless','--path',str(W),'--audio-driver','Dummy','--max-fps','90','--log-file',str(W/'soak.log'),'--script','res://stress.gd'],cwd=W,env=dict(os.environ,APPDATA=str(W/'app'),LOCALAPPDATA=str(W/'app')),timeout=185,capture_output=True)
assert not p.returncode and b'ERROR:' not in p.stderr,p.stderr[-500:]
data=json.loads((W/'stress.json').read_text());data['source']=inputs['sound.gd'];(T/'stress.json').write_text(json.dumps(data,indent=1))
print(data['failed'],[{k:v for k,v in r.items() if k!='samples'} for r in data['rounds']])
