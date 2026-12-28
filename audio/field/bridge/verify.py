"""Read-only link to the chapter project. Only _scene and reports are written."""
from pathlib import Path
import argparse, hashlib, json, os, re, shutil, subprocess, wave
import numpy as np
from zlib import crc32
from concurrent.futures import ThreadPoolExecutor
from scipy.io import wavfile
from scipy.signal import resample_poly, butter, sosfilt

HERE = Path(__file__).resolve().parent
AUDIO = HERE.parents[1]
GAME = AUDIO.parent/'game'
WORK = HERE/'_scene'
OUT = WORK/'generated'
EXE = Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'

def read(path):
    return path.read_text(encoding='utf-8-sig')

def write_json(path,value):
    path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf8')

def checksum(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def convert(source,phone=False):
    # Independent quantization of the selected mono stems. Do not rebuild the shared bank.
    digest=checksum(source)
    target=OUT/(source.stem+('_call_' if phone else '_')+digest[:12]+'.wav')
    if not target.exists():
        rate,s=wavfile.read(source)
        assert s.dtype.kind=='i' and s.ndim==1 and s.size and np.any(s), source
        y=s.astype(float)/(1<<(8*s.dtype.itemsize-1))
        if rate!=48000: y=resample_poly(y,48000,rate)
        if phone:
            y=sosfilt(butter(3,[260,3490],btype='bandpass',fs=48000,output='sos'),y)
            y=.62*y/np.max(np.abs(y))
        rng=np.random.default_rng(int(digest[:16],16))
        pcm=np.clip(np.rint(32768*y+rng.random(len(y))-rng.random(len(y))),-32768,32767)
        wavfile.write(target,48000,pcm.astype('<i2'))
    return target

def mapped_bank(cast=False):
    OUT.mkdir(exist_ok=True,parents=True)
    dirs={}
    for path in sorted((AUDIO/'masters').glob('*/*.wav')):
        found=re.fullmatch(r'([a-zA-Z0-9_]+)_\d+',path.stem)
        if found: dirs.setdefault(found[1],[]).append(path)
    sources={}; clips={}; variants={}
    roles={'grandma':'vo_grandma','father':'vo_father','father2':'vo_v18'} if cast else {}
    for key in ('step_path','step_cement','step_soil','gate','cotton_step','cloth','bowl','chop','yard','wind','leaves','insect','dog','fire','grandma','father','father2','chop2','buzz','dial','connect','hangup'):
        paths=dirs.get(roles.get(key,key),[])
        if key in roles and len(paths)!=1:
            raise ValueError(f'One approved trial file required for {roles[key]}')
        if not paths and key=='chop': paths=sorted((GAME/'audio').glob('chop[1-9].wav'))
        if not paths and key in ('yard','fire','grandma','father','father2','chop2','buzz','dial','connect','hangup'):
            path=GAME/'audio'/(key+'.wav')
            if path.exists(): paths=[path]
        if not paths: continue
        sources[key]=[p.relative_to(AUDIO.parent).as_posix() for p in paths]
        clips[key]=[]; variants[key]=[]
        for src in paths:
            dest=convert(src,cast and key in ('father','father2')) if src.is_relative_to(AUDIO) else src
            clips[key].append(Path(os.path.relpath(dest,OUT)).as_posix())
            with wave.open(str(dest),'rb') as w:
                assert w.getnchannels()==1 and w.getsampwidth()==2 and w.getnframes()>0
                a=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').astype(float)
                peak=np.abs(a).max()
                assert 0<peak<32768, src
                variants[key].append({'rate':w.getframerate(),'seconds':round(len(a)/w.getframerate(),4),
                    'onset_ms_-30dB_relative':round(1000*int(np.flatnonzero(np.abs(a)>peak*.031623)[0])/w.getframerate(),2)})
    house=json.loads(read(AUDIO/'lab/house.json'))
    # Exact sweep endpoint in audio/src/foley.py, Take.swing("gate").
    if 'gate' in dirs:
        house['gate_stops']=[.102+np.random.default_rng(crc32(f'home.foley.1/gate/{i}'.encode())).uniform(.95,1.38) for i in range(1,len(dirs['gate'])+1)]
    write_json(OUT/'manifest.json',{'clips':clips,'house':house})
    return {'sources':sources,'measurements':variants,'available_keys':sorted(dirs),'bank_index_missing':sorted(set(dirs)-set(json.loads(read(AUDIO/'bank.json'))))}

def stage(cast=False):
    (WORK/'assets').mkdir(parents=True, exist_ok=True)
    (WORK/'.godot').mkdir(exist_ok=True)
    uid=GAME/'.godot/uid_cache.bin'
    if uid.exists(): shutil.copyfile(uid,WORK/'.godot/uid_cache.bin')
    for path in (GAME/'assets').glob('*.import'):
        text=read(path).replace('res://.godot/imported/',(GAME/'.godot/imported').as_posix()+'/')
        (WORK/'assets'/path.name).write_text(text,encoding='utf-8')
    host=[p for p in GAME.glob('*.gd') if p.name!='sound.gd']+[GAME/'main.tscn']
    for src in [*host,AUDIO/'godot/home_audio.gd',HERE/'project.godot',HERE/'walk.gd',HERE/'sound.gd']:
        shutil.copyfile(src,WORK/src.name)
    data=mapped_bank(cast)
    data['inputs']={src.relative_to(AUDIO.parent).as_posix():checksum(src) for src in [*host,GAME/'sound.gd',AUDIO/'godot/home_audio.gd',AUDIO/'lab/house.json']}
    return data

def run(exe,play=False,route=''):
    env=os.environ.copy()
    env['APPDATA']=env['LOCALAPPDATA']=str(WORK/'userdata')
    (WORK/'userdata').mkdir(exist_ok=True)
    flags=['--windowed','--resolution','1280x720'] if play else ['--headless','--audio-driver','Dummy','--max-fps','90']
    command=[str(exe),'--path',str(WORK),'--log-file',str(WORK/f'engine{route}.log'),*flags,'--script','res://walk.gd']
    if play: command.extend(['--','--interactive'])
    if route: command.extend(['--','--route='+route])
    record=WORK/f'result{route}.json'
    stamp=record.stat().st_mtime_ns if record.exists() else 0
    p=subprocess.run(command,cwd=WORK,env=env,text=True,encoding='utf-8',errors='replace',capture_output=True,timeout=None if play else 200)
    log=p.stdout+p.stderr
    (WORK/f'console{route}.log').write_text(log,encoding='utf8')
    print(log[:1200])
    if p.returncode or 'ERROR:' in log: raise RuntimeError(f'Godot {p.returncode}; check _scene/console{route}.log')
    if not play:
        assert record.stat().st_mtime_ns>stamp
        return json.loads(read(record))

if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--play',action='store_true')
    ap.add_argument('--cast',action='store_true',help='Use candidate V01/V02/V18, without changing the host mouth animation')
    ap.add_argument('--godot',type=Path,default=EXE)
    opts=ap.parse_args()
    data=stage(opts.cast)
    if opts.play:
        run(opts.godot,True)
    else:
        result={'routes':{},'checks':{},'failed':[]}
        with ThreadPoolExecutor(max_workers=2) as pool:
            for item in pool.map(lambda r:run(opts.godot,False,r),['hall_first','kitchen_first']):
                result['routes'].update(item['routes'])
                result['checks'].update(item['checks'])
                result['failed'].extend(item['failed'])
        assert len(result['routes'])==2
        data['engine']=result
        write_json(HERE/('cast_report.json' if opts.cast else 'report.json'),data)
        assert not result['failed'],result['failed']

