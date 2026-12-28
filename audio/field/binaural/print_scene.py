"""Still Home | C502-509. Print editable near-field Foley and a headphone / speaker pair."""
from spatial import *
import sys,subprocess
sys.path.insert(0,str(AUDIO/'src'))
from foley import Take,unit
M=ROOT/'masters'
D=ROOT/'demo'

def print_foley():
    raw=wav(ROOT/'raw/music-14s-af3439e01cdf.wav').mean(1)
    cuts=[(.385,1.19),(1.823,2.5),(4.738,5.4),(6.84,7.54),(10.047,10.79),(13.014,13.67)]
    for k,(start,end) in enumerate(cuts,1):
        x=filt(raw[n(start):n(end)],(88,7600),'bandpass')
        x=fade(x,.018,.105)
        # Trim pre-roll at -22 dB relative, retaining the low friction preceding the impact.
        first=np.flatnonzero(abs(x)>peak(x)*.0794)[0]
        x=fade(x[max(0,first-n(.013)):],.004,.01)
        out(M/f'worn_sole_{k:02}.wav',unit(x)*db(-10))
    (ROOT/'qa/sole_cuts.json').write_text(json.dumps(cuts))
    for k in range(1,7):
        # Empty slipper. Two contact ridges, rapid launch, grain density falls with speed. No heel or weight.
        a=Take('slip_cast',k);u=a.u;L=u(.56,.94)
        a.rub(.002,.077,.18,200,2900,245,1.0,.24)
        a.rub(.021,L,.69,188,4100,115,.68,.56)
        a.drag(.025,L*.88,'sole',.39,u(245,355),u(1.1,1.6),.006,.85)
        for j in range(27):
            f=u(0,.98)**1.7
            a.puff(.035+f*L,.18*(1-f)**.5,u(.003,.009),510,4500)
        a.puff(.04+L,.095,.018,121,1200);a.rub(.027+L,.09,.08,440,2100)
        out(M/f'slip_cast_{k:02}.wav',fade(unit(a.y[:a.end])*db(-9),.001,.017))
        # Small pulls up the fingers in two stages. Separate skin, thread and seam friction.
        a=Take('finger_draw',k);u=a.u
        for t0,amp in [(0,.85),(u(.43,.61),1.)]:
            width=u(.225,.391)
            a.rub(t0+.001,width,.52*amp,148,3110,91,1.2,.27)
            a.rub(t0+.027,width*.9,.31*amp,856,7600,230,.9,.56)
            a.drag(t0+.043,width*.73,'nail',.08*amp,u(890,1600),1.1,.002,.64)
            a.puff(t0+width-.019,.14,.019,286,2650,.011)
        out(M/f'finger_draw_{k:02}.wav',fade(unit(a.y[:a.end])*db(-10),.001,.02))
    x=wav(ROOT/'raw/music-28s-42fba50f1a96.wav'); x=filt(x,(54,4700),'bandpass')
    # Crossfade the end into the beginning, then play from the end of the overlap.
    m=n(3.38);a=np.linspace(0,np.pi/2,m)[:,None]; y=x[m:].copy()
    y[-m:]=np.sin(a)*x[:m]+np.cos(a)*x[-m:]
    out(M/'pane_air_01.wav',y*db(-29)/rms(y))

# Time, take, bearing relative to nose (+ right), height, distance, peak dB before propagation, semantic id.
CUES=[]
def mark(t,key,az,el,d,level,id): CUES.append([t,key,az,el,d,level,id])
for t,num,az,d,el in [(1.42,2,-157,5.8,-10),(2.41,5,-151,4.71,-10),(3.25,3,-141,3.7,-10),(4.05,1,-125,2.65,-20),(4.99,6,-97,1.78,-30),(5.83,4,-74,1.13,-40)]:
    mark(t,f'worn_sole_{num:02}',az,el,d,-11,'C502')
mark(6.54,'cloth_04',-69,25,.91,-18,'C502');mark(6.9,'bed_load_02',-70,-15,.9,-13,'C502')
for i,t in enumerate([8.12,9.08,10.23]):mark(t,f'quilt_{[3,1,4][i]:02}',-33,-12,.68,-15-i,'C502')
mark(12.77,'sleeve_02',-30,-20,.48,-16,'C503');mark(13.43,'sheet_02',-12,-15,.56,-19,'C503')
mark(15.92,'bed_release_04',-70,-15,.92,-12,'C504')
for t,num,az,d in [(16.77,1,-76,1.22),(17.58,5,-105,2.04),(18.41,4,-137,3.18),(19.33,2,-150,4.45),(20.36,6,-161,5.9)]:mark(t,f'worn_sole_{num:02}',az,-30,d,-11,'C504')
# Time cut is an edit for A/B, never a timed trigger in the game.
mark(26.3,'cloth_03',-58,20,.96,-20,'C502');mark(26.92,'bed_load_03',-68,-21,.87,-13,'C502')
mark(28.93,'quilt_05',-43,-13,.61,-16,'C502');mark(30.16,'quilt_02',-35,-13,.61,-17,'C502')
mark(33.24,'slip_cast_05',-85,-38,1.16,-11,'C505');mark(34.6,'slip_cast_02',-89,-38,1.17,-12,'C505')
mark(37.78,'bed_load_05',-68,-20,.7,-17,'C506');mark(38.23,'finger_draw_01',-38,-20,.44,-17,'C506')
mark(40.09,'finger_draw_04',-42,-20,.41,-19,'C506')
mark(45.35,'bracelet_03',-54,-30,.58,-13,'C508');mark(47.13,'bracelet_03',104,10,.21,-15,'C508')
mark(54.35,'palm_06',-26,-10,.37,-13,'C509')

def mix(phones):
    y=np.zeros((n(61),2));pane=wav(M/'pane_air_01.wav');t=np.arange(len(y))/SR
    gain=np.interp(t,[0,1,9,13,20,23,25,27,32,36,39,43,47,50,53,56,61],[-9,-6,-7,-10,-6,-6,-16,-6,-7,-10,-7,-15,-18,-9,-11,-11,-7])
    y+=np.tile(pane,(3,1))[:len(y)]*db(gain[:,None]); del gain
    for key,az,el,level in [('wind_01',-129,20,-45),('leaves_01',115,20,-46),('insect_01',73,0,-61)]:
        x=filt(source(key),1950 if 'insect' not in key else 3000);x=np.tile(x,1+len(y)//len(x))[:len(y)]
        if 'insect' in key:x*=np.interp(t,[0,8,11.2,21,22.7,31,33,60],[1,1,0,0,.88,.88,0,0])
        z=locate(x,az,el,3,phones)[:len(y)]; y+=z*(db(level)/rms(z))
    for at,key,az,el,d,level,event in CUES:
        x=source(key)
        if key.startswith('bed_'):
            x=filt(x,1750); level-=3
        if key.startswith(('finger_', 'sheet','sleeve')):
            x=filt(x,4900);level-=2
        if key.startswith('slip_cast'):x=filt(x,3700);level-=3
        if key.startswith('quilt'):level-=1
        if key.startswith('worn_sole'):
            x=filt(x,5700);level+=1
        x=x/peak(x)*db(level)
        if d>2:x=filt(x,22500/(d**1.12))
        if 'slip_cast' in key:
            z=0
            for j in range(5):
                f=np.linspace(0,4,len(x))**.81/(4**.81)*4
                w=np.clip(1-np.abs(f-j),0,1)
                z+=room(x*w,az-j*15,el+j*5,d+j*.65,phones,.33,.19)
        else:z=room(x,az,el,d,phones,.33,.12 if d<.6 else .21)
        y[n(at):n(at)+len(z)]+=z
    # Body signal is listener bound. Remove long room tail from the raw breath by keeping only soft onsets.
    b=wav(AUDIO/'raw/music-16s-aedb94776c97.wav').mean(1)
    for start,src,le,level in [(0.22,3.96,1.19,-27),(7.33,7.24,.95,-30),(11.49,.29,1.05,-29),(21.83,11.24,1.14,-26),(27.87,13.83,.87,-31),(31.13,4,1.03,-29),(36.11,7.23,1.1,-29),(42.05,11.27,1.15,-29),(50.39,13.82,1.01,-27),(57.54,.34,1.07,-29)]:
        x=fade(filt(b[n(src):n(src+le)],(220,3400),'bandpass'),.23,.38);y[n(start):n(start)+len(x)]+=(x*db(level-3)/peak(x))[:,None]
    y=fade(y,.78,2.24);y*=db(-5.6)/peak(y)
    dst=D/('pillow.wav' if phones else 'stereo.wav');out(dst,y)
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(dst),'-codec:a','libmp3lame','-q:a','2',str(dst.with_suffix('.mp3'))],check=True)
    print(dst.name,'peak, rms',20*np.log10([peak(y),rms(y)]))

if __name__=='__main__':
    print_foley();D.mkdir(exist_ok=True);(D/'marks.json').write_text(json.dumps(CUES,indent=1));mix(True);mix(False)
