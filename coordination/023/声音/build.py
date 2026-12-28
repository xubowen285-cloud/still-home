"""T023. Dry contact foley. Rebuild in place, no changes to the Godot project.
Dependencies: numpy, scipy. Original project take is read only, checked by SHA.
"""
from pathlib import Path
import json, hashlib, wave
import numpy as np
from scipy import signal
from scipy.io import wavfile

D=Path(__file__).resolve().parent
ROOT=D.parents[2]
SR=48000
N=lambda t:round(t*SR)
db=lambda a:10**(a/20)
H='847685ab2a66ce457e14022872ce9a141ea9da3006a4ea8a3e8c19f76ad108d2'
original=next(p for p in (ROOT/'audio/field/raw').glob('*.wav') if hashlib.sha256(p.read_bytes()).hexdigest()==H)
rate,raw=wavfile.read(original)
assert rate==SR and raw.dtype==np.int16
raw=raw.mean(axis=1)/32768

# Non-overlapping gestures from a project-owned 14 s take. Each voice has
# its own recording, contact model, force curve, tread and slip length.
WALK=[(.510,.743),(1.874,2.129),(4.753,5.003),(6.906,7.099),(10.046,10.262),(13.065,13.239)]
FAST=[(.358,.505),(2.222,2.402),(5.094,5.269),(8.432,8.577),(11.307,11.486),(13.242,13.419)]
BRAKE=[(3.654,4.100),(7.102,7.432),(8.700,9.028),(10.266,10.629),(11.490,11.81)]

def filt(x,lo,hi):
    return signal.sosfilt(signal.butter(2,[lo,hi],btype='bandpass',fs=SR,output='sos'),x)

def ends(x,a=.003,b=.008):
    x=x.copy()
    for y,w in ((x,a),(x[::-1],b)):
        n=min(len(y)//2,N(w))
        y[:n]*=(np.sin(np.linspace(0,np.pi/2,n))**2).reshape([n]+[1]*(y.ndim-1))
    return x

def write(path,x,bits):
    path.parent.mkdir(exist_ok=True,parents=True)
    integer=np.rint(x*(2**(bits-1)-1)).astype('<i4').view('u1').reshape(-1,4)
    with wave.open(str(path),'wb') as f:
        f.setparams((1 if x.ndim==1 else x.shape[1],bits//8,SR,len(x),'NONE',''))
        f.writeframes(integer[:,:bits//8].tobytes())

def unit(x):
    return x/max(1e-10,np.max(abs(x)))

def add(y,t,x,gain):
    start=N(t)
    count=min(len(y)-start,len(x))
    if count>0:y[start:start+count]+=x[:count]*gain

def sample(take,duration):
    a,b=take
    src=ends(filt(raw[N(a):N(b)],100,10200))
    return unit(ends(signal.resample(src,N(duration)),.002,.009))

def contact(rng,kind,press=1.):
    # Damped asymmetric transients excited by a small cluster of impacts.
    modes={
        'heel':[(91,.029,1),(153,.021,.79),(246,.017,.55),(366,.012,.28),(648,.007,.21)],
        'flap':[(204,.016,.58),(326,.011,.78),(482,.007,.72),(838,.006,.53),(1923,.003,.36)],
        'plank':[(82,.061,1),(131,.053,.89),(194,.033,.65),(328,.026,.43),(467,.019,.48),(821,.012,.4),(1372,.006,.3)],
        'block':[(212,.031,1),(371,.021,.54),(517,.016,.63),(889,.009,.41),(1403,.007,.44)],
        'hinge':[(594,.026,.44),(1266,.036,.76),(2160,.021,.50),(3811,.015,.36),(5847,.008,.24)],
        'steel':[(648,.026,.25),(1470,.042,.6),(2584,.022,.64),(4249,.016,.43),(6952,.01,.19)]
    }[kind]
    t=np.arange(N(max(m[1] for m in modes)*6))/SR
    x=np.zeros_like(t)
    for f,tau,g in modes:
        f*=rng.uniform(.97,1.03)
        x+=g*rng.uniform(.75,1.2)*np.exp(-t/tau)*np.sin(2*np.pi*f*(t-.0025*press*np.exp(-t*150)*t)+rng.uniform(-.55,.55))
    dull=kind in ('heel','flap','plank')
    attack=.0016 if dull else .0004
    rough=filt(rng.standard_normal(len(t)),310 if dull else 1090,3900 if dull else 9200)
    if kind in ('heel','flap'):
        x=x*np.exp(-t/.036)+.78*filt(rng.standard_normal(len(t)),125,880)*np.exp(-t/.018)
    if kind in ('plank','block'):
        x=x*np.exp(-t/.055)+1.52*filt(rng.standard_normal(len(t)),212,2780)*np.exp(-t/.025)
    return unit(ends(x+1.15*rough*np.exp(-t/(.010 if dull else .004)),attack,.009))

def rub(rng,duration,low,high,grain=900,shear=.5):
    # Uneven friction: grain arrivals follow the hand/foot slowing down.
    n=N(duration)
    t=np.linspace(0,1,n)
    vel=np.maximum(.035,np.sin(np.pi*t)**.8*(1+shear*(.5-t)))
    ticks=rng.standard_normal(n)*(rng.random(n)<(grain/SR)*vel)
    irregular=signal.sosfilt(signal.butter(2,37,fs=SR,output='sos'),rng.standard_normal(n))
    env=vel**.67*np.clip(1+unit(irregular)*.78,.16,1.8)
    grains=filt(ticks,low,high)+.17*filt(rng.standard_normal(n),low*.62,high*.71)
    return unit(ends(grains*env))

def step(i,rng,fast):
    take=(FAST if fast else WALK)[i]
    length=([.168,.192,.158,.179,.184,.171] if fast else [.322,.298,.356,.281,.331,.306])[i]
    x=np.zeros(N(length))
    heel=[.018,.029,.013,.023,.033,.019][i]*(.64 if fast else 1)
    flap=heel+[.035,.058,.040,.073,.052,.044][i]*(.69 if fast else 1)
    add(x,.001,sample(take,length*(.88 if fast else .73)),.82 if fast else 1)
    add(x,heel,contact(rng,'heel'),rng.uniform(.45,.53) if fast else rng.uniform(.22,.35))
    add(x,flap,contact(rng,'flap'),rng.uniform(.138,.218))
    add(x,flap-.014,rub(rng,.044 if fast else .061,580,4400),.076)
    # A softened rear edge scrapes as the sole takes weight. Do not add a second step.
    offset=flap+(.011 if fast else .019)
    add(x,offset,rub(rng,length-offset-.003,218,2940,1260),rng.uniform(.062,.121) if fast else rng.uniform(.084,.154))
    x=filt(x,61,7350)
    return x,take

def brake(i,rng):
    take=BRAKE[i]
    duration=[.421,.354,.314,.392,.331][i]
    x=np.zeros(N(duration))
    add(x,.002,filt(sample(take,duration-.008),75,5900),.83)
    add(x,.008,contact(rng,'heel'),.31)
    add(x,.023,rub(rng,duration*.74,198,2230,1770,1.22),.24)
    add(x,duration*.44,contact(rng,'flap'),.14)
    return x,take

def cloth(i,rng):
    # Sleeve and side seam folding on a small shift, no panting or knock.
    d=[.543,.373,.619,.486,.408][i]
    x=np.zeros(N(d))
    add(x,.002,rub(rng,d*.66,243,3430,3300),.77)
    add(x,d*.17,rub(rng,d*.72,108,1240,4750,-.56),1)
    add(x,d*.63,rub(rng,d*.32,488,5200,1800),.44)
    return x,None

def knife(i,rng):
    # Edge already down. Roll it flat, handle second. No downward chop.
    x=np.zeros(N(.259))
    add(x,.001,rub(rng,.098,895,6760,390),.35)
    add(x,.019+i*.003,contact(rng,'block'),.67)
    add(x,.020+i*.003,contact(rng,'steel'),.18)
    add(x,[.051,.077,.062][i],contact(rng,'block'),.37)
    add(x,.073,rub(rng,.167,318,3025,690),.19)
    return x,None

def swing(i,rng):
    # Two timber leaves swing for 510 ms. No closing impact until success.
    x=np.zeros(N(.510))
    add(x,.004,contact(rng,'plank'),.24)
    add(x,.009,contact(rng,'hinge'),.065)
    add(x,.021,rub(rng,.469,174,1670,800),.35)
    d=[.292,.323,.376][i]
    t=np.arange(N(d))/SR
    pitch=[188,157,204][i]*(1+.21*np.sin(t*15)-.18*t/d+.024*np.sin(t*112))
    phase=np.cumsum(pitch*2*np.pi/SR)
    stick=np.sin(phase+.27*np.sin(phase*2))+.38*np.sin(phase*3.02)+.23*np.sin(phase*5.03)
    env=np.clip(.56+.27*np.sin(t*60)+.21*np.sin(t*99),.02,1)
    off=[.099,.134,.056][i]
    add(x,off,ends(stick*env,.057,.092),.032)
    for j,(tt,span) in enumerate([(.035,.084),(.183,.128),(.37,.095)]):
        tt+=rng.uniform(-.021,.019)
        add(x,tt,rub(rng,span,420,3510,306),[.17,.24,.1][j])
        cursor=tt
        while cursor<tt+span:
            add(x,cursor,contact(rng,'plank'),rng.uniform(.03,.15))
            add(x,cursor+.004,contact(rng,'hinge'),rng.uniform(.003,.022))
            cursor+=rng.uniform(.006,.026)
    return x,None

def meet(i,rng):
    x=np.zeros(N(.489))
    add(x,.003,contact(rng,'plank'),1.)
    add(x,[.028,.019,.037][i],contact(rng,'plank'),.71)
    add(x,.011,rub(rng,.052,485,5820,1230),.25)
    for j,tt in enumerate((.015,.046,.081,.129,.188)):
        add(x,tt*rng.uniform(.9,1.12),contact(rng,'hinge'),.092*.61**j)
    add(x,.103+i*.018,contact(rng,'plank'),.19)
    add(x,.134,rub(rng,.231,113,910,565),.058)
    return x,None

GROUPS={
    'slipper': (6,lambda i,r:step(i,r,False),-7.8,-22.4),
    'slipper_fast': (6,lambda i,r:step(i,r,True),-7.4,-21.3),
    'sole_brake': (5,brake,-10.2,-25.8),
    'sleeve_fold': (5,cloth,-15.6,-31.6),
    'blade_rest': (3,knife,-10.8,-27.4),
    'gate_draw': (3,swing,-10.3,-24.3),
    'gate_meet': (3,meet,-8.2,-25.9),
}

def build():
    clips={};meta={}
    for k,(count,fn,ceil,target) in GROUPS.items():
        clips[k]=[]
        for i in range(count):
            name=f's23_{k}_{i+1:02}.wav'
            seed=int(hashlib.sha256(name.encode()).hexdigest()[:8],16)
            rng=np.random.default_rng(seed)
            x,take=fn(i,rng)
            x=ends(filt(x,52,12600),.0025,.014)
            x=np.tanh(unit(x)*1.54)
            x*=min(db(ceil)/max(abs(x)),db(target+rng.uniform(-.85,.85))/np.sqrt(np.mean(x*x)))
            write(D/'masters'/name,x,24)
            # Mono game version. Dither only away from the zero ends.
            y=x+ends((rng.random(len(x))-rng.random(len(x)))/32768)
            write(D/'wav'/name,y,16)
            clips[k].append(name)
            meta[name]=dict(seed=seed,take_s=take,source_sha256=H if take else None)
    for file,data in [('manifest_patch.json',{'clips':clips}),('qa/cuts.json',meta)]:
        (D/file).write_text(json.dumps(data,indent=2),encoding='utf8')
    print({k:len(v) for k,v in clips.items()})
if __name__=='__main__':build()
