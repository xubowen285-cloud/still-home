from pathlib import Path
import numpy as np, json
from scipy.io import wavfile
from scipy import signal
from foley import SR,band,save,unit
root=Path(__file__).resolve().parents[1]; out=root/'masters'/'takes'; out.mkdir(exist_ok=True,parents=True)
rng=np.random.default_rng(39451); log={}

def take(source,clips):
    f,=list((root/'raw').glob(f'music-{source}s-*.wav')); sr,x=wavfile.read(f);assert sr==SR
    mono=x.mean(1)/32768
    for key,parts in clips.items():
        if isinstance(parts[0],tuple): ranges=parts
        else:ranges=[parts]
        name=key.rsplit('_',1)[0];is_vo=name.startswith('vo_');is_breath=name=='breath';y=[]
        for start,end in ranges:
            b=band(mono[round(start*SR):round(end*SR)],95 if is_breath else 72,9600 if is_breath else 14600)
            # Gentle noise expansion using an RMS envelope. Avoid raising mic floor in quiet breaths.
            if is_breath:
                env=signal.sosfiltfilt(signal.butter(2,11,fs=SR,output='sos'),b*b).clip(0)**.5
                b*=np.interp(20*np.log10(env+1e-9),[-75,-66,-55],[.04,.22,1])
            n=int(SR*(.092 if is_breath else .021));b[:n]*=np.sin(np.linspace(0,np.pi/2,n))**2;b[-n:]*=np.cos(np.linspace(0,np.pi/2,n))**2;y.append(b)
        s=np.concatenate(y);s=unit(s)*10**(-8/20)
        save(out/(key+'.wav'),s,rng);log[key]={'source':f.name,'seconds':ranges,'type':'对白试配，待逐句听审' if is_vo else '非语言音效','duration':round(len(s)/SR,4)}

take(13,{f'dog_0{i+1}':r for i,r in enumerate([(.22,1.58),(3.02,4.47),(5.93,7.51),(8.41,9.85),(10.73,12.02)])})
take(16,{f'breath_0{i+1}':r for i,r in enumerate([(.17,2.52),(4.08,6.35),(7.12,9.37),(11.14,13.09),(13.86,15.93)])})
# Speech takes are proposals. No random selection between lines or alternate endings.
take(12,{'vo_grandma_01':[(.961,1.925),(2.56,3.48)],'vo_v03_01':(6.02,7.38),'vo_v11_01':[(8.04,10.08),(10.57,11.67)]})
take(9,{'vo_father_01':(2.067,3.56),'vo_v16_01':(6.44,8.62)})
take(28,{'vo_v04_01':(7.12,9.52),'vo_v06_01':(10.31,13.11),'vo_v07_01':(13.96,16.14),'vo_v08_01':(16.71,20.75),'vo_v09_01':(21.4,24.28),'vo_v10_01':(25.02,27.76)})
take(11.8,{'vo_v15_a_01':(.23,5.4),'vo_v15_b_01':[(6.21,7.14),(1.13,3.14),(9.19,11.71)]})
take(12.8,{'vo_v18_01':[(3.31,4.56),(5.06,7)],'vo_v21_01':(10.68,12.64)})
take(8.8,{'vo_v17_01':(3.148,4.695),'vo_v27_01':(6.81,7.58)})
take(12.7,{'vo_v19_01':(1.68,3.18),'vo_v20_01':(5.56,6.95),'vo_v22_01':(9.49,12.24)})
(root/'qa'/'cuts.json').write_text(json.dumps(log,indent=2,ensure_ascii=False),encoding='utf8')



