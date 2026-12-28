"""Build a namespaced ledger. Includes all module audio, never merges into the chapter bank."""
from pathlib import Path
import json, wave, hashlib, subprocess
import numpy as np
from scipy.io import wavfile
from scipy import signal
B=Path(__file__).resolve().parent
ledger={}; masters={}; seen=set()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def db(x):return round(20*np.log10(max(1e-12,float(x))),3)
for folder,kind in [('masters','master'),('vehicle/masters','master'),('demo','mix'),('vehicle/demos','mix'),('binaural/trials','test')]:
    for p in sorted((B/folder).glob('*.wav')):
        name=p.relative_to(B).as_posix();digest=sha(p)
        with wave.open(str(p)) as f:
            assert f.getsampwidth()==(2 if kind=='test' else 3) and f.getframerate()==48000 and f.getnframes()>4800
            frames=f.getnframes(); channels=f.getnchannels()
        assert digest not in seen and channels in (1,2);seen.add(digest)
        sr,x=wavfile.read(p);assert len(x)==frames
        x=x.astype(np.float32)/float(2**(x.dtype.itemsize*8-1));peak=float(np.abs(x).max())
        assert .0005<peak<.99 and np.isfinite(x).all() and np.mean(x*x)>1e-10, name
        m={'type':kind,'frames':frames,'seconds':round(frames/sr,6),'channels':channels,'peak_dbfs':db(peak),'rms_dbfs':db(np.sqrt(np.mean(x*x))),'sha256':digest}
        if kind=='master':
            group=p.stem.rsplit('_',1)[0]; masters.setdefault('field.'+group,[]).append(name)
            m['origin']='vehicle/build.py' if folder.startswith('vehicle') else 'binaural/print_scene.py'
        if kind=='mix':
            m['peak_4x_dbfs']=db(np.abs(signal.resample_poly(x,4,1,axis=0)).max()); assert m['peak_4x_dbfs']< -1
            if p.parent.name=='demo':
                y=subprocess.check_output(['ffmpeg','-v','error','-i',str(p.with_suffix('.mp3')),'-f','f32le','-'])
                assert len(y)==frames*channels*4
                m['mp3_sha256']=sha(p.with_suffix('.mp3'))
                m['mp3_peak']=db(np.abs(np.frombuffer(y,dtype='<f4')).max())
                m['cues_right_minus_left_db']={}
                for t in [45.35,47.13,54.35]:
                    left,right=np.mean(x[round(t*sr):round((t+.33)*sr)]**2,0)**.5
                    m['cues_right_minus_left_db'][t]=db(right/left)
                assert m['cues_right_minus_left_db'][45.35]<-1 and m['cues_right_minus_left_db'][47.13]>1
        ledger[name]=m
assert len(ledger)==52 and sum(map(len,masters.values()))==36
for key in ('worn_sole','slip_cast','finger_draw','car_door','car_cuff'):assert len(masters['field.'+key])==6
for tag in ['01','02','03','04','05','06']:
    x=wavfile.read(B/f'masters/worn_sole_{tag}.wav')[1].astype(float)
    ledger[f'masters/worn_sole_{tag}.wav']['contact_ms']=round(np.flatnonzero(np.abs(x)>np.max(np.abs(x))*.0794)[0]/48.,2)
for p,size,sidecar in [(B/'raw/music-14s-af3439e01cdf.wav',2688044,191478),(B/'raw/music-28s-42fba50f1a96.wav',5376044,382626)]:
    assert p.stat().st_size==size
    state=p.with_suffix('.dat')
    if state.exists(): assert state.stat().st_size==sidecar
for f,data in [('assets.json',masters),('qa/files.json',ledger)]: (B/f).write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf8')
print('36 masters / 4 prints / 12 trials. All decoded and distinct.')
for name in ('demo/pillow.wav','demo/stereo.wav'):print(name,ledger[name])
