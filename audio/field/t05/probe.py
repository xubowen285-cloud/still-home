from pathlib import Path
import subprocess, shutil, hashlib, json, os, sys


T=Path(__file__).resolve().parent
G=T.parents[2]/'game'; A=T.parents[1]/'godot'; W=T/'_probe'
exe=Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
inputs=[G/'sound.gd', G/'mix/chapter_one.gd',G/'mix/home_audio.gd',G/'mix/generated/manifest.json',*sorted((G/'mix/generated').glob('*.wav')),*sorted((G/'audio').glob('*.wav'))]
assert W.resolve().parent==T and not any(p.is_symlink() for p in W.rglob('*'))
trial='--window-trial' in sys.argv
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
(T/('window_inputs.json' if trial else 'inputs.json')).write_text(json.dumps(meta,indent=1))
if trial:
    model=W/'mix/home_audio.gd'
    before=model.read_text(encoding='utf8')
    assert before.count('1-near*(.36 if win else .17)')==1
    # An open pane closer to either listener or source restores the direct high band.
    after=before.replace('1-near*(.36 if win else .17)','1-(minf(clampf(Vector2(v.x-head.x,v.z-head.z).length()/.85,0,1),clampf(Vector2(v.x-src.x,v.z-src.z).length()/.85,0,1))*.22 if win else near*.17)')
    model.write_text(after,encoding='utf8')
    import difflib
    (T/'window.diff').write_text(''.join(difflib.unified_diff(before.splitlines(True),after.splitlines(True),'a/game/mix/home_audio.gd','b/game/mix/home_audio.gd')),encoding='utf8')
for mode,args in [('import',['--import']),('probe',['--script','res://meter.gd'])]:
    proc=subprocess.run([str(exe),'--headless','--audio-driver','Dummy','--max-fps','90','--path',str(W),'--log-file',str(W/(mode+'.txt')),*args],cwd=W,capture_output=True,timeout=95,env=dict(os.environ,APPDATA=str(W/'app'),LOCALAPPDATA=str(W/'app')))
    log=(proc.stdout+proc.stderr).decode('utf8','replace'); (W/(mode+'.log')).write_text(log,encoding='utf8')
    if proc.returncode or 'ERROR:' in log: print(log[-1300:]);sys.exit(1)
result=json.loads((W/'measured.json').read_text()); result['version']=meta['inputs']['sound.gd'][:12]
result['drift']=[k for k,v in record.items() if sha(G/k)!=v]
(T/('window_test.json' if trial else 'report.json')).write_text(json.dumps(result,indent=1,ensure_ascii=False),encoding='utf8')
print('Failed',result['failures'],'source changes',result['drift']);print('source vs audio',meta['unchanged_vs_audio'],'changed samples',meta['changed_wavs_vs_audio']);
for k,v in result['locations'].items():print(k,round(v['lr_db'],2),round(v['rms_db'],2),v['via'],round(v['cutoff']))


