"""Rebuild the public, subtitle-only dialogue timing tracks and procedural effects.
No source recordings or private casting data are needed. Pass a destination directory.
"""
from pathlib import Path
from array import array
from math import sin,cos,pi,tau,exp,tanh
import argparse,sys,wave,random

VOICE32={'grandma':69035,'father':80178,'father2':173315}
VOICE48={'vo_v02_023':80980,'vo_v04_01':117504,'vo_v06_01':137088,'vo_v08_01':197798,
 'vo_v09_01':141005,'vo_v10_01':134150,'vo_v11_01':153734,'vo_v15_a_01':244438,
 'vo_v15_b_01':258149,'vo_v16_01':113011,'vo_v17_023':139920,'vo_v18_023':154879,
 'vo_v22_01':134640,'vo_v27_023':38400,'vo_v27_seen_023':76608}
BARK_SIZES=[65280,69600,75840,69120,61920]
RATE=48000


def resonator(samples,hz,width):
    r=exp(-pi*width/RATE);k=2*r*cos(tau*hz/RATE);b=r*r
    y1=y2=0.;out=[]
    for x in samples:
        y=k*y1-b*y2+x
        out.append(y);y1,y2=y,y1
    peak=max(map(abs,out)) or 1.
    return [x/peak for x in out]


def mix(n,noise,bands):
    out=[0.]*n
    for f,w,g in bands:
        for i,v in enumerate(resonator(noise,f,w)):
            out[i]+=g*v
    return out


def breath():
    n=112800;rng=random.Random(731)
    samples=[rng.uniform(-1,1) for _ in range(n)]
    output=[0.]*n
    for start,duration,level,bands in [(.055,.846,.67,[(680,290,.68),(1380,550,.88),(2940,1150,.48)]),
                                       (1.01,1.252,1.,[(445,180,.79),(951,370,.70),(1850,980,.41)])]:
        for i,x in enumerate(mix(n,samples,bands)):
            t=i/RATE; phase=(t-start)/duration
            if 0.<phase<1.:
                output[i]+=x*level*sin(pi*phase)**1.5*(1.05-.47*phase+.037*sin(t*41)+.067*sin(t*18))
    return output


def bark(index):
    n=BARK_SIZES[index];rng=random.Random(1991+index)
    seq=[(.062,1.)]
    if index in [0,2,3]:seq.append((.43+index*.057,.65))
    if index==2:seq.append((.913,.41))
    raw=[0.]*n
    for anchor,level in seq:
        length=rng.uniform(.215,.326);fundamental=rng.uniform(213,351);phase=0.;mod=0.
        for i in range(int(length*RATE)):
            t=i/RATE;u=t/length
            mod=mod*.93+.023*rng.uniform(-1.,1.)
            pitch=fundamental*(.72+.77*exp(-((u-.175)/.23)**2)-.18*u+mod)
            phase+=tau*pitch/RATE
            burst=tanh(2.9*sin(phase)+.93*sin(phase*1.98+.25)+.59*sin(phase*.51))
            air=rng.uniform(-1.,1.)
            envelope=(1.-exp(-u*27.))*(1.-u)**1.68
            raw[int(anchor*RATE)+i]+=level*envelope*(burst*(1.-.8*u)+(.46+u)*air)
    out=mix(n,raw,[(512,286,.86),(1030,363,.55),(1900,700,.28)])
    for step,weight in [(1897,.18),(4121,.11),(8815,.055)]:
        for i in range(n-1,step-1,-1):out[i]+=weight*out[i-step]
    return out


STEPS={'slipper':[15456,14304,17088,13488,15888,14688],
       'slipper_fast':[8064,9216,7584,8592,8832,8208],
       'sole_brake':[20208,16992,15072,18816,15888]}


def shoe(kind,index,n):
    fast=kind=='slipper_fast';brake=kind=='sole_brake'
    rng=random.Random(1293+index+57*fast+127*brake)
    nudge=rng.uniform(.88,1.15)
    heel=rng.uniform(.009,.021)
    toe=heel+(.028 if fast else (.101 if brake else .061))*nudge
    noise=[rng.uniform(-1,1) for _ in range(n)]
    hiss=mix(n,noise,[(843,580,.4),(1855,980,.48),(3270,1750,.22)])
    mid=mix(n,noise,[(180,70,.56),(290,122,.29),(490,186,.23)])
    result=[0.]*n
    for i in range(n):
        t=i/RATE;a=t-heel;b=t-toe;u=i/n
        if a>=0.:
            force=exp(-a*(68 if fast else 52))*(1.-exp(-a*780))
            result[i]+=force*(.76*mid[i]+.6*sin(a*113*tau*nudge)+.22*hiss[i])
        if b>=0.:
            force=exp(-b*72)*(1.-exp(-b*1680))
            result[i]+=force*(.31*mid[i]+.38*hiss[i]+.24*sin(b*255*tau*nudge))
        vel=sin(pi*u)**1.6*(1.+.11*sin(113*t)+.06*sin(156*t))
        result[i]+=vel*(hiss[i]+.52*mid[i])*(.31 if brake else .094)
        result[i]*=min(1.,(1.-u)*9.)
    return result


def write(root,key,rate,frames,signal=None):
    path=root/(key+'.wav');path.parent.mkdir(exist_ok=True,parents=True)
    if signal is None: pcm=bytes(frames*2)
    else:
        assert len(signal)==frames
        scale=13934/max(map(abs,signal));data=array('h',(round(x*scale) for x in signal))
        data[0]=data[-1]=0
        if sys.byteorder!='little':data.byteswap()
        pcm=data.tobytes()
    with wave.open(str(path),'wb') as w:
        w.setparams((1,2,rate,frames,'NONE','not compressed'));w.writeframes(pcm)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('output',type=Path)
    target=p.parse_args().output/'game';fx=target/'mix'/'generated'
    for k,n in VOICE32.items():write(target/'audio',k,32000,n)
    for k,n in VOICE48.items():write(fx,k,RATE,n)
    for kind,sizes in STEPS.items():
        for i,n in enumerate(sizes):write(fx,f's23_{kind}_{i+1:02d}',RATE,n,shoe(kind,i,n))
    write(fx,'breath_01',RATE,112800,breath())
    for i,n in enumerate(BARK_SIZES):write(fx,f'dog_{i+1:02d}',RATE,n,bark(i))

if __name__=='__main__':main()
