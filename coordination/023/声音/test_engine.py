"""Throwaway isolated Godot test. Never open the shared project in an editor."""
import json, tempfile, subprocess, shutil, hashlib, os, sys
from pathlib import Path

D=Path(__file__).resolve().parent
game=D.parents[2]/'game'
exe=Path(os.getenv('GODOT4',str(Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe')))
patch=json.loads((D/'manifest_patch.json').read_text())
g=game/'mix/generated'
with tempfile.TemporaryDirectory(dir=D/'qa') as path:
    base=Path(path)
    dest=base/'mix/generated'
    dest.mkdir(parents=True)
    (base/'project.godot').write_text('config_version=5\n[application]\nconfig/name="S23 isolated"\n[audio]\ndriver/mix_rate=48000\n')
    for f in [D/'qa/probe.gd',D/'village_sound.gd',D/'manifest_patch.json',game/'mix/home_audio.gd']:
        shutil.copyfile(f,base/f.name)
    manifest=json.loads((g/'manifest.json').read_text(encoding='utf8'))
    manifest['clips'].update(patch['clips'])
    (dest/'manifest.json').write_text(json.dumps(manifest),encoding='utf8')
    for k in ('wind','leaves','dog','insect'):
        for f in manifest['clips'][k]:shutil.copyfile(g/f,dest/f)
    for names in patch['clips'].values():
        for f in names:shutil.copyfile(D/'wav'/f,dest/f)
    args=[str(exe),'--headless','--audio-driver','Dummy','--path',str(base),'--script','res://probe.gd','--quit-after','600']
    run=subprocess.run(args,capture_output=True,timeout=48)
    log=(run.stdout+run.stderr).decode('utf8',errors='replace').replace(str(base),'<sandbox>')
    print(log[:1000])
    assert run.returncode==0 and 'ERROR:' not in log and (base/'report.json').exists()
    report=json.loads((base/'report.json').read_text(encoding='utf8'))
    assert not report['failed']
    report['tested_sha256']={f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in
        [base/'home_audio.gd',base/'village_sound.gd',base/'probe.gd',*sorted(dest.glob('*.wav'))]}
    (D/'qa/engine.json').write_text(json.dumps(report,indent=2),encoding='utf8')
    if '--capture' in sys.argv:
        import numpy as np
        from build import write,ends
        shutil.copyfile(D/'qa/capture.gd',base/'capture.gd')
        run=subprocess.run(args[:6]+['--script','res://capture.gd','--max-fps','90','--verbose'],capture_output=True,timeout=48)
        log=(run.stdout+run.stderr).decode('utf8',errors='replace')
        print('\n'.join(row for row in log.splitlines() if any(k in row for k in ['captur','ERROR','WARNING','Leaked','leaked']))[:1100])
        assert run.returncode==0 and 'ERROR:' not in log
        data=json.loads((base/'capture.json').read_text())
        sr=data['sr']
        assert sr==48000
        audio=np.fromfile(base/'take.bin',dtype='<f4').reshape(-1,2)[:sr*20].astype(float)
        level=10*np.log10(1e-14+np.mean(audio.reshape(200,-1)**2,axis=1))
        peak=float(20*np.log10(abs(audio).max()))
        data.update(peak=peak,rms_100ms=np.round(level,2).tolist(),lowest_at_gate=float(level[135:178].min()))
        print('peak, median and gate minimum',peak,np.median(level),data['lowest_at_gate'])
        assert peak<0 and level[5:-3].min()>-93 and any(x[3] for x in data['path'])
        boost=min(13.,-6.-peak)
        data['preview_db']=boost
        write(D/'村口到家.wav',ends(audio,.2,.71)*10**(boost/20),24)
        (D/'qa/capture.json').write_text(json.dumps(data,indent=1),encoding='utf8')
