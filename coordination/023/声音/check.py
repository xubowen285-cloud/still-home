"""Decode both banks, calculate sample and true peaks, print a timing reel."""
from build import D, SR, db, N, write, add, filt, ends
import csv, hashlib, json, subprocess, re, wave,sys
import numpy as np
from scipy.io import wavfile
from scipy import signal
from concurrent.futures import ThreadPoolExecutor

def read(p):
    sr,a=wavfile.read(p)
    assert sr==SR
    return a.astype(float)/2**(a.dtype.itemsize*8-1)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
clip=json.loads((D/'manifest_patch.json').read_text())['clips']
paths=[n for v in clip.values() for n in v]
def measure(name):
    stem,run=D/'masters'/name,D/'wav'/name
    for path,width in [(stem,3),(run,2)]:
        with wave.open(str(path)) as f:assert f.getparams()[:3]==(1,width,SR)
    x=read(run); master=read(stem)
    assert np.max(abs(x-master))<.00008
    assert max(abs(x))<.61 and np.std(x)>.003 and x[0]==x[-1]==0
    peak=20*np.log10(np.max(abs(x)))
    rms=10*np.log10(np.mean(x*x))
    assert abs(np.mean(x))<.002
    # Surround one dry gesture with 400 ms silence for R128 gating of short events.
    ff=subprocess.run(['ffmpeg','-nostdin','-hide_banner','-i',str(run),'-af',
        'adelay=400,apad=pad_dur=0.4,ebur128=peak=true','-f','null','-'],capture_output=True,check=True)
    info=ff.stderr.decode(errors='ignore').split('Summary:')[-1]
    lu=float(re.search(r'I:\s+(-?[\d.]+) LUFS',info)[1])
    tp=float(re.search(r'Peak:\s+(-?[\d.]+) dBFS',info)[1])
    assert lu>-65 and tp<=-3
    onset=np.where(abs(x)>max(abs(x))*.1)[0][0]/48
    return [name,round(len(x)/48,2),round(onset,2),round(np.argmax(abs(x))/48,2),
            round(rms,2),round(peak,2),lu,tp,round(20*np.log10(max(abs(master))),2),sha(run),sha(stem)]

def verify():
    assert len(set(paths))==len(paths)==31
    ranges=sorted(v['take_s'] for v in json.loads((D/'qa/cuts.json').read_text()).values() if v['take_s'])
    assert len(ranges)==17 and all(b<=c for (_,b),(c,_) in zip(ranges,ranges[1:]))
    with ThreadPoolExecutor(4) as pool:rows=list(pool.map(measure,paths))
    assert len({r[-2] for r in rows})==31
    with (D/'qa/levels.csv').open('w',newline='',encoding='utf-8-sig') as f:
        writer=csv.writer(f)
        writer.writerow(['wav','ms','onset_ms_-20','peak_ms','rms_dbfs','peak_dbfs','single_LUFS_I_padded','dBTP','master_peak_dbfs','sha256','master_sha256'])
        writer.writerows(rows)
    for key,names in clip.items():
        v=[read(D/'wav'/f) for f in names]
        corr=max(max(abs(signal.correlate(x,y)))/(np.linalg.norm(x)*np.linalg.norm(y)) for i,x in enumerate(v) for y in v[:i])
        group=[r for r in rows if r[0] in names]
        print(key,'corr',round(corr,3),'ms, onset, peak_ms, rms, peak, LUFS, dBTP',[(min(q),max(q)) for q in list(zip(*group))[1:8]])
    # The reference reel used 2.07. The new 2.64 chase has quiet tail overlap,
    # measured separately by pace.py at 30/60 FPS.
    assert max(len(read(D/'wav'/f)) for f in clip['slipper_fast'])/SR/.875<.49/2.07
    assert max(len(read(D/'wav'/f)) for f in clip['slipper'])/SR/.875<.49/1.04

def print_reel():
    tracks=[];t=0
    for key,files in clip.items():
        for name in files:
            x=read(D/'wav'/name)
            tracks.append((t,x))
            t+=len(x)/SR+.135
        t+=.35
    print('dry reel',t)
    reel=np.zeros(N(t))
    for at,x in tracks:add(reel,at,x,1)
    write(D/'qa/all.wav',reel,16)
    # Illustrative spatial mix. The files in wav/ have no positioning baked in.
    mix=np.zeros((N(17.0),2))
    cues=[]
    def lay(t,k,i,g,p,cut=14800):
        x=read(D/'wav'/clip[k][i-1])
        x=filt(x,43,cut)
        y=x[:,None]*np.sqrt([1-p,1+p])*.707
        add(mix,t,y,db(g))
        add(mix,t+.027,y[:,::-1],db(g-19))
        cues.append([round(t,4),k,i,g,round(p,3),cut])
    lay(.22,'blade_rest',1,-6,-.36,7200)
    for i,j in enumerate([1,3,2,6,4,5]):
        lay(1.72+i*.49/.94,'slipper',j,-11+i,-.71+.17*i,5200+i*1490)
    for i,j in enumerate([2,5,3,4,1,6,2,4,6,5]):
        lay(5.12+i*.49/2.07,'slipper_fast',j,-8+.55*i,.49-.116*i,8800)
    lay(7.04,'gate_draw',2,-2,.19)
    lay(7.55,'gate_meet',2,-3,.13)
    for i,j in enumerate([3,1,5]):
        lay(7.73+i*.49/1.34,'slipper_fast',j,-15+i*1.3,.16,1680)
    lay(8.68,'sole_brake',4,-11,.12,1580)
    lay(10.03,'sleeve_fold',3,-11,.11,1830)
    for i,j in enumerate([4,6,1,3,5]):
        lay(14.10+i*.49/1.04,'slipper',j,-12-i*1.85,.12,1640-i*100)
    write(D/'试听.wav',ends(mix,.01,.18),24)
    (D/'qa/试听时点.json').write_text(json.dumps(cues,indent=1),encoding='utf8')
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(D/'qa/all.wav'),'-i',str(D/'试听.wav'),
        '-filter_complex','[0:a]aformat=channel_layouts=stereo[aa];[aa][1:a]concat=n=2:v=0:a=1,asplit=2[out][w];[w]showwaves=s=384x100:mode=cline:rate=10,format=yuv420p[v]',
        '-map','[v]','-map','[out]','-c:v','libx264','-c:a','aac','-b:a','224k',str(D/'qa/audit.mp4')],check=True)

if __name__=='__main__':
    print_reel()
    if '--quick' not in sys.argv:verify()
