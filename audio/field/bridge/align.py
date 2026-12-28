"""Check captured game samples against the source waveform, not just dispatch times."""
import numpy as np
from scipy.signal import correlate, resample_poly
from scipy.io import wavfile
import json, subprocess
from verify import HERE, WORK, OUT, write_json, read

meta=json.loads(read(HERE/'movie.json'))
raw=json.loads(read(WORK/'movie_trace.json'))
bank=json.loads(read(OUT/'manifest.json'))['clips']
audio=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(HERE/'kitchen.mp4'),'-vn','-ac','1','-ar','48000','-f','f32le','-']),dtype='<f4').astype('float64')
measure=[]
for evt in raw['events']:
    k=evt['key']
    if k not in ['grandma','chop','bowl','cotton_step']: continue
    t=(evt['frame']-raw['turn_frame']+45)/30
    if t<0: continue
    src=OUT/bank[k][evt['detail']['variant']-1]
    rate,x=wavfile.read(src)
    x=x.astype('float64')
    x=x[:min(len(x),round(rate*(1.82 if k=='grandma' else .14)))]
    start=max(0,round((t-.10)*48000))
    best=(-1,None,None)
    for pitch in ([1.] if k=='grandma' else np.arange(.975,1.026,.001)):
        y=np.interp(np.arange(0,len(x)-1,pitch*rate/48000),np.arange(len(x)),x)
        segment=audio[start:round((t+.1)*48000)+len(y)]
        corr=correlate(segment,y,mode='valid',method='fft')
        power=np.r_[0.,np.cumsum(segment**2)]
        corr/=np.sqrt((power[len(y):]-power[:-len(y)])*(y@y)+1e-12)
        i=int(np.argmax(corr)); strength=float(corr[i]); delay=(start+i)/48000-t
        if strength>best[0]: best=(strength,delay,pitch)
    measure.append({'key':k,'time':round(t,4),'correlation':round(best[0],4),'delay_ms':round(best[1]*1000,2),'pitch':round(best[2],4)})
print(measure)
write_json(HERE/'alignment.json',measure)
