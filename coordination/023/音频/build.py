"""023 · 以项目原声和已有 RC1 角色母带重建独立通话试听。"""
import hashlib, io, json, re, subprocess, wave
from pathlib import Path
import numpy as np
from scipy.io import wavfile
from scipy import signal as sg, ndimage
B=Path(__file__).resolve().parent
R=B.parents[2]; S=48000
for name in ['wav','masters','alternate','qa']: (B/name).mkdir(exist_ok=True)
N=lambda t:round(t*S)
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
def read(p):
    rate,a=wavfile.read(p);x=a.astype(float)/(2**(a.dtype.itemsize*8-1))
    if x.ndim==2:x=x.mean(axis=1)
    return x if rate==S else sg.resample_poly(x,S,rate)
def cut(x,a,b):return x[N(a):N(b)].copy()
def fade(x):
    y=x.copy(); y[:480]*=np.sin(np.linspace(0,np.pi/2,480))**2;y[-1104:]*=np.cos(np.linspace(0,np.pi/2,1104))**2;return y
def proc(x,low,high,n=2):return sg.sosfilt(sg.butter(n,[low,high],btype='bandpass',output='sos',fs=S),x)
def press(x):
    env=np.maximum(ndimage.uniform_filter1d(x*x,1920),1e-14)**.5
    return x/(np.maximum(env,.17*np.max(env))**.29)
def mic(x,phone):
    y=proc(x,88,12000);y=press(y)
    if phone:
        y=proc(y,205,3850,3);y=y+.19*proc(y,850,2150,1); y=np.tanh(.95*y/max(abs(y))); y=proc(y,170,4000)
    else:y=y+.105*proc(y,160,670,1)-.14*proc(y,4900,10800,1)
    return fade(y/np.max(abs(y)))
def loud(x):
    a=subprocess.run(['ffmpeg','-hide_banner','-nostats','-f','f32le','-ar',str(S),'-ac','1','-i','-','-af','ebur128=peak=true','-f','null','-'],input=x.astype('<f4').tobytes(),capture_output=True,check=True).stderr.decode('utf8',errors='replace').split('Summary:')[-1]
    return [float(re.search(k+r':\s+([-0-9.]+)',a)[1]) for k in ['I','Peak']]
def align(x,goal):
    i,p=loud(x); return x*10**(min(goal-i,-3.5-p)/20)
def save(path,x,bits=24):
    a=np.rint(x*(2**(bits-1)-1)).astype('<i4').view(np.uint8).reshape(-1,4)[:,:bits//8].tobytes()
    with wave.open(str(path),'wb') as w:w.setnchannels(1);w.setframerate(S);w.setsampwidth(bits//8);w.writeframes(a)
    y=read(path);assert len(y)==len(x) and np.max(abs(x-y))<=2**(1-bits)*1.6
    return y
def mp3(path):subprocess.run(['ffmpeg','-v','error','-y','-i',str(path),'-b:a','192k',str(path.with_suffix('.mp3'))],check=True)
raw=B/'_source/music-30s-ff71a53fb38f.wav'; h=read(raw)
pickup=B/'_source/music-15s-a3fc03f759cb.wav'
assert pickup.stat().st_size==2880044 and pickup.with_suffix('.dat').stat().st_size==205547
def breathe(x):
    # Follow the pickup's original formants, releasing pitch in the first vowel.
    f,t,z=sg.stft(x,S,nperseg=1056,noverlap=936)
    r=np.random.default_rng(2307)
    air=sg.stft(r.normal(size=len(x)),S,nperseg=1056,noverlap=936)[2]
    env=ndimage.gaussian_filter1d(abs(z)**2,3.0,axis=0)**.5
    w=env*air/(ndimage.gaussian_filter1d(abs(air)**2,3,axis=0)**.5+1e-9)
    wet=sg.istft(w,S,nperseg=1056,noverlap=936)[1][:len(x)]
    wet=proc(wet,235,11000)
    return x*.18+wet*np.std(x)/np.std(wet)
assert raw.stat().st_size==5760044 and raw.with_suffix('.dat').stat().st_size==410788
src=R/'audio/masters/takes'; lock=json.loads((R/'audio/candidates/lock.json').read_text(encoding='utf8'))
for id in ('vo_father','vo_v18'):
    info=lock[id];assert sha(R/'audio/candidates'/info['file'])==info['sha256']
    assert abs(read(src/info['file'])-read(R/'audio/candidates'/info['file'])).max()<.0002
cues={
'vo_v17_023':('爸……你不是说奶奶走了吗？',raw,[.675,3.59]),
'vo_v27_023':('没有。',raw,[14.878,15.678]),
'vo_v27_seen_023':('她刚才看见了……',raw,[27.238,28.638]),
'vo_v02_023':('她看见你打电话了吗？',src/'vo_father_01.wav',None),
'vo_v18_023':('先别让她知道。你就当……什么都没看见。',src/'vo_v18_01.wav',None)}
ledger={};bank={};lines={};alt={}
for id,(text,f,selection) in cues.items():
    is_hero=selection is not None; x=cut(h,*selection) if is_hero else read(f)
    if id=='vo_v27_seen_023':
        first=fade(breathe(cut(read(pickup),.476,.748)))
        first=sg.resample(first,N(.218));first*=np.std(x[:N(.18)])*.83/np.std(first)
        x=np.r_[first[:-N(.022)],first[-N(.022):]+fade(x)[:N(.022)],x[N(.022):]]
    if id=='vo_v18_023':x=x[N(.075):]
    y=align(mic(x,not is_hero),-22.7 if is_hero else -21.4)
    f1=B/'masters'/(id+'.wav');save(f1,y)
    f2=B/'wav'/(id+'.wav'); y=save(f2,y,16);lines[id]=y;bank[id]=[f2.name]
    k=0;v=np.sqrt(np.maximum(ndimage.uniform_filter1d(y*y,N(.008)),0));on=np.flatnonzero(v>v.max()*.04)
    i,t=loud(y);ledger[id]={'text':text,'seconds':round(len(y)/S,6),'LUFS_I':i,'dBTP':t,'signal_ms':[round(on[0]/48),round(on[-1]/48)],'sha256':sha(f2),'master_sha256':sha(f1),'input':f.relative_to(R).as_posix(),'source_sha256':sha(f),'range_seconds':selection,'usage':'仅项目内部试配，商业发行未审'}
    if id=='vo_v27_seen_023':ledger[id]['first_syllable']={'sha256':sha(pickup),'range_seconds':[.476,.748]}
    if is_hero:
        z=align(mic(x,True),-22.7);p=B/'alternate'/(id+'_phone.wav');alt[id]=save(p,z,16);ledger[id]['alternate_phone']={'LUFS_I_dBTP':loud(alt[id]),'sha256':sha(p)}
    print(id,ledger[id]['seconds'],ledger[id]['signal_ms'],i,t)
(B/'manifest_patch.json').write_text(json.dumps({'clips':bank},indent=2),encoding='utf8')
(B/'qa/voices.json').write_text(json.dumps(ledger,indent=2,ensure_ascii=False),encoding='utf8')
fx={k:read(R/f'game/audio/{k}.wav') for k in ('dial','connect','hangup')}; lines.update(fx)
D=lambda k:len(lines[k])/S
c=D('dial')+.55; ask=c+5.18; reply=ask+D('vo_v02_023')+1.54;second=reply+2.05;close=second+D('vo_v18_023')+1.24;end=close+1.39
schedule={};prints={}
for branch,key in [('safe','vo_v27_023'),('seen','vo_v27_seen_023')]:
    plan=[(0,'dial',-7),(c,'connect',-10),(c+.66,'vo_v17_023',0),(ask,'vo_v02_023',0),(reply,key,0),(second,'vo_v18_023',0),(close,'hangup',-8)]
    x=np.zeros(N(end));events=[]
    for i,(t,k,g) in enumerate(plan):
        y=lines[k]*10**(g/20);a=N(t);b=a+len(y);x[a:b]+=y
        gap=(N(plan[i+1][0]) if i<len(plan)-1 else len(x))-b;assert gap>0
        events.append([k,round(a/S,6),round(b/S,6),round(gap/S,6)])
    schedule[branch]=events; prints[branch]=x
# A spotted first attempt is cut in mid-sentence. The shortened gap only marks an edit.
a=N(c+1.67);x=prints['safe'][:a].copy();x[-576:]*=np.cos(np.linspace(0,np.pi/2,576))**2
prints['redial']=np.r_[x,fx['hangup']*10**(-14/20),np.zeros(N(1.10)),prints['seen']]
schedule['redial_edited']={'cancel':a/S,'restart':(len(prints['redial'])-len(prints['seen']))/S,'second_branch':'seen'}
for key,y in prints.items():
    p=B/(key+'.wav');save(p,y);mp3(p);schedule[key+'_print']={'seconds':len(y)/S,'LUFS_I_dBTP':loud(y),'sha256':sha(p)}
(B/'qa/timing.json').write_text(json.dumps(schedule,indent=2),encoding='utf8');print(schedule['seen'])
# Isolated dialogue and sidetone review, without the long dramatic pauses.
arr=[*lines.values()][:5]+list(alt.values());save(B/'_source/review.wav',np.concatenate([np.r_[x,np.zeros(N(.45))] for x in arr]))
