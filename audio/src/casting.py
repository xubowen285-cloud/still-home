from voices import *
from scipy.signal import resample_poly
from scipy.ndimage import uniform_filter1d

def get(s,start,end):
    f=next((root/'raw').glob('music-'+str(s)+'s-*.wav'));x=wavfile.read(f)[1].mean(1)/32768
    a=band(x[round(start*SR):round(end*SR)],70,13500);k=900;a[:k]*=np.linspace(0,1,k);a[-k:]*=np.linspace(1,0,k);return a

def natural(x,target,formant,slow,old):
    y=voice(x,formant,target,.94,slow,min(1.23,old))
    # Laryngeal irregularity: mild periodic time variation for voiced material, without doubling.
    t=np.arange(len(y))/SR
    env=np.sqrt(np.maximum(uniform_filter1d(y*y,960),0))
    trem=old*(np.sin(2*np.pi*5.07*t+.7*np.sin(2*np.pi*1.3*t))*.00031+.000035*np.cos(2*np.pi*17.1*t))
    y=np.interp(t+trem,t,y)
    y=y+.16*band(y,480,1640)-.17*band(y,4600,15000)
    # Compress the brief articulatory peaks without gating the tails.
    env=np.sqrt(np.maximum(uniform_filter1d(y*y,round(.041*SR)),0))
    y*=np.maximum(env,.013)**(-.41)
    y=np.tanh(unit(y)*1.85)
    return unit(y)*10**(-4.0/20)

def print_candidates():
    a=np.r_[get(12,.961,1.925),get(12,2.56,3.48)]
    b=get(9,2.067,3.56);c=np.r_[get(12.8,3.31,4.56),get(12.8,5.06,7)]
    d=np.r_[get(11.8,.30,.91),get(5.7,2.82,5.32)]
    items=[('V01',natural(a,180,.927,1.115,2.75)),('V01b',natural(a,163,.945,1.09,3.3)),('V02',natural(b,122,.812,1.11,.55)),('V18',natural(c,123,.944,1.035,.49)),('V17',natural(d,140,.864,.983,.28)),('V16',natural(get(9,6.44,8.62),121,.84,1.08,.49))]
    review('new',items)
if __name__=='__main__':print_candidates()

def master():
    import hashlib, shutil
    notes=json.loads((qa/'cuts.json').read_text(encoding='utf8'));rng=np.random.default_rng(520)
    editable={}
    # Target roles are one family. Each treatment follows the same source speaker.
    for key in [k[:-3] for k in notes if k.startswith('vo_')]:
        x=read(key)
        med=pitch(x)[1]
        if key=='vo_grandma': args=(177,.925,1.125,2.09)
        elif key=='vo_father':args=(122,.812,1.13,.55)
        elif key=='vo_v18':args=(123,.944,1.035,.49)
        elif key=='vo_v16':args=(121,.84,1.08,.49)
        elif key=='vo_v21':args=(118,1.,1.04,.18)
        elif key in ['vo_v17','vo_v27']:args=(134,1.026,1.21,.14)
        elif key in ['vo_v15_a','vo_v15_b']:args=(134,.83,.985,.32)
        else:args=(np.clip(med*.8,157,185),.943,1.02,1.59)
        y=natural(x,*args);y[:480]*=np.linspace(0,1,480);y[-840:]*=np.linspace(1,0,840)
        file=D/(key+'_01.wav');save(file,y,rng)
        info=notes[key+'_01'];info.update({'type':'试配，放行状态见 qa/听审.md','duration':len(y)/SR,'role_processing':args,'f0_hz_before':pitch(x).tolist(),'f0_hz_after':pitch(y).tolist(),'rms_db':round(float(10*np.log10(np.mean(y*y))),2)})
        if key in ('vo_grandma','vo_father','vo_v18','vo_v17','vo_v27'):
            p=root/'candidates';p.mkdir(exist_ok=True);file16=p/(key+'_01.wav');wavfile.write(file16,SR,np.rint(y*32767).astype('<i2'));editable[key]={'file':file16.name,'sha256':hashlib.sha256(file16.read_bytes()).hexdigest(),**info};print(key,info['duration'],info['f0_hz_after'],info['rms_db'])
    (root/'candidates'/'lock.json').write_text(json.dumps(editable,indent=2,ensure_ascii=False),encoding='utf8');(qa/'cuts.json').write_text(json.dumps(notes,indent=2,ensure_ascii=False),encoding='utf8')
    for i,part in enumerate([['vo_grandma','vo_father','vo_v18','vo_v17','vo_v27','vo_v19','vo_v20','vo_v21','vo_v22'],['vo_v03','vo_v04','vo_v06','vo_v07','vo_v08','vo_v09','vo_v10','vo_v11'],['vo_v15_a','vo_v15_b','vo_v16']]):review('lines'+str(i),[(k,read(k)) for k in part])


