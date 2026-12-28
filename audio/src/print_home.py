"""Binaural editorial reference, no dialogue indications baked into the dry stems.
HRIR copyright (c) 1994 MIT Media Laboratory, see field/binaural/NOTICE.md.
"""
import sys,json,subprocess
from pathlib import Path
import numpy as np
from scipy import signal
root=Path(__file__).resolve().parents[1];sys.path.insert(0,str(root/'field'/'binaural'))
from spatial import room,locate,db,peak,rms,source,out,filt,fade,n,SR
D=root/'demo';D.mkdir(exist_ok=True);rng=np.random.default_rng(8266)
length=62.;mix=np.zeros((n(length),2));marks=[]

def push(at,x):
    k=n(at);count=min(len(mix)-k,len(x));mix[k:k+count]+=x[:count]

def place(at,key,az,el,d,vol,cut=16200,rt=.4,wet=.16,variant=1):
    name=f'{key}_{variant:02}';x=source(name)
    if key in ('vo_father','vo_v18'):x=filt(x,(320,3580),'bandpass',3)
    if key.startswith('vo_'):
        # Smooth peaks on quiet phone syllables. Target separate from environmental levels.
        env=np.maximum(1e-6,signal.sosfiltfilt(signal.butter(2,7,fs=SR,output='sos'),x*x))**.5
        x=x*(np.maximum(env,.009)/.065)**(-.46);x*=.079/rms(x)
    y=room(filt(x,cut),az,el,d,True,rt,wet)
    push(at,y*db(vol));marks.append([round(at,3),name,az,el,d,vol,cut])

def atmosphere(name,az,el,offset,keys,cut):
    x=source(name+'_01');x=np.resize(np.roll(x,n(offset)),len(mix));t=np.arange(len(x))/SR
    # Outdoor layer with independent spectral crossfade through the door.
    curves=np.array(keys); gain=db(np.interp(t,curves[:,0],curves[:,1]));lp=np.interp(t,curves[:,0],curves[:,2]);x=(x*(1-lp)+filt(x,cut)*lp)*gain
    push(0,locate(x,az,el,1))

outside=[(0,-13,.12),(6,-11,.04),(10,-12,.13),(12,-21,.89),(15,-22,.97),(19,-13,.22),(22,-13,.13),(25,-20,.8),(28,-21,.9),(34,-20,.88),(36.7,-11,.14),(39,-10,.12),(41,-24,.87),(46,-28,.91),(54,-23,.63),(57,-17,.47),(61,-13,.22)]
for k,az,el,off,adj in [('wind',-58,14,8,-2),('leaves',53,35,3,-4.5),('insect',97,-15,6,-5),('insect',-108,-10,18,-8)]:
    atmosphere(k,az,el,off,[(t,v+adj,b) for t,v,b in outside],1350)
atmosphere('fire',-40,-22,2,[(0,-40,1),(9,-27,.83),(14,-34,.95),(20,-24,.85),(24,-17,.35),(26,-12,.11),(29,-11,.1),(30,-17,.1),(33,-16,.18),(35,-12,.2),(38,-21,.75),(41,-25,.84),(48,-25,.8),(55,-24,.75),(61,-18,.58)],1080)
place(.93,'dog',68,0,10,-4,4900,.31,.11,2);place(2.74,'dog',-101,-5,15,-7,3300,.24,.10,4)
for i,t in enumerate([.66,1.23,1.87,2.46,3.12]):place(t,'step_path',-11 if i%2 else 11,-40,.86,-9,9300,.19,.095,i+1)
place(3.76,'bolt',-13,-15,.8,-7);place(4.22,'gate',-32,-18,1.1,-6,9800,.25,.12,2)
for j,base in enumerate([5.62,16.62,32.48]):
    t=base
    for i in range([10,11,9][j]):
        t+=rng.uniform(.51,.67);kind='step_wood' if (j,i) in [(0,9),(1,0)] else 'step_cement'
        place(t,kind,(-1)**i*9,-40,1,-13,7950,.58 if 11<t<18 else .28,.12,1+(i+2*j)%6)
        if not i%4:place(t-.074,'cloth',(-1)**i*22,-37,.43,-23,10500,.22,.04,1+(i+j)%6)
place(12.87,'wood_tick',123,50,2,-11,8100,.76,.22,2);place(14.23,'breath',0,-23,.25,-27,6200,.22,.05,1)
beats=json.loads((root/'lab'/'house.json').read_text())['performance']['beats'];t=5.91;i=0
while t<27.4:
    az,d,v,cut=np.array([np.interp(t,[5.9,9,11,13,16,18,21,24,27],row) for row in [[-28,-58,-113,-146,-152,112,38,16,4],[7,4.9,5.1,6.3,6,4.6,3.5,2.2,1.5],[-10,-6,-10,-14,-14,-10,-6,-5,-4],[1950,3620,2010,1050,1140,2280,3390,8900,15000]]]);place(t,'chop',az,-18,d,v,cut,.74 if 11<t<18 else .38,.19,1+(i*7+i//10)%10); t+=beats[i%len(beats)];i+=1
last=marks[-1][0];place(last+.82,'cloth',-8,-21,1.45,-11);place(last+1.17,'bowl',-18,-19,1.65,-11,12000,.42,.17,4);place(last+1.65,'turn',-6,-40,1.64,-12,7200,.42,.13,3)
place(last+2.63,'vo_grandma',6,1,1.34,-2.8,14400,.41,.124)
place(38.47,'cloth',36,-14,.37,-17);place(39.34,'phone',69,-10,.24,-16,4150,.16,.035,1);place(40.86,'phone',95,1,.22,-22,3600,.12,.03,4)
place(41.62,'vo_v17',0,-20,.25,-7.6,12700,.18,.04);place(45.57,'vo_father',69,0,.3,-6.1,5200,.12,.022);place(48.67,'vo_v27',0,-20,.25,-8,12400,.18,.04);place(50.24,'vo_v18',69,0,.3,-6,5200,.12,.022);place(54.5,'phone',78,-14,.34,-20,3560,.17,.03,3)
# Leave the last six seconds to the courtyard. No return of the knife.
mix=fade(filt(mix,36,'highpass'),.73,1.86);mix*=db(-3.5)/peak(mix)
out(D/'home.wav',mix);(D/'timeline.json').write_text(json.dumps(sorted(marks),indent=1),encoding='utf8')
print('greet',last+2.63,'peak',peak(mix),'RMS',20*np.log10(rms(mix)))
for i in range(0,62,5):print(i,round(20*np.log10(rms(mix[n(i):n(i+5)])),2))
subprocess.run(['ffmpeg','-v','error','-y','-i',str(D/'home.wav'),'-codec:a','libmp3lame','-q:a','2',str(D/'home.mp3')],check=True)
subprocess.run(['ffmpeg','-v','error','-y','-i',str(D/'home.wav'),'-filter_complex','[0:a]showwaves=s=640x180:mode=cline:colors=0xecd8ac|0xa2c8af:split_channels=1:rate=12,format=yuv420p[v]','-map','[v]','-map','0:a','-c:v','libx264','-preset','fast','-crf','20','-c:a','aac','-b:a','224k',str(root/'qa'/'monitor.mp4')],check=True)
