from pathlib import Path
import subprocess, shutil, hashlib, json, os, sys
from scipy.io import wavfile
import numpy as np
T=Path(__file__).resolve().parent
G=T.parents[2]/'game'; A=T.parents[1]/'godot'; W=T/'_probe'
exe=Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
inputs=[G/'sound.gd', G/'mix/chapter_one.gd',G/'mix/home_audio.gd',G/'mix/generated/manifest.json',*sorted((G/'mix/generated').glob('*.wav')),*sorted((G/'audio').glob('*.wav'))]
assert W.resolve().parent==T and not any(p.is_symlink() for p in W.rglob('*'))
record={}
for p in inputs:
    rel=p.relative_to(G); q=W/rel;q.parent.mkdir(exist_ok=True,parents=True)
    record[rel.as_posix()]=sha(p)
    if not q.exists() or sha(q)!=sha(p):shutil.copyfile(p,q)
for f in (A/'project.godot',T/'meter.gd'):shutil.copyfile(f,W/f.name)
(W/'mix/generated/.gdignore').touch()
meta={'inputs':record,'unchanged_vs_audio':{name:sha(A/name)==sha(G/'mix'/name) for name in ['chapter_one.gd','home_audio.gd']},'main':sha(G/'main.gd')}
manual=json.loads((W/'mix/generated/manifest.json').read_text(encoding='utf-8-sig'))
meta['selection']={k:len(v) for k,v in manual['clips'].items()}
meta['changed_wavs_vs_audio']=[p.name for p in (G/'mix/generated').glob('*.wav') if not (A/'generated'/p.name).exists() or sha(A/'generated'/p.name)!=sha(p)]
(T/'inputs.json').write_text(json.dumps(meta,indent=1))
for mode,args in [('import',['--import']),('probe',['--script','res://meter.gd'])]:
    proc=subprocess.run([str(exe),'--headless','--audio-driver','Dummy','--max-fps','90','--path',str(W),'--log-file',str(W/(mode+'.txt')),*args],cwd=W,capture_output=True,timeout=95,env=dict(os.environ,APPDATA=str(W/'app'),LOCALAPPDATA=str(W/'app')))
    log=(proc.stdout+proc.stderr).decode('utf8','replace'); (W/(mode+'.log')).write_text(log,encoding='utf8')
    if proc.returncode or 'ERROR:' in log: print(log[-1300:]);sys.exit(1)
result=json.loads((W/'measured.json').read_text(encoding='utf8'))
result['drift']=[k for k,v in record.items() if sha(G/k)!=v]
(T/'capture.json').write_text(json.dumps(result,indent=1,ensure_ascii=False),encoding='utf8')
for k,v in result['cases'].items(): print(k,v['frames'],v['discard'],v['steps'])
print('drift',result['drift'])
