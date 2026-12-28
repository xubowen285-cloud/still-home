"""Render a continuous closed-window listening pass. Optional retained PCM24 via --wav."""
from pathlib import Path
import argparse, json, hashlib, subprocess, wave
import numpy as np
from scipy.io import wavfile
from scipy import signal, interpolate

ROOT=Path(__file__).resolve().parent
AUDIO=ROOT.parents[1]
SR=48000
D=600
SEED=660727
N=D*SR
FILES={'glass':ROOT.parent/'masters/pane_air_01.wav'}
FILES.update({key:AUDIO/'masters/field'/f'{key}_01.wav' for key in ('wind','leaves','insect')})
FILES.update({f'beam{i}':AUDIO/'masters/fx'/f'wood_tick_{i:02}.wav' for i in range(1,7)})
ROOM=AUDIO/'lab/house.json'

def n(t): return round(t*SR)
def db(d): return 10**(d/20)
def rms(x): return np.sqrt(np.mean(x*x,dtype=np.float64))
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def read(key):
    rate,a=wavfile.read(FILES[key]); assert rate==SR and a.dtype==np.int32
    return a.astype('float32')/2147483648.
def band(x,lo,hi):
    return signal.sosfilt(signal.butter(2,(lo,hi),fs=SR,btype='bandpass',output='sos'),x,axis=0).astype('float32')
def shift_add(y,x,start,pan,level):
    # pan is lateral sine, positive right. Interaural offset plus a short, asymmetrical reflection.
    for ch,s in enumerate((-1,1)):
        a=start+max(0,n(-s*pan*.00057))
        count=min(len(x),len(y)-a)
        y[a:a+count,ch]+=level*np.sqrt(1+s*pan*.78)*x[:count]

def source(x,r,k):
    # A new read head has its own fractional position, speed drift and overlap.
    # Avoid building audible periodicity by starting different layers independently.
    start=r.uniform(0,len(x))
    speed=r.uniform(.925,1.043)
    drift=r.uniform(-.016,.016)
    t=np.arange(k)
    pos=np.mod(start+t*(speed+drift*t/k),len(x))
    idx=pos.astype(np.int32)
    frac=(pos-idx).astype('float32')
    if x.ndim==2: frac=frac[:,None]
    return x[idx]*(1-frac)+x[(idx+1)%len(x)]*frac


def weather(r):
    # Slowly travelling wind pressure under irregular shorter gusts.
    u=np.arange(D*40+1)/40
    k=np.cumsum(r.uniform(8,27,size=100)); k=np.r_[0,k[k<D],D]
    p=interpolate.PchipInterpolator(k,r.uniform(.09,.53,len(k)))(u)
    gusts=[]; at=1
    while True:
        at+=r.uniform(6,32)
        if at>D-1: break
        rise=r.uniform(1.15,4.6); decay=r.uniform(2.8,9.8); strength=r.uniform(.18,.61)
        p+=strength*np.exp(-((u-at)/np.where(u<at,rise,decay))**2)
        gusts.append(round(at,3))
    return np.tanh(p),gusts


def layer(y,r,key,pressure,edges):
    # Hall listener is looking south. The eastern tree and window are to their left.
    # The brighter secondary path is through the open hall entrance to the right.
    cut={'glass':3050,'wind':1290,'leaves':1800}[key]
    orig=read(key)
    if key=='glass':
        # Four little ticks in the original 24.62 s pane take became recognizable
        # after several minutes. Crosspatch with adjacent stereo air before warping.
        for centre in [4.615,10.875,19.425,22.105]:
            a=n(centre-.15); b=n(centre+.32)
            ang=np.interp(np.arange(b-a),[0,n(.11),n(.31),b-a-1],[0,np.pi/2,np.pi/2,0])[:,None]
            other=orig[a-n(.7):b-n(.7)]
            orig[a:b]=np.cos(ang)*orig[a:b]+np.sin(ang)*other
    start=0; prev=0
    while start<N:
        length=n(r.uniform(9,19) if key!='glass' else r.uniform(11.6,20.7))
        overlap=n(r.uniform(2.5,4.3))
        k=min(length,N-start)
        z=source(orig,r,length)
        z=band(z,48 if key!='leaves' else 180,cut*r.uniform(.89,1.09))
        z/=rms(z)
        w=np.ones(length,dtype='float32')
        if prev: w[:prev]=np.sin(np.linspace(0,np.pi/2,prev))
        if k==length and start+k<N: w[-overlap:]=np.cos(np.linspace(0,np.pi/2,overlap))
        g=np.interp((start+np.arange(length))*40/SR-(9 if key=='leaves' else 0),np.arange(len(pressure)),pressure).astype('float32')
        if key=='glass':
            w*=db(-37.2)*(.85+.49*g)
            y[start:start+k]+=z[:k]*w[:k,None]*np.array([1.09,.91],dtype='float32')
        elif key=='wind':
            w*=db(-36.9)*(.35+1.15*g)
            shift_add(y,z[:k]*w[:k],start,r.uniform(.36,.74),.94)
        else:
            w*=db(-36.3)*(.061+1.67*g**2)
            shift_add(y,z[:k]*w[:k],start,r.uniform(-.75,-.48),.93)
        if start+k>=N: break
        start+=length-overlap
        edges.extend([start,start+overlap]); prev=overlap


def details(y,r):
    # Small late-autumn callers. Cut just one short phrase, then apply glass loss.
    x=read('insect'); strong=np.flatnonzero(np.abs(x)>.18)
    events=[]; t=0
    for side in [-.55,.31,-.49,-.38,.44,-.6,.36]:
        t+=r.uniform(58,93)
        if t>592: break
        ix=int(r.choice(strong)); a=max(0,ix-n(.21)); b=min(len(x),ix+n(r.uniform(.42,.88)))
        call=band(x[a:b],600,1680)
        call*=np.sin(np.linspace(0,np.pi,len(call)))**1.75
        call*=db(r.uniform(-53,-49))/np.max(np.abs(call))
        shift_add(y,call,n(t),side,1.)
        events.append({'at_s':round(t,4),'id':'insect','pan':side,'duration_s':round(len(call)/SR,4),
                       'mono_peak_dbfs':round(20*np.log10(np.max(np.abs(call))),3)})
    # The timber shifts above the hall, never at the coffin. Damped room response.
    data=json.loads(ROOM.read_text(encoding='utf-8-sig'))
    rt=data['areas']['hall']['rt60']
    t=0; picks=list(r.permutation(np.arange(1,7)))
    while True:
        t+=r.uniform(55,112)
        if t>597: break
        i=int(picks.pop() if picks else r.integers(1,7))
        if events[-1]['id']==f'beam{i}': i=i%6+1
        x=band(read(f'beam{i}'),85,3860)
        x*=db(r.uniform(-32,-28))/np.max(np.abs(x))
        shift_add(y,x,n(t),.67,1.)
        for side in [-1,1]:
            times=np.arange(n(rt))/SR
            ir=band(r.normal(size=len(times)),176,2870)*np.exp(-6.91*times/rt)
            ir[:n(.016)]=0
            ir*=.18/np.sqrt(np.sum(ir**2))
            z=signal.fftconvolve(x,ir)
            shift_add(y,z,n(t),side*.84,1.)
        events.append({'at_s':round(t,4),'id':f'beam{i}','pan':.67})
    return sorted(events,key=lambda e:e['at_s'])


def export(y,keep):
    # Stream a PCM24 master to the encoder. No intermediate audio retained unless requested.
    ff=subprocess.Popen(['ffmpeg','-nostdin','-v','error','-y','-f','s24le','-ar',str(SR),'-ac','2',
        '-i','-','-map_metadata','-1','-c:a','libmp3lame','-q:a','2',str(ROOT/'east_window.mp3')],stdin=subprocess.PIPE)
    f=wave.open(str(ROOT/'east_window.wav'),'wb') if keep else None
    if f: f.setparams((2,3,SR,0,'NONE','not compressed'))
    r=np.random.default_rng(SEED+30)
    for k in range(0,N,8*SR):
        a=y[k:k+8*SR].ravel().astype(float)
        q=np.rint(a*8388607+(r.random(a.size)-r.random(a.size))*(a!=0)).astype('<i4')
        buf=q.view('u1').reshape(-1,4)[:,:3].tobytes()
        ff.stdin.write(buf)
        if f: f.writeframes(buf)
    if f: f.close()
    ff.stdin.close()
    assert ff.wait()==0


def render(keep):
    r=np.random.default_rng(SEED)
    pressure,gusts=weather(r)
    y=np.zeros((N,2),dtype='float32')
    edges=[]
    for key in ['wind','glass','leaves']:
        print(key,flush=True)
        layer(y,r,key,pressure,edges)
    events=details(y,r)
    y*=db(-32)/rms(y)
    fade=np.sin(np.linspace(0,np.pi/2,n(.63)))**2
    y[:len(fade)]*=fade[:,None]; y[-len(fade):]*=fade[::-1,None]
    assert np.max(np.abs(y))<.65
    export(y,keep)
    facts={'rate':SR,'duration':D,'seed':SEED,'source_sha256':{k:sha(p) for k,p in FILES.items()},
           'house_sha256':sha(ROOM),'crossfade_edge_samples':sorted(edges),'gust_centres_s':gusts,
           'events':events,'master_rms_dbfs':float(20*np.log10(rms(y))),'master_peak_dbfs':float(20*np.log10(np.max(np.abs(y))))}
    (ROOT/'timeline.json').write_text(json.dumps(facts,indent=2),encoding='utf8')
    print('events',len(events),'gusts',len(gusts),'crossfades',len(edges)//2)

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--wav',action='store_true')
    render(p.parse_args().wav)
