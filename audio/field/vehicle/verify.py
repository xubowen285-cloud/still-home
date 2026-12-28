"""Validate each master, run-time encode, branch guard and non-silent Godot capture."""
from pathlib import Path
import hashlib, json, subprocess, wave
import numpy as np
from build import BASE, DEST, SR, FX, rms, read


def digest(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def dbfs(x): return round(20*np.log10(max(x,1e-12)),3)

def inspect():
    cues=json.loads((BASE/'cues.json').read_text())
    report={'masters':{},'demos':{},'runtime':{},'inputs':{},'timing':{},'branch':{}}
    seen=set()
    for folder in ['masters','demos']:
        for p in sorted((BASE/folder).glob('*.wav')):
            with wave.open(str(p),'rb') as f:
                assert f.getsampwidth()==3 and f.getframerate()==SR and f.getnchannels() in (1,2)
                size=f.getnframes()
            a=read(p)
            assert len(a)==size and np.max(np.abs(a))<.82 and rms(a)>.0004 and np.isfinite(a).all(), p
            sha=digest(p)
            assert sha not in seen
            seen.add(sha)
            entry={'duration_s':round(len(a)/SR,6),'channels':1 if a.ndim==1 else 2,'peak_dbfs':dbfs(np.abs(a).max()),
                   'rms_dbfs':dbfs(rms(a)),'sha256':sha}
            if 'door' in p.name:
                peak_time=int(np.argmax(np.abs(a)))
                error=round((peak_time-cues['doors_impact_samples'][p.name])/SR*1000,2)
                entry['first_force_to_peak_ms']=error
                assert 0<=error<=50
            if p.name=='car_idle_01.wav':
                x=np.abs(a[-1]-a[0]).max()
                entry['wrap_step_dbfs']=dbfs(x)
                entry['step_p99_dbfs']=dbfs(np.quantile(np.abs(np.diff(a,axis=0)),.99))
                assert entry['wrap_step_dbfs']<entry['step_p99_dbfs']
            report[folder][p.name]=entry
    assert len(report['masters'])==17 and len(report['demos'])==2
    for p in sorted((BASE/'player'/'clips').glob('*.ogg')):
        parent=FX if p.stem.startswith('cloth') else DEST
        original=read(parent/(p.stem+'.wav'))
        channels=2 if original.ndim==2 else 1
        data=subprocess.check_output(['ffmpeg','-nostdin','-v','error','-xerror','-i',str(p),'-f','f32le','-acodec','pcm_f32le','-'])
        x=np.frombuffer(data,dtype='<f4').reshape(-1,channels)
        assert np.isfinite(x).all() and np.max(np.abs(x))<.90 and len(original)==len(x)
        assert abs(dbfs(rms(original))-dbfs(rms(x)))<1.0
        report['runtime'][p.name]={'sha256':digest(p),'duration_s':round(len(x)/SR,6),
                                   'length_error_frames':len(x)-len(original),'peak_dbfs':dbfs(np.abs(x).max())}
    assert len(report['runtime'])==14
    for group in ['cloth','sleeve']:
        for i in range(1,7):
            p=FX/f'{group}_{i:02}.wav'
            report['inputs'][p.name]=digest(p)
    car=read(DEST/'car_01.wav')
    road=read(DEST/'car_road_01.wav')
    report['timing']={'cruise_dbfs':dbfs(rms(car[84*SR:134*SR])),
                      'parked_dbfs':dbfs(rms(car[142*SR:164*SR])),
                      'moving_again_dbfs':dbfs(rms(car[171*SR:180*SR])),
                      'tire_parked_max':float(np.max(np.abs(road[142*SR:164*SR])))}
    assert report['timing']['parked_dbfs']<report['timing']['cruise_dbfs']-4
    assert report['timing']['parked_dbfs']<report['timing']['moving_again_dbfs']-4
    assert report['timing']['tire_parked_max']<.000005
    tail=car[132*SR:]
    for name in ['hold','self']:
        x=read(BASE/'demos'/f'{name}.wav')
        delta=x-tail
        assert len(x)==51*SR and np.abs(delta[SR:13*SR]).max()<.000001 and np.abs(delta[15*SR:-SR]).max()<.000001
        d=delta[13*SR:15*SR]
        ratio=round(dbfs(rms(d[:,0]))-dbfs(rms(d[:,1])),3)
        assert (ratio>4 if name=='hold' else ratio<-1)
        report['branch'][name]={'hand_left_minus_right_db':ratio,
             'last_hand_sample_s':round(np.flatnonzero(np.max(np.abs(d),axis=1)>.00001)[-1]/SR+145,4)}
    engine=json.loads((BASE/'player'/'report.json').read_text())
    assert engine['failed']==[] and len(engine['checks'])>=27
    report['godot_checks']=len(engine['checks'])
    (BASE/'quality.json').write_text(json.dumps(report,indent=2),encoding='utf8')
    print(report['timing'],report['branch'],report['masters']['car_idle_01.wav'])


if __name__=='__main__': inspect()

