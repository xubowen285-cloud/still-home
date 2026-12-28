from pathlib import Path
import warnings
import numpy as np
from scipy import signal
from scipy.io import wavfile
warnings.simplefilter('ignore', wavfile.WavFileWarning)
ROOT=Path(__file__).resolve().parent
OUT=ROOT.parents[1]/'game'/'audio'
OUT.mkdir(exist_ok=True,parents=True)
R=32000
rng=np.random.default_rng(742)
pi=np.pi
def t(sec): return np.arange(round(sec*R))/R
def at(out, start, x):
    s=round(start*R); n=min(len(x),len(out)-s)
    if n>0: out[s:s+n]+=x[:n]
def bp(x,lo,hi,n=2): return signal.sosfilt(signal.butter(n,[lo,hi],fs=R,btype='bandpass',output='sos'),x)
def noise(sec,lo,hi):
    x=bp(rng.normal(size=len(t(sec))),lo,hi)
    return x/np.std(x)
def env(T,a=.002,d=.02): return np.clip(T/a,0,1)*np.clip((T[-1]-T)/d,0,1)
def stock(sec):return np.zeros(round(sec*R))
def osc(freq,T):return np.sin(2*pi*freq*T)
def phase(freq):return np.cumsum(freq)*2*pi/R
def space(x,gain=.15):
    y=x.copy()
    for t0,k in [(0.014,1),(.028,-.7),(.045,.4),(.052,.3),(.084,-.15),(.126,.095),(.156,.06)]: at(y,t0,x*k*gain)
    return y
def dump(name,x,peak=.72,loop=False):
    x=x.copy(); x-=np.mean(x)
    if not loop:x*=env(np.arange(len(x))/R,.001,.008)
    else:
        n=round(.6*R); u=np.linspace(0,pi/2,n);x[:n]=x[-n:]*np.cos(u)+x[:n]*np.sin(u);x=x[:-n]
    x=x/max(abs(x))*peak
    path=OUT/(name+'.wav');wavfile.write(path,R,np.round(x*32767).astype('<i2'))
    print(name,'%.3fs'%(len(x)/R),'%.1f dB rms'%(20*np.log10(np.sqrt(np.mean(x*x)))),flush=True)
def read(src,speed):
    sr,x=wavfile.read(ROOT/'originals'/(src+'.wav'))
    if x.ndim==2: x=np.mean(x.astype(float),axis=1)
    x=x.astype(float); x/=max(abs(x)); nz=np.where(abs(x)>.007)[0]
    x=x[max(nz[0]-round(.032*sr),0):nz[-1]+round(.07*sr)]
    x=signal.resample(x,round(len(x)*R/(sr*speed)))
    x*=env(np.arange(len(x))/R,.013,.042); return x
def phone(x):
    bg=noise(len(x)/R,400,3100)*.002
    narrow=bp(x,288,3270,4); narrow+=bp(narrow,860,1410)*.32
    return np.tanh(narrow*2.4)+bg
x=np.concatenate([stock(.07),read('grandma_a',.907),stock(.16),read('grandma_b',.9),stock(.25)])
T=np.arange(len(x))/R
jitter=(.00019*np.sin(2*pi*5.7*T)+.000075*np.sin(2*pi*7.13*T))*R
x=np.interp(T*R+jitter,T*R,x)
x=x+.021*noise(len(x)/R,1000,5940)*np.sqrt(np.abs(x))
dump('grandma',space(np.tanh(bp(x,93,7340)*1.85),.11),.82)
dump('father',phone(np.r_[stock(.08),read('father',.97),stock(.19)]),.68)
dump('father2',phone(np.r_[stock(.05),read('father_a',.973),stock(.37),read('father_b',.975),stock(.75),read('father_c',.96),stock(.23)]),.68)
for i in range(1,5):
    x=stock(.41);dur=.215; T=t(dur); f=rng.uniform(84,108)
    for time,vol,offset in [(0,.85,0),(rng.uniform(.064,.122),.42,42)]:
        a=noise(dur,45,155)+.47*noise(dur,180,550)+.14*noise(dur,1700,6800)+.9*osc(f+offset,T)
        at(x,time,a*env(T,.006)*np.exp(-T/.031)*vol)
    for j in range(31):
        V=t(.023);at(x,rng.uniform(.012,.175),noise(.023,760,6300)*rng.uniform(.03,.17)*np.exp(-V/.004))
    at(x,.065,.042*noise(dur,500,4500)*env(T,.036,.128))
    dump('step'+str(i),space(x,.085),.57)
for i in range(1,4):
    T=t(.297); k=rng.uniform(.955,1.035);x=noise(.297,250,6900)*np.exp(-T/.009)*.72
    x+=noise(.297,88,361)*np.exp(-T/.025)*.68
    for f,d,g in [(190,.039,.64),(411,.021,.65),(694,.013,.29),(2240,.033,.037),(4437,.021,.02)]:x+=g*osc(f*k,T)*np.exp(-T/d)
    x*=env(T,.0005);out=stock(.41);at(out,.003,x);at(out,.045,noise(.297,640,3700)*env(T,.045)*np.exp(-T/.061)*.084)
    dump('chop'+str(i),space(out,.24),.8)
T=t(.34);x=stock(.85);f=152-64*np.exp(-T/.024)-62*np.exp(-(T[-1]-T)/.019)+1.9*osc(13,T)
a=phase(f);motor=(np.sin(a)+.6*np.sin(2*a+.3)+.2*np.sin(3*a)+.13*noise(.34,110,501))*env(T,.04,.047)
at(x,.005,motor);at(x,.43,motor*.92);dump('buzz',x,.45)
T=t(.96);x=stock(2.12);at(x,.02,osc(957,t(.059))*env(t(.059))*.38);at(x,.38,osc(450,T)*env(T,.022,.056));dump('dial',x,.14)
for name in ['connect','hangup']:
    x=stock(.39);T=t(.12)
    for off,v in [(.017,1),(.038,-.49),(.092,.12)]: at(x,off,noise(.12,300,3350)*np.exp(-T/.0065)*v)
    if name=='hangup':at(x,.11,osc(448,t(.21))*env(t(.21))*.45)
    else:at(x,.041,noise(.28,375,3190)*env(t(.28))*.034)
    dump(name,x,.37)
T=t(1.06);x=stock(1.58)
for offset,gain in [(.014,.64),(.102,.41),(1.21,.93),(1.25,.24)]:
    y=noise(1.06,90,304)*np.exp(-T/.038)+noise(1.06,550,5760)*np.exp(-T/.01)*.53+osc(121,T)*np.exp(-T/.072)
    at(x,offset,y*gain)
a=phase(313+41*osc(1.2,T)+10*osc(7.2,T)+3*osc(35,T)+noise(1.06,18,300)*12)
y=np.sin(a)+.5*np.sin(a*2.071)+.19*np.sin(a*3.01)+.31*noise(1.06,452,1900)
at(x,.16,y*env(T,.13,.26)*.19*(1+.65*osc(3.23,T))*(1+.27*osc(37,T)))
at(x,.15,noise(1.06,52,651)*env(T,.14,.311)*.197)
dump('gate',space(x,.19),.69)
D=14.6;T=t(D);x=(noise(D,67,216)*.68+noise(D,265,1280)*.28+noise(D,820,6100)*.19)*(1+.23*osc(.57,T)+.15*osc(.96,T))
for j in range(190):
    d=rng.uniform(.012,.11); V=t(d); at(x,rng.uniform(0,D),noise(d,510,7430)*np.exp(-V/(d*.17))*rng.uniform(.34,2.91)*env(V,.00015,.003))
dump('fire',x,.68,True)
D=36.6;T=t(D);x=np.zeros_like(T)
for lo,hi,level in [(58,185,.53),(197,476,.17),(500,1610,.13),(1731,9260,.074)]:
    wind=np.interp(T,np.arange(0,D+1,.76),rng.uniform(.4,1.1,size=len(np.arange(0,D+1,.76))))
    x+=noise(D,lo,hi)*wind*level
for k in range(5):
    f0=rng.uniform(3110,5020); rate=rng.uniform(.6,1.74);off=rng.uniform(0,2)
    for j in np.arange(off,D,rate):
        if rng.random()>.64: continue
        v=rng.uniform(.022,.13); start=j+rng.uniform(0,.14)
        for a in range(int(rng.integers(2,7))):
            V=t(.022); z=np.sin(phase(f0+rng.uniform(-9,9)+1450*V+19*osc(30,V)))
            at(x,start+a*.036,v*z*env(V,.009,.011))
dump('yard',x,.52,True)
