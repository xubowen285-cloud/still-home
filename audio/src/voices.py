from pathlib import Path
import numpy as np, subprocess,sys,json
from scipy import signal
from scipy.io import wavfile
from foley import SR,unit,band,save
sys.path.insert(0,str(Path.home()/'.cache'/'huijia-audiotools'))
import parselmouth as pm
from parselmouth.praat import call
root=Path(__file__).resolve().parents[1];qa=root/'qa';D=root/'masters'/'takes'

def pitch(x):
    p=pm.Sound(x,SR).to_pitch(pitch_floor=72,pitch_ceiling=425).selected_array['frequency'];return np.percentile(p[p>0],[15,50,85]).round(1)

def voice(x,gender,median,spread,speed,texture):
    s=pm.Sound(np.pad(x,4800),SR);y=call(s,'Change gender',72,425,gender,median,spread,speed).values[0]
    y=y[round(4800*speed):-round(4800*speed)];y=band(y,78,12800)
    if texture:
        t=np.arange(len(y))/SR;r=np.random.default_rng(153)
        p=pm.Sound(y,SR).to_pitch(pitch_floor=70,pitch_ceiling=400);fund=np.interp(t,p.xs(),p.selected_array['frequency']);v=signal.sosfilt(signal.butter(2,29,fs=SR,output='sos'),(fund>80).astype(float));
        # vocal fold irregularity and low-level laryngeal air linked to voiced frames only
        env=np.sqrt(signal.sosfiltfilt(signal.butter(2,24,fs=SR,output='sos'),y*y).clip(0));rough=band(r.normal(size=len(y)),600,4200)
        y*=1+v*texture*(.13*np.sin(np.cumsum(np.pi*fund/SR))+.047*np.sin(2*np.pi*5.7*t)+.14*unit(band(r.normal(size=len(y)),10,58)))
        y+=v*env*rough*texture*.111
    return unit(y)*10**(-8/20)

def review(path,items):
    buf=[];cue=[];t=0
    for name,x in items:
        cue.append([round(t,2),name]);buf.extend([unit(x)*.7,np.zeros(21600)]);t+=len(x)/SR+.45
    wavfile.write(qa/(path+'.wav'),SR,np.int16(np.concatenate(buf)*32767));print(cue)
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(qa/(path+'.wav')),'-filter_complex','[0:a]showwaves=s=320x100:mode=cline:rate=10,format=yuv420p[v]','-map','[v]','-map','0:a','-c:v','libx264','-preset','ultrafast','-c:a','aac','-b:a','176k',str(qa/(path+'.mp4'))],check=True)

def read(k):return wavfile.read(D/(k+'_01.wav'))[1].astype(float)/2**31
if __name__=='__main__':
    takes=[]
    for k,options in [('vo_grandma',[(.91,188,.91,1.077,1.2),(.879,174,.85,1.14,1.8)]),('vo_father',[(.83,126,.84,1.12,.55),(.79,114,.9,1.16,.77)]),('vo_v18',[(.97,126,.92,1.02,.53)])]:
        x=read(k);takes.append((k,x))
        for p in options:takes.append((str(p),voice(x,*p)))
    review('compare',takes)
    other=[(f.stem,wavfile.read(f)[1].mean(1)) for f in sorted((root/'raw').glob('*.wav')) if f.name.startswith(('music-9s','music-12.8','music-5.7'))];review('original',other)
