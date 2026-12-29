"""Original game tension texture, no melody/sample/provider. Deterministic dry low resonances."""
import math,random,wave,array,hashlib
from pathlib import Path
R=24000;D=16;rand=random.Random(42019);out=array.array('h');lp=0.;slower=0.;ph=0.
for i in range(R*D):
 t=i/R
 # Filtered broadband texture with a slow breathing shift and inharmonic resonances.
 white=rand.uniform(-1,1);lp=.955*lp+.045*white;slower=.993*slower+.007*white
 envelope=min(1.,t/2.,(D-t)/2.)**1.5
 ph+=2*math.pi*(43.2+1.1*math.sin(2*math.pi*.071*t))/R
 v=.010*math.sin(ph)+.007*math.sin(2*math.pi*61.83*t+.7*math.sin(2*math.pi*.043*t))+.0038*math.sin(2*math.pi*173.15*t+.8*math.sin(2*math.pi*.09*t))+.043*lp+.048*slower
 sample=int(max(-.08,min(.08,envelope*v*(.77+.18*math.sin(2*math.pi*.117*t))))*32767)
 out.append(sample)
p=Path(__file__).with_name('first_watch_pressure.wav')
with wave.open(str(p),'wb')as w:w.setparams((1,2,R,len(out),'NONE','not compressed'));w.writeframes(out.tobytes())
print(p.name,p.stat().st_size,hashlib.sha256(p.read_bytes()).hexdigest(),'peak',max(map(abs,out)),'RMS',math.sqrt(sum(x*x for x in out)/len(out)))
