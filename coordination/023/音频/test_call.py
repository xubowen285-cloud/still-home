from pathlib import Path
import json,hashlib,subprocess,shutil,os
B=Path(__file__).resolve().parent; G=B.parents[2]/'game';T=B/'_test';M=T/'mix/generated';M.mkdir(parents=True,exist_ok=True)
H=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
files=['secret_call.gd','sound.gd','mix/chapter_one.gd','mix/home_audio.gd'];inputs={}
for f in files:
    shutil.copyfile(G/f,T/f);inputs[f]=H(T/f)
inputs['calltest.gd']=H(B/'calltest.gd');shutil.copyfile(B/'calltest.gd',T/'calltest.gd')
(T/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Call023"\n[audio]\ndriver/mix_rate=48000\n')
manifest=json.loads((G/'mix/generated/manifest.json').read_text(encoding='utf-8-sig'));bank=json.loads((B/'manifest_patch.json').read_text())['clips']
for key,arr in bank.items():
    for wav in arr:shutil.copyfile(B/'wav'/wav,M/wav);inputs[wav]=H(M/wav)
for key in ['dial','connect','hangup']:
    f=G/'audio'/(key+'.wav');shutil.copyfile(f,M/f.name);bank[key]=[f.name];inputs[f.name]=H(f)
(M/'manifest.json').write_text(json.dumps({'house':manifest['house'],'clips':bank}))
exe=Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'
p=subprocess.run([str(exe),'--headless','--audio-driver','Dummy','--max-fps','100','--path',str(T),'--script','res://calltest.gd','--log-file',str(T/'run.log')],cwd=T,capture_output=True,env=dict(os.environ,APPDATA=str(T/'user'),LOCALAPPDATA=str(T/'user')),timeout=78)
assert not p.returncode and b'ERROR:' not in p.stderr,p.stderr[:1100]
a=json.loads((T/'out.json').read_text(encoding='utf8'));a['source']=inputs
(B/'qa/calltest.json').write_text(json.dumps(a,indent=1,ensure_ascii=False),encoding='utf8');print(a['failed'],len(a['checks']),a['routes']);assert not a['failed']
