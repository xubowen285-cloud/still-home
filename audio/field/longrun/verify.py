"""Measure the complete decoded MP3, including every scheduled edit boundary."""
import numpy as np
from scipy import signal
from render import ROOT,SR,N,D,sha,FILES,read,rms,n
import hashlib, json, subprocess


def db(x): return round(float(20*np.log10(max(1e-12,x))),4)

def verify():
    song=ROOT/'east_window.mp3'
    log=json.loads((ROOT/'timeline.json').read_text())
    assert all(sha(p)==log['source_sha256'][k] for k,p in FILES.items())
    metadata=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries',
        'stream=codec_name,sample_rate,channels','-of','json',str(song)]))['streams'][0]
    assert int(metadata['sample_rate'])==SR and metadata['channels']==2
    buf=subprocess.check_output(['ffmpeg','-v','error','-xerror','-nostdin','-i',str(song),'-f','f32le','-'])
    y=np.frombuffer(buf,dtype='<f4').reshape(-1,2)
    assert len(y)==N and np.isfinite(y).all()
    peak=float(np.abs(y).max()); assert peak<.64
    # Full coverage. Derivative threshold is only a gross digital glitch screen.
    steps=np.abs(np.diff(y,axis=0)).max(axis=1)
    one_s=y.reshape(D,SR,2)
    levels=10*np.log10(np.mean(one_s**2,axis=(1,2)))
    assert levels.min()>-60
    hashes=set(hashlib.sha256(block.tobytes()).digest() for block in one_s)
    assert len(hashes)==D
    max_step=float(steps.max())
    edges=np.asarray(log['crossfade_edge_samples'])
    case=[]
    for i in edges:
        pre=rms(y[i-n(.25):i]);post=rms(y[i:i+n(.25)])
        block=steps[i-n(.25):i+n(.25)]
        case.append([i/SR,abs(db(pre)-db(post)),float(steps[i-1]),float(steps[i-1]/rms(block))])
    cases=np.array(case)
    # Detect repeating 1 s sections even at different gains via correlation, not just hashes.
    # Sweep all 1 s section pairs plus continuous offsets for 2–300 s repetition.
    mono=y.mean(axis=1)
    x=signal.resample_poly(mono,1,12).astype('float64')
    z=x.reshape(D,-1);z=z-z.mean(axis=1,keepdims=True)
    z=z/np.linalg.norm(z,axis=1,keepdims=True)
    sim=z@z.T; np.fill_diagonal(sim,0)
    pair=tuple(map(int,np.unravel_index(np.abs(sim).argmax(),sim.shape)))
    ac=signal.correlate(x,x,mode='full',method='fft')[len(x)-1:len(x)+300*4000]
    sums=np.r_[0,np.cumsum(x*x)]
    lag=np.arange(len(ac)); ac/=np.sqrt((sums[-1]-sums[lag])*sums[len(x)-lag])
    winner=int(np.argmax(abs(ac[8000:]))+8000)
    native={}
    for key in ('glass','wind','leaves','insect'):
        at=len(read(key))/SR
        native[key]={'period_s':at,'correlation':round(float(ac[round(at*4000)]),7)}
    report={'file':song.name,'sha256':sha(song),'bytes':song.stat().st_size,'metadata':metadata,
            'decoded_frames':len(y),'decoded_seconds':len(y)/SR,'sample_peak_dbfs':db(peak),
            'integrated_rms_dbfs':db(rms(y)),'quietest_1s_dbfs':round(float(levels.min()),4),
            'loudest_1s_dbfs':round(float(levels.max()),4),'distinct_nonoverlapping_seconds':len(hashes),
            'max_abs_difference':round(max_step,6),'max_difference_s':round(int(np.argmax(steps))/SR,4),
            'crossfade_edges_checked':len(case),'max_crossfade_edge_step':round(float(cases[:,2].max()),6),
            'max_edge_rms_change_db':round(float(cases[:,1].max()),4),
            'max_edge_step_div_local_rms':round(float(cases[:,3].max()),3),
            'max_abs_pair_corr_1s':round(abs(float(sim[pair])),6),'strongest_pair_s':pair,
            'max_abs_long_lag_corr':round(float(abs(ac[winner])),6),'strongest_lag_s':winner/4000,
            'native_periods':native,'event_counts':{'gust':len(log['gust_centres_s']),
            'beam':sum(e['id'].startswith('beam') for e in log['events']),
            'insect':sum(e['id']=='insect' for e in log['events'])},
            'technical_checks':{'no_major_sample_step':max_step<.065,
            'no_hard_edit_flag':bool(cases[:,3].max()<9 and cases[:,1].max()<6),
            'no_strong_repeat_flag':bool(abs(sim[pair])<.75 and abs(ac[winner])<.22)},
            'human_10_minute_listen':'待验证'}
    (ROOT/'report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf8')
    print(report)
    assert all(report['technical_checks'].values())

if __name__=='__main__':verify()
