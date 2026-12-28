from pathlib import Path
import hashlib, json, os, shutil, subprocess as sp, sys, tempfile,re
T=Path(__file__).resolve().parent; D=T.parent; G=D.parents[2]/'game'; R=T/'results'; R.mkdir(exist_ok=True)
exe=Path(os.environ.get('GODOT',Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'))
inputs=['grandma.gd','horror_director/home_bridge.gd','horror_director/grandmother.gd','horror_director/perception.gd','main.gd','secret_call.gd','collision.gd','sound.gd','stalk_pose.gd','project.godot','assets/homestead.glb','assets/grandma.glb']
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def run():
    base=Path(tempfile.mkdtemp(dir=T,prefix='lab-')).resolve(); game=base/'game'; private=base/'private'; private.mkdir()
    try:
        shutil.copytree(G,game,ignore=shutil.ignore_patterns('exported','editor','verification','*.mp4','*.avi'))
        env=os.environ.copy();env.update({k:str(private) for k in ['APPDATA','LOCALAPPDATA','XDG_CACHE_HOME','XDG_CONFIG_HOME','XDG_DATA_HOME']})
        ids={f:sha(game/f) for f in inputs}
        script=game/'horror_director/kitchen_routine.gd'
        if 'routine.observe(' not in (game/'horror_director/home_bridge.gd').read_text(encoding='utf-8-sig'):
            sp.run(['git','apply','--whitespace=nowarn',str(D/'接入.patch')],cwd=base,check=True)
            ids['installed']=False
        else:ids['installed']=True
        shutil.copyfile(D/'kitchen_routine.gd',script)
        shutil.copyfile(T/'test_kitchen.gd',game/'test_kitchen.gd')
        ids.update({'routine':sha(script),'patch':sha(D/'接入.patch'),'test':sha(game/'test_kitchen.gd')})
        opts={}
        if os.name=='nt':
            si=sp.STARTUPINFO();si.dwFlags|=sp.STARTF_USESHOWWINDOW;si.wShowWindow=0;opts['startupinfo']=si
        for case in sys.argv[1:] or ['normal-60','normal-12','interrupt-30','greet-30']:
            print('Testing',case,flush=True);fps=case.split('-')[-1];movie=case.startswith('movie'); avi=base/'take.avi'
            args=[str(exe),'--path',str(game),'--fixed-fps',fps,'--log-file',str(base/'test.log'),'--quit-after',str(130*int(fps))]
            args+=['--windowed','--position','-3200,-3200','--resolution','1152x648','--disable-vsync','--write-movie',str(avi)] if movie else ['--headless','--audio-driver','Dummy']
            args+=['--script','res://test_kitchen.gd','--',str(R),case,'--director-seed=27']
            log=R/(case+'.log')
            with log.open('wb') as f:ret=sp.run(args,cwd=base,env=env,stdout=f,stderr=sp.STDOUT,timeout=900,**opts)
            txt=log.read_text(encoding='utf-8-sig',errors='replace');print(txt[-750:],flush=True)
            assert ret.returncode==0 and 'PASS '+case in txt and not re.search(r'^FAIL|^ERROR|SCRIPT ERROR',txt,re.M),case
            if movie:
                dest=R/(case+'.mp4')
                sp.run(['ffmpeg','-loglevel','error','-nostdin','-y','-i',str(avi),'-map','0:v:0','-map','0:a:0','-c:v','libx264','-threads','4','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-movflags','+faststart',str(dest)],check=True)
            ids['changed_during_run']=[f for f in inputs if ids[f]!=sha(G/f)]
            (R/(case+'-inputs.json')).write_text(json.dumps(ids,ensure_ascii=False,indent=2),encoding='utf8')
    finally:
        if base.parent==T and base.name.startswith('lab-') and base.resolve()==base:
            shutil.rmtree(chr(92)*2+'?'+chr(92)+str(base) if os.name=='nt' else base)
if __name__=='__main__':run()
