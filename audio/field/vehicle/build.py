"""C605–608. Run with project Python, cwd independent. All times are seconds.
Synthesis models have their own repeatable seeds so a changed door cannot shift the road.
"""
from pathlib import Path
import json, wave, subprocess
import numpy as np
from scipy import signal, interpolate
from scipy.io import wavfile

BASE = Path(__file__).resolve().parent
DEST = BASE/'masters'
FX = BASE.parents[1]/'masters'/'fx'
DURATION = 183
SR, FS = 48000, 16000  # all resonators strictly below 8 kHz
T = np.arange(FS*DURATION)/FS
TAU = 2*np.pi

# Indicative driveline curves for a small four-cylinder car. Smooth min/max,
# no quantization of engine frequencies, continuous velocity through each shift.
SPEED = [(0,0),(6,0),(10.6,16),(14,21),(20,32),(26,33),(31,30),(39,39),(48,43),
         (53,37),(59,34),(62,34.5),(67,29),(71,22),(76,24),(84,35),(91,39),
         (103,38),(107,34),(112,34.8),(118,40),(123,42),(129,39),(134,38),
         (136,31),(139,10),(141,0),(165,0),(169.8,18),(176,30),(183,39)]
RPM = [(0,0),(2.51,0),(2.61,198),(2.78,176),(2.98,229),(3.10,215),(3.36,1307),
       (3.73,1050),(4.35,891),(5.66,842),(6.22,1180),(6.71,1130),(10.51,2150),
       (11.14,1470),(16.75,2190),(17.38,1470),(20,1660),(26,1700),(31,1550),
       (39,2010),(41,2090),(41.72,1500),(48,1570),(53,1351),(59,1240),(62,1260),
       (65,1140),(65.57,1460),(71,1120),(76,1220),(84,1800),(91,2010),(94,2020),
       (94.66,1450),(103,1390),(107,1240),(112,1275),(118,1460),(123,1530),
       (129,1420),(134,1380),(136,1150),(137.8,880),(139.4,824),(141,780),
       (141.7,829),(144,801),(152,824),(156,805),(164.64,812),(165.48,1210),
       (166.08,1170),(169.7,2070),(170.38,1420),(176,2180),(176.69,1535),(183,2020)]


def db(v): return 10**(v/20)
def rms(a): return np.sqrt(np.mean(np.square(a)))
def level(a,d): return a*(db(d)/max(1e-16,rms(a)))
def peak(a,d): return a*(db(d)/np.max(np.abs(a)))
def shape(points): return interpolate.PchipInterpolator(*zip(*points))(T)
def local(d): return np.arange(round(d*FS))/FS
def filt(a,l,h,n=2):
    return signal.sosfilt(signal.butter(n,(l,h),fs=FS,btype='bandpass',output='sos'),a)
def air(r,l,h,n=len(T)):
    return level(filt(r.standard_normal(n),l,h),0)
def drift(r,rate):
    x = np.arange(0,DURATION+1+1/rate,1/rate)
    return interpolate.PchipInterpolator(x,r.normal(0,1,x.size))(T)
def add(dst,at,src,hz=FS):
    i = round(at*hz)
    n = min(len(dst)-i,len(src))
    if n>0: dst[i:i+n] += src[:n]
def res(a,fc,q):
    return signal.lfilter(*signal.iirpeak(fc,q,fs=FS),a)
def body(a):
    # Short asymmetric early reflections and flexural modes, without a parking-garage tail.
    y = a + .23*np.roll(a,43)-.14*np.roll(a,81)+.097*np.roll(a,118)
    y[:118] = a[:118]
    return filt(y+.39*res(a,83,3)+.25*res(a,157,5)+.16*res(a,301,4),27,6650)

def transient(r,d,f,decay,hard):
    t = local(d)
    e = (1-np.exp(-t/.00032))*np.exp(-t/decay)
    y = air(r,f*.5,f*2.5,len(t))*.41
    for factor,amp in [(1,.93),(1.55,.51),(2.37,.27),(3.55,.13)]:
        if f*factor>7200: continue
        y += amp*np.sin(TAU*f*factor*r.uniform(.98,1.02)*t)*np.exp(-t*(factor-1)*.26/decay)
    y = e*y + hard*air(r,1160,6600,len(t))*np.exp(-t/.0037)*(1-np.exp(-t/.00021))
    y[-120:] *= np.linspace(1,0,120)
    return y


def door(i):
    r = np.random.default_rng(39100+i)
    u = r.uniform
    t = local(.86)
    x = np.zeros_like(t)
    # First action is the rubber sweep, closure at the event marker, not the file start.
    hit = u(.16,.235)
    x += .168*air(r,110,725,len(t))*np.exp(-((t-hit+.059)/.063)**2)
    add(x,hit-.024,transient(r,.18,u(226,256),.025,.25)*.49)
    add(x,hit,transient(r,.56,u(60,77),u(.049,.083),.05)*2.75)
    add(x,hit+.007,transient(r,.33,u(137,164),.047,.15)*1.32)
    add(x,hit+.015,transient(r,.26,u(480,610),.019,.55)*.83)
    add(x,hit+u(.032,.045),transient(r,.15,u(1070,1220),.012,.5)*.51)
    for k in range(r.integers(3,7)):
        add(x,hit+.07+u(.017,.032)*k,transient(r,.111,u(662,951),.011,.18)*.16*.79**k)
    x += .26*air(r,40,220,len(t))*np.exp(-((t-hit-.016)/.053)**2)
    return peak(body(x),u(-10.8,-8.7)),hit


def engine(speed):
    r = np.random.default_rng(1737)
    drive = np.clip(np.gradient(speed)*FS/4,-1,1)
    load = np.clip(.41+drive*.54+.046*drift(r,2.2),.1,1)
    for shift in [10.87,17.05,41.3,65.24,94.32,170.06,176.3]:
        load *= 1-.64*np.exp(-((T-shift)/.31)**2)
    rpm = shape(RPM)
    rpm += np.minimum(1,rpm/760)*(drift(r,.93)*12+drift(r,8)*5+drift(r,41)*2.4)
    phase = np.cumsum(rpm/(FS*30.))
    # Four independent combustion strengths. A valve click and intake pulse come off
    # the same clock, at a different time and level. Exhaust through a damped enclosure.
    ix = np.flatnonzero(np.diff(np.floor(phase))>0)+1
    ix = ix[(ix>3.084*FS) & (ix<len(T)-84)]
    ix += r.integers(-4,5,len(ix))
    amp = np.array([1.,.94,.89,.975])[np.arange(len(ix))%4]
    amp *= r.uniform(.86,1.14,len(ix))*(.61+.73*load[ix])
    amp[:5] *= [1.24,.66,1.61,1.22,1.06]
    fire = np.zeros_like(T)
    fire[ix] = amp
    fire[ix+9] = -.37*amp
    fire[ix+23] = -.24*amp
    y = 1.22*res(fire,72,1.08)+.87*res(fire,116,1.67)+.49*res(fire,171,2.61)
    y += .17*res(fire,248,2.4)+.064*res(fire,425,3.6)
    y = level(filt(y,29,330),-38.5)
    valves = np.zeros_like(T)
    valves[ix+r.integers(30,75,len(ix))] += amp*r.uniform(.4,1.6,len(ix))
    y += level(filt(res(valves,640,2.2)+.34*res(valves,1550,3),240,1400),-57)
    run = np.interp(T,[3.06,3.25,3.62,4.26],[0,1,.89,.8])
    # Broadband inductive hiss and individual intake bursts soften perfect harmonic locking.
    pulse = np.exp(-np.mod(phase+.33,1)*5.3)
    gas = (air(r,75,225)+.76*air(r,205,555)+.28*air(r,620,1580)+.063*air(r,1710,3810))
    y += level(gas*run*(.65+.65*load)*(.47+.96*pulse),-42.7)
    y += db(-50)*run*(.52+.29*load)*np.sin(phase*np.pi+.13*drift(r,5))
    # Starter solenoid, armature torque ripples, first catch, clutch overruns then releases.
    add(y,2.50,transient(r,.14,582,.016,.44)*.032)
    add(y,2.536,transient(r,.25,152,.026,.36)*.039)
    st = local(.85)
    rate = np.interp(st,[0,.088,.48,.56,.72],[49,152,191,226,305])
    rate += 22*np.sin(phase[round(2.53*FS):round(2.53*FS)+len(st)]*TAU)
    rotor = TAU*np.cumsum(rate/FS)
    env = np.interp(st,[0,.049,.56,.61,.72,.85],[0,1,.85,1,.15,0])
    motor = .43*np.sin(rotor)+.21*np.sin(2*rotor)+.15*np.sin(4*rotor)
    motor += .44*air(r,200,995,len(st))+.21*air(r,1180,2610,len(st))
    add(y,2.53,env*motor*.042)
    add(y,3.132,transient(r,.55,79,.073,.025)*.058)
    add(y,3.218,transient(r,.16,447,.024,.32)*.019)
    return level(body(y),-34.4)


def rolling(speed):
    r = np.random.default_rng(6673)
    v = speed/42
    distance = np.cumsum(speed/(3.6*FS))
    # Vary road aggregate with travelled distance, so it never moves under a stopped car.
    knots = np.arange(0,distance[-1]+6,5)
    texture = interpolate.PchipInterpolator(knots,r.uniform(.79,1.18,len(knots)))(distance)
    grain = np.clip(1+.075*drift(r,13),.7,1.3)
    tread = 1+.053*np.cos(TAU*distance/1.893)+.029*np.cos(TAU*distance/1.911)
    tyres = (.72*air(r,50,113)+air(r,145,283)+.57*air(r,302,648)+.24*air(r,700,2010))
    tyres *= texture*grain*tread*v**.79
    buffeting = air(r,67,229)+.66*air(r,271,584)+.29*air(r,785,1700)+.093*air(r,1800,4410)
    buffeting *= np.clip(.91+.15*drift(r,.7),.43,1.5)*v**1.8
    y = level(tyres,-36)+level(buffeting,-39.3)
    bumps = []
    # Joints and patches excite each axle separately, 2.5 m apart in this model.
    for m in np.cumsum(r.exponential(21,150)+1.8):
        if m>distance[-1]-4: break
        force = r.uniform(.005,.023)
        for axle in (0,2.5):
            i = np.searchsorted(distance,m+axle)
            s = i/FS
            e = force*(v[i]**.69)*(.86 if axle else 1.)
            add(y,s,transient(r,.37,r.uniform(52,83),r.uniform(.038,.065),.023)*e)
            add(y,s+.019,transient(r,.23,r.uniform(122,152),.03,.065)*e*.49)
            bumps.append((s,e))
    return level(body(y),-32),bumps


def interior(speed,bumps):
    r = np.random.default_rng(4020)
    closed = np.interp(T,[.8,1.025,1.08,2.52,2.6,3.1,3.4],[1.34,1.34,.72,.72,.49,.53,1.])
    # Air escaping from door vents, broad warm cabin bed, and soft trim flex.
    y = (.58*air(r,74,180)+air(r,191,414)+.47*air(r,384,800)+.16*air(r,845,2890))
    y *= closed*(.96+.046*drift(r,.59))
    y = level(y,-46.2)
    y += level((air(r,117,270)+.27*air(r,410,1290))*(speed/42),-43.1)
    for s,e in bumps:
        if e<.0125: continue
        for j in range(r.integers(1,4)):
            add(y,s+.038+j*.022,transient(r,.11,r.uniform(338,962),.012,.25)*e*.40*.73**j)
    for s in [5.88,70.2,138.9,140.85,164.84]:
        t = local(.47)
        bend = (.46*air(r,66,207,len(t))+.25*air(r,254,515,len(t))+.067*air(r,360,1990,len(t)))
        bend *= np.sin(np.pi*t/.47)**2*(.76+.17*np.sin(TAU*11*t))
        add(y,s,bend*.015)
    return level(body(y),-41)


def convert(a):
    return signal.resample_poly(a,3,1).astype('float32')

def fade(a,d):
    n = int(d*SR)
    ramp = np.sin(np.linspace(0,np.pi/2,n))**2
    a[:n] *= ramp.reshape((n,)+(1,)*(a.ndim-1))
    a[-n:] *= ramp[::-1].reshape((n,)+(1,)*(a.ndim-1))
    return a


def write(path,a):
    assert np.isfinite(a).all() and np.max(np.abs(a))<.82, path
    r = np.random.default_rng(5172+len(a))
    with wave.open(str(path), 'wb') as f:
        f.setparams((1 if a.ndim==1 else a.shape[1],3,SR,0,'NONE','not compressed'))
        for start in range(0,len(a),SR*8):
            x = a[start:start+SR*8].ravel().astype(float)
            q = np.rint(x*(2**23-1)+(r.random(x.size)-r.random(x.size))*(x!=0)).astype('<i4')
            f.writeframes(q.view('u1').reshape(-1,4)[:,:3].tobytes())

def read(path):
    sr,pcm = wavfile.read(path)
    assert sr==SR and pcm.dtype==np.int32
    return pcm.astype('float32')/2147483648.


def build():
    DEST.mkdir(exist_ok=True); (BASE/'demos').mkdir(exist_ok=True)
    speed = shape(SPEED)
    marks = {}
    for i in range(1,7):
        raw,hit = door(i)
        a = fade(convert(raw),.009)
        name = f'car_door_{i:02}.wav'
        marks[name] = round(hit*SR)
        write(DEST/name,a)
    print('engine',flush=True)
    e = engine(speed)
    print('tyres',flush=True)
    r,bumps = rolling(speed)
    c = interior(speed,bumps)
    for name,x in [('engine',e),('road',r),('cabin',c)]:
        write(DEST/f'car_{name}_01.wav',fade(convert(x),.40))
    # Stereo print. Near-centre engine, diffuse rolling field, door at passenger's right.
    common = convert(e+r+c)
    gen = np.random.default_rng(506)
    side = level(air(gen,285,821)+.32*air(gen,974,3230),-53.4)
    side *= .67+speed/18
    side = convert(side+.23*filt(np.roll(r,21),206,3700))
    x = np.column_stack((common+side,common-side))
    a = read(DEST/'car_door_01.wav')
    add(x[:,1],.8,a*.59,SR); add(x[:,0],.800375,a*.38,SR)
    fade(x,.40)
    write(DEST/'car_01.wav',x)
    # A separate, seamless idle loop. The last two seconds approach the material
    # *immediately preceding* the first sample; crossfade centred on a firing pulse.
    a = x[150*SR:162*SR].copy()
    k = 2*SR
    ref = x[148*SR:150*SR]
    corr = signal.correlate(x[160*SR-1300:162*SR+1300,0],ref[:,0],mode='valid',method='fft')
    end = 162*SR+np.argmax(corr)-1300
    a = x[150*SR:end].copy()
    w = np.linspace(0,np.pi/2,k)[:,None]
    a[-k:] = a[-k:]*np.cos(w)+ref*np.sin(w)
    write(DEST/'car_idle_01.wav',a)
    info = {'rate':SR,'seconds':DURATION,'doors_impact_samples':marks,'loop_frames':len(a),
            'bed':'car_01.wav','hold_loop':'car_idle_01.wav','playhead_s':{
            'door_start':.8,'ignition':2.5,'moving':6,'braking':134,'parked':141,
            'branch':145,'question_window':160,'resume_drive':165,'answer_window':171,
            'hold_crossfade_start':150,'return_crossfade_start':162,'crossfade_length':.8}}
    (BASE/'cues.json').write_text(json.dumps(info,indent=2),encoding='utf8')
    # A single cuff gesture derived from one take. Use the same index at dinner.
    for i in range(1,7):
        a = read(FX/f'sleeve_{i:02}.wav')
        gesture = np.zeros(round(1.88*SR),dtype='float32')
        for s,start,end,gain in [(0,0,.68,.84),(.78,.12,.77,.93),(1.56,.63,1,1.)]:
            frag = fade(a[round(start*len(a)):round(end*len(a))].copy(),.011)
            add(gesture,s,frag*gain,SR)
        gesture = gesture[:np.flatnonzero(gesture)[-1]+81]
        write(DEST/f'car_cuff_{i:02}.wav',gesture)
    audition(x)
    runtime = BASE/'player'/'clips'
    runtime.mkdir(exist_ok=True,parents=True)
    for src in [DEST/'car_01.wav',DEST/'car_idle_01.wav',*sorted(DEST.glob('car_cuff*.wav')),
                *sorted(FX.glob('cloth_*.wav'))]:
        dst = runtime/(src.stem+'.ogg')
        subprocess.run(['ffmpeg','-y','-nostdin','-v','error','-i',str(src),'-c:a','libvorbis',
                        '-q:a','6','-page_duration','100000','-map_metadata','-1',str(dst)],check=True)


def audition(x):
    # The rendered stereo comparisons use take 01 as a fixed C202 test fixture.
    # Production must read the variant actually saved at dinner.
    for branch in ['self','hold']:
        part = x[132*SR:].copy()
        if branch=='self':
            a = read(FX/'cloth_01.wav')
            add(part[:,1],13,a*.45,SR); add(part[:,0],13.00012,a*.35,SR)
        else:
            a = read(DEST/'car_cuff_01.wav')
            add(part[:,0],13,a*.43,SR); add(part[:,1],13.000375,a*.43*.54,SR)
        fade(part,.24)
        write(BASE/'demos'/f'{branch}.wav',part)

if __name__=='__main__':
    build()


