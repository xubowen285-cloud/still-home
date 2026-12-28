import numpy as np, hashlib, pathlib as pl, json, subprocess
from scipy import signal
from scipy.io import wavfile as w
p=pl.Path('../../../game'); clips=[p/'audio/grandma.wav']+[p/'mix/generated'/('vo_'+id+'_023.wav') for id in ['v17','v02','v27','v27_seen','v18']];old=json.load(open('../../023/音频/qa/voices.json',encoding='utf8'))
chain=[]
for f in clips:
 s,x=w.read(f); x=x.astype(float)/32768; rms=20*np.log10(np.mean(x[:len(x)//(s//100)*(s//100)].reshape(-1,s//100)**2,axis=1)**.5+1e-9);rms-=rms.max();idx=np.flatnonzero(rms>-27);print(f.name,len(x)/s,old.get(f.stem,{}).get('sha256')==hashlib.sha256(f.read_bytes()).hexdigest(),[(i.min()*10,i.max()*10+10) for i in np.split(idx,np.flatnonzero(np.diff(idx)>5)+1)])
 print(''.join(' .,-/+*##'[int(np.clip(8+r//4,0,8))] for r in rms));print(''.join(str(i//10%10)+' '*9 for i in range(0,len(rms),10)))
 chain += [signal.resample_poly(x,48000,s),np.zeros(24000)]
w.write('_test/review.wav',48000,np.float32(np.concatenate(chain)))
