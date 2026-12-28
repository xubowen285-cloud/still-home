"""Run against an isolated, disposable copy of the installed Godot project, never the user's saves."""
from pathlib import Path
import subprocess as sp, tempfile, sys, os, json, shutil, hashlib, re
D=Path(__file__).resolve().parents[1]; ROOT=D.parents[2]; GAME=ROOT/'game'
G=Path(os.environ.get('GODOT',Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'))
LIVE=(GAME/'wake_escape.gd').exists() and 'escape.begin(self)' in (GAME/'supper.gd').read_text(encoding='utf-8-sig')
OUT=D/'tests'/'results'
if LIVE:OUT=OUT/'host'
OUT.mkdir(parents=True,exist_ok=True)
files=['main.gd','supper.gd','supper_actor.gd','supper_room.gd','secret_call.gd','collision.gd','hud.gd','mix/home_audio.gd','sound.gd','horror_director/events.json','project.godot']
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def stamp():return {f:digest(GAME/f) for f in files}|{f:digest(D/f) for f in ['wake_escape.gd','宿主接入.patch','tests/test_wake.gd']}
def baseline_patch():
    # Keep any concurrent chapter-two integration. Only restore the two original C303 beats.
    diff=(D/'宿主接入.patch').read_text(encoding='utf-8-sig')
    part=diff[diff.index('--- a/game/supper.gd'):diff.index('--- a/game/supper_actor.gd')]
    header,*hunks=re.split('(?m)(?=^@@ -)',part)
    beats=[h for h in hunks if 'escape.begin(self)' in h or "once('scar'" in h]
    assert len(beats)==2
    return (header+''.join(beats)).encode('utf8')
def run():
    initial=stamp(); bank=json.loads((GAME/'horror_director/events.json').read_text(encoding='utf-8-sig'))
    ids=[x['id'] for x in bank];assert len(set(ids))==len(ids)
    audio=(ROOT/'audio/design/events.md').read_text(encoding='utf-8-sig')
    assert all(k not in ids and k not in audio for k in ['WE023','WAK023'])
    assert all(k in ids and k in audio for k in ['C302','C303','C304'])
    meta={'source':initial,'bank':len(ids),'stage3':{r['id']:r['mode'] for r in bank if '3' in r['stages']},'runs':[],'already_installed':LIVE}
    base=Path(tempfile.mkdtemp(dir=D/'tests',prefix='isolated-')).resolve()
    assert base.parent==(D/'tests').resolve() and base.name.startswith('isolated-')
    try:
        project=base/'game'
        shutil.copytree(GAME,project,ignore=shutil.ignore_patterns('exported','editor','*.tmp','*.avi','*.mp4','verification'))
        assert all(initial[f]==digest(project/f) for f in files),'Host changed while copying'
        env=os.environ.copy();env.update({k:str(base/'private') for k in ['APPDATA','LOCALAPPDATA','XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME']})
        (base/'private').mkdir()
        shutil.copyfile(D/'tests/test_wake.gd',project/'test_wake.gd')
        shutil.copyfile(D/'tests/test_shutdown.gd',project/'test_shutdown.gd')
        exe_opts={}
        if os.name=='nt':
            si=sp.STARTUPINFO();si.dwFlags|=sp.STARTF_USESHOWWINDOW;si.wShowWindow=0;exe_opts['startupinfo']=si
        def play(case):
            drain=case=='shutdown'
            graphics=case in ['baseline','visual','lookback','shutdown'];fps=20 if graphics else int(case.split('-')[-1]);print('Running',case,flush=True)
            args=[str(G),'--path',str(project),'--fixed-fps',str(fps),'--log-file',str(base/(case+'.godot.log'))]
            if graphics:args+=['--verbose']
            avi=base/(case+'.avi')
            args+=['--windowed','--position','-3200,-3200','--resolution','960x540','--disable-vsync','--write-movie',str(avi)] if graphics else ['--headless','--audio-driver','Dummy']
            args+=['--script','res://test_shutdown.gd' if drain else 'res://test_wake.gd','--',str(base if drain else OUT),'lookback' if drain else case]
            log=OUT/(case+'.log')
            with log.open('wb') as f:r=sp.run(args,cwd=base,env=env,stdout=f,stderr=sp.STDOUT,timeout=900,**exe_opts)
            txt=log.read_text(encoding='utf-8-sig',errors='replace');print(txt[-490:],flush=True)
            assert r.returncode==0 and 'PASS '+('lookback' if drain else case) in txt and not re.search(r'SCRIPT ERROR|^ERROR|^FAIL',txt,re.M),log
            if drain:
                assert 'AFTER EXIT DRAIN remaining=0' in txt
                meta['shutdown_test']=digest(project/'test_shutdown.gd')
            elif graphics:
                evidence=json.loads((OUT/(case+'.json')).read_text(encoding='utf8'))
                dest=OUT/(case+'.mp4')
                sp.run(['ffmpeg','-v','error','-nostdin','-y','-ss',str(evidence['start_frame']/20),'-i',str(avi),'-map','0:v:0','-map','0:a:0','-c:v','libx264','-threads','4','-preset','veryfast','-crf','16','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-movflags','+faststart',str(dest)],check=True)
                report=sp.run(['ffmpeg','-hide_banner','-i',str(dest),'-af','volumedetect','-f','null','-'],stdout=sp.PIPE,stderr=sp.STDOUT,check=True).stdout.decode(errors='replace')
                (OUT/(case+'_decode.log')).write_text(report,encoding='utf8')
                assert float(re.search(r'max_volume: ([0-9.-]+) dB',report)[1])>-65 and '20 fps' in report
                avi.unlink()
            meta['runs'].append(case)
        cases=sys.argv[1:] or ['logic-60','logic-12','detour-30']
        if LIVE:
            assert digest(project/'wake_escape.gd')==initial['wake_escape.gd'],'Installed version differs from delivery'
            if 'baseline' in cases:
                backup={p:p.read_bytes() for p in (project/'supper.gd',)}
                sp.run(['git','apply','--reverse','-'],input=baseline_patch(),cwd=base,check=True)
                play('baseline')
                for p,raw in backup.items():p.write_bytes(raw)
        else:
            if 'baseline' in cases:play('baseline')
            sp.run(['git','apply','--whitespace=nowarn',str(D/'宿主接入.patch')],cwd=base,check=True)
            shutil.copyfile(D/'wake_escape.gd',project/'wake_escape.gd')
        for case in cases:
            if case!='baseline':play(case)
        meta['live_drift']=[f for f,h in stamp().items() if h!=initial[f]]
        print('Current external changes relative to tested snapshot',meta['live_drift'])
        assert not set(meta['live_drift']).difference(files),'Module changed during tests'
        (OUT/('inputs-'+cases[-1]+'.json')).write_text(json.dumps(meta,ensure_ascii=False,indent=2),encoding='utf-8')
    finally:
        if base.resolve().parent==(D/'tests').resolve() and base.name.startswith('isolated-'):
            shutil.rmtree(chr(92)*2+'?'+chr(92)+str(base) if os.name=='nt' else base)
if __name__=='__main__':run()



