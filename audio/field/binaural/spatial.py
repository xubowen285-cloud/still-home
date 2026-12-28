"""48 kHz binaural print and Godot asset builder. Azimuth positive to the right.
MIT Media Laboratory, Gardner & Martin, KEMAR HRIR, diffuse-field EQ, 1994.
See NOTICE.md for terms and measurement source. Project FX in ../../masters.
"""
from pathlib import Path
from functools import lru_cache
from io import BytesIO
import re, zipfile, wave, json, hashlib
import numpy as np
from scipy import signal
from scipy.io.wavfile import read
HERE=Path(__file__).resolve().parent
ROOT=HERE.parent
AUDIO=ROOT.parent
SR=48000
n=lambda s:round(SR*s)
db=lambda v:10**(v/20)
peak=lambda x:np.max(np.abs(x))
rms=lambda x:np.sqrt(np.mean(np.square(x)))
def wav(path):
    sr,x=read(path)
    assert sr==SR
    return x.astype(float)/(2**(x.dtype.itemsize*8-1))
def out(p,x,bits=24):
    assert np.isfinite(x).all() and 0.0001<peak(x)<.99, (p,peak(x))
    p.parent.mkdir(exist_ok=True,parents=True)
    with wave.open(str(p),'wb') as f:
        f.setparams((1 if x.ndim==1 else x.shape[1],bits//8,SR,len(x),'NONE',''))
        b=np.rint(x*(2**(bits-1)-1)).astype('<i4').view('u1').reshape(-1,4)
        f.writeframes(b[:,:bits//8].tobytes())
def filt(x,cut,kind='lowpass',order=2):
    return signal.sosfilt(signal.butter(order,cut,kind,fs=SR,output='sos'),x,axis=0)
def fade(x,a=.005,b=.02):
    x=x.copy()
    for w,s in ((x,a),(x[::-1],b)):
        k=min(n(s),len(w))
        w[:k]*=(np.sin(np.linspace(0,np.pi/2,k))**2).reshape([k]+[1]*(x.ndim-1))
    return x

def source(id):
    files=list((AUDIO/'masters').glob('*/'+id+'.wav'))+list((ROOT/'masters').glob(id+'.wav'))
    assert len(files)==1,(id,files)
    x=wav(files[0]);return x if x.ndim==1 else x.mean(1)
archive=zipfile.ZipFile(HERE/'diffuse.zip')
assert hashlib.sha256((HERE/'diffuse.zip').read_bytes()).hexdigest()=='a48e73137390626ef1e45d1de6a4d98530c6aa570e71b40f7c4442241ed5fa22'
measured={}
for path in archive.namelist():
    m=re.search(r'/H(-?\d+)e(\d+)a.wav',path)
    if m: measured[tuple(map(int,m.groups()))]=path
@lru_cache(maxsize=512)
def hrir(az,el):
    a=(az+180)%360-180
    pair=min(measured,key=lambda p:(abs(p[0]-el),abs(p[1]-abs(a))))
    sr,x=read(BytesIO(archive.read(measured[pair])))
    assert sr==44100
    y=signal.resample_poly(x/32768.,160,147,axis=0)*147/160
    return y[:,::-1] if a<0 else y

def locate(x,az,el=0,d=1.,phones=True):
    if phones:
        y=signal.oaconvolve(x[:,None],hrir(az,el),axes=0)
    else:
        pan=.85*np.sin(np.deg2rad(az))*np.cos(np.deg2rad(el))
        y=x[:,None]*np.sqrt([1-pan,1+pan])*.65
        if np.cos(np.deg2rad(az))<0:y=filt(y,6800)
    return filt(y,min(19900,20000/(1+.16*d)))/(0.56+.44*d)

@lru_cache(maxsize=40)
def late(rt):
    rng=np.random.default_rng(int(rt*123456)); t=np.arange(n(rt))/SR
    tail=filt(rng.normal(size=(len(t),2)),(120,4800),'bandpass')
    tail*=((1-np.exp(-t/.012))*np.exp(-6.91*t/rt))[:,None]
    return tail/np.sqrt(np.sum(tail**2)/2)

def room(x,az,el=0,d=1,phones=True,rt=.32,wet=.16):
    direct=locate(x,az,el,d,phones)
    tail=signal.oaconvolve(x[:,None],late(rt),axes=0)
    y=np.zeros((len(tail)+n(.024),2));y[:len(direct)]=direct
    y[n(.024):]+=tail*wet/(1+.12*d)
    soft=filt(x,5400)
    for dt,angle,height,coef in [(.0039,az,-40,.82),(.0073,180-az,20,.58),(.012,-az,0,.54),(.017,az-100,40,.4)]:
        e=locate(soft,angle,height,d+dt*343,phones);y[n(dt):n(dt)+len(e)]+=e*coef*wet*2.6
    return y

def direction_tests():
    cues=[0,-135,90,-45,180,135,-90,45,-135,0,135,180]; info=[]
    for i,az in enumerate(cues,1):
        # Identical category and distance each trial. Two related contacts for timbral evidence.
        a=source(f'keys_{(i-1)%5+1:02}'); b=source(f'cupboard_{(i-1)//2+1:02}')
        x=np.zeros(n(2.38));x[n(.17):n(.17)+len(a)]+=a/peak(a)*.82
        b=fade(b[:n(1.31)],.0001,.09);x[n(.83):n(.83)+len(b)]+=b/peak(b)
        y=room(x,az,0,1.65,True,.39,.15); y*=min(db(-27)/rms(y),db(-6)/peak(y))
        out(HERE/'trials'/f'{i:02}.wav',y,16)
        balance=20*np.log10(rms(y[:,1])/rms(y[:,0]))
        assert abs(balance)<.3 if az in (0,180) else az*balance>0
        info.append([i,az,round(balance,2),round(20*np.log10(peak(y)),2)])
    (ROOT/'qa/trials.json').write_text(json.dumps(info,indent=1))
    print('12 binaural trials; R/L and peak dB:',info)
if __name__=='__main__':direction_tests()
