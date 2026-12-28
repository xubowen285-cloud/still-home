from pathlib import Path
import subprocess, shutil, hashlib, json, os, sys
from scipy.io import wavfile
import numpy as np
T=Path(__file__).resolve().parent
G=T.parents[3]/'game'; A=T.parents[2]/'godot'; W=T/'_probe'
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
C=A.parent/'candidates'
lock=json.loads((C/'lock.json').read_text(encoding='utf-8-sig'))
meta['rc1']={}
for k,v,db in [('grandma','vo_grandma',0),('father','vo_father',-2),('father2','vo_v18',-1)]:
    take=lock[v]; src=C/take['file']; dest=W/'audio'/(k+'.wav')
    assert sha(src)==take['sha256']
    was=sha(dest)
    if was!=take['sha256']: shutil.copyfile(src,dest)
    sr,y=wavfile.read(dest);assert sr==48000 and y.ndim==1 and y.dtype==np.int16
    assert abs(len(y)/48000-take['duration'])<.00001
    meta['rc1'][k]={'filename':take['file'],'before':was,'after':sha(dest),'host_already_rc1':was==take['sha256'],'source_rms_dbfs':float(20*np.log10(np.sqrt(np.mean((y.astype(float)/32768)**2)))),'gain_dB':db}
fx=W/'mix/home_audio.gd';text=fx.read_text(encoding='utf-8-sig')
assert text.count('gain-=duck*2.5')+text.count('gain-=duck*4.5')==1
if 'gain-=duck*2.5' in text:fx.write_text(text.replace('gain-=duck*2.5','gain-=duck*4.5'),encoding='utf8')
meta['ducking']={'old_2.5dB':'gain-=duck*2.5' in text,'fx':4.5,'amb':6.0,'isolated_sha256':sha(fx)}
assert sha(W/'sound.gd')==sha(G/'sound.gd') and sha(W/'mix/chapter_one.gd')==sha(G/'mix/chapter_one.gd')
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

