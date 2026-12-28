"""Domestic resonances, appliances and stove. 48 kHz dry point emitters."""
from foley import Take,SR,time,band,unit,MODES,save
import numpy as np, wave
from pathlib import Path
D=Path(__file__).resolve().parents[1]/'masters'/'home'
D.mkdir(parents=True,exist_ok=True)
MODES.update(elm=[172,264,410,589,856,1207,2050,3321],blade=[550,1112,2417,3613,5423],ceramic=[856,1145,1886,2178,3760,4922,7435],enamel=[472,514,1168,1922,2412,3756,4490],bamboo_stick=[662,1725,3308,5366],clay=[315,429,873,1380,2521,3526],shale=[258,490,754,1193,2023,4298],switch=[440,731,958,1952,3078,5326])
TAU=2*np.pi

def wet(a,at,d,level):
    t=time(d);freq=a.u(420,1260)*np.exp(-t/d*a.u(-.75,.6))
    a.add(at,(np.sin(TAU*np.cumsum(freq)/SR)+.28*np.sin(TAU*np.cumsum(1.97*freq)/SR))*np.exp(-6*t/d)*np.minimum(t/.002,1),level)

def action(k,i):
    a=Take(k,i);u=a.u
    if k=='chop':
        a.puff(.001,u(.29,.43),u(.008,.020),960,9800)
        at=u(.005,.014)
        a.hit(at,'elm',1,u(.013,.022),u(.94,1.05),.6)
        a.hit(at+.0004,'blade',u(.038,.096),.016,u(.97,1.04),.78)
        a.hit(at+.001,'hollow',.46,.022,.86,.2)
        a.puff(at,.68,.013,99,716,.0009);a.puff(at+.003,.48,.009,520,3490,.0008)
        if i%3:a.rub(u(.047,.088),u(.05,.17),.10,510,5500)
        if i%4==0:a.hit(at+.027,'elm',.18,.024,1.01,.45)
    elif k in ['bowl','mug','tile','chopsticks','wok']:
        body={'bowl':'ceramic','mug':'enamel','tile':'shale','chopsticks':'bamboo_stick','wok':'iron'}[k]
        if k in ('bowl','mug'):
            a.hit(.002,'plank',.73,.039,.88,.44);a.hit(.003,body,.61,u(.09,.16),u(.99,1.01),.71)
            a.hit(u(.014,.046),body,.25,.086,1.006,.44);a.rub(.004,.073,.16,300,2500)
        elif k=='tile':
            for at,vol in [(0.002,.58),(u(.036,.085),1),(u(.12,.26),.27)]:a.hit(at,body,vol,.038,u(.8,1.14),.62)
            a.rub(.008,.165,.33,350,4560,125)
        elif k=='chopsticks':
            a.hit(.002,body,1,.027,u(.95,1.1),.72);a.hit(u(.033,.116),'ceramic',.4,.085,1,.83)
            a.hit(u(.14,.235),body,.44,.024,.95,.7)
        else:
            a.hit(.003,body,.7,.086,.56,.6);d=u(.23,.42);a.rub(.012,d,.58,320,8800,180)
            for t in np.arange(.04,d,.024):a.hit(t,body,u(.035,.16),.046,u(.51,.59),.87)
            a.hit(d+.022,body,.36,.098,.55,.65)
    elif k=='water':
        wet(a,.002,.09,.73);a.puff(.002,.62,.012,350,5610);a.hit(.004,'clay',.31,.071,.68,.23)
        for j in range(6):wet(a,u(.01,.18),u(.018,.068),u(.03,.24))
    elif k=='wash':
        a.hit(.003,'ceramic',.64,.08,1,.8);a.rub(.018,.69,.24,640,7500,117);a.rub(.51,.51,.12,340,2700)
        for j in range(91):wet(a,u(.02,.97),u(.016,.046),u(.022,.108))
        a.hit(u(.74,.97),'enamel',.5,.09,.85,.65)
    elif k=='swallow':
        # Two pressure phases, soft tissue closing, short release and liquid transients.
        a.puff(.003,.17,.014,410,3700);a.rub(.003,.149,.25,76,990,79)
        for t,f1,f2 in [(.067,130,373),(u(.152,.202),298,97)]:
            x=time(u(.068,.124));p=TAU*np.cumsum(np.linspace(f1,f2,len(x)))/SR
            a.add(t,unit(band(a.rng.normal(size=len(x)),120,1270)*.72+np.sin(p)*.21)*np.sin(np.pi*x/x[-1]).clip(0)**1.9,.8)
            for z in range(3):wet(a,t+u(.001,.05),u(.015,.043),u(.035,.12))
        a.puff(.243,.21,.022,183,1299)
    elif k=='radio_key':
        a.hit(.002,'switch',.62,.014,.93,.44);a.rub(.006,.05,.24,430,3920);t=u(.046,.084)
        a.hit(t,'switch',1,.023,.73,.48);a.hit(t+.011,'iron',.24,.027,1.3,.69)
    elif k=='phone':
        a.hit(.001,'switch',.64,.012,1.22,.32);a.puff(.032,.19,.029,270,3140)
        a.puff(u(.09,.14),.47,.008,400,3200)
    elif k=='vhs_load':
        a.hit(.001,'switch',.61,.022,.68,.36);a.rub(.03,.38,.32,139,2952)
        t=time(.62);a.add(.264,np.sin(TAU*(158*t+37*t*t))*np.sin(np.pi*t/.62)**.6,.071)
        for at in [.35,.393,.811,.846]:a.hit(at,'switch',u(.35,.68),.029,u(.45,.78),.48)
    x=band(a.y[:a.end+480],42,15500);x[-470:]*=np.linspace(1,0,470)
    save(D/f'{k}_{i:02}.wav',unit(x)*10**(-8/20),a.rng)

def bed(k,d):
    a=Take(k,1);u=a.u;t=time(d+1.27);r=a.rng
    def air(lo,hi):return unit(band(r.standard_normal(t.size),lo,hi))
    def drift(hz):
        z=np.linspace(0,t[-1],int(t[-1]*hz)+3);return np.interp(t,z,u(-1,1,z.size))
    def osc(f,m=0):return np.sin(TAU*f*t+m)
    grid=TAU*50*t+.19*drift(.56)
    if k=='fire':
        y=(air(46,328)+.27*air(377,1947))*(.32+.12*drift(1)+.11*drift(5))
        for start in u(.01,d+1,round(11*d)):
            pos=round(SR*start);x=time(u(.008,.131));click=unit(band(r.standard_normal(x.size),u(300,2100),u(3900,13300)))
            click*=np.minimum(x/.00033,1)*np.exp(-x/x[-1]*8);y[pos:pos+x.size]+=click*u(.03,.61)**2
    elif k=='ballast':
        y=sum(np.sin(grid*n+u(0,6))/(1+n*.26) for n in [2,4,6,8,10,12,18])*(.42+.075*drift(.6))+.28*air(2300,6700)*(.48+.21*np.sin(2*grid))
    elif k=='fan':
        rotor=TAU*2.7*t+.32*drift(.72);y=air(55,538)*(.53+.19*np.cos(rotor*3)+.066*drift(4))+.1*np.sin(grid*2)+.033*np.sin(grid*4)+.19*air(610,2350)*np.maximum(np.sin(rotor),0)**16
    elif k=='tv':y=.17*np.sin(grid)+.052*np.sin(3*grid)+air(1900,10900)*(.48+.06*drift(1))+.024*np.sin(grid*8)
    else:
        f=25 if k=='vhs' else 8.7;gear=TAU*f*t+.23*drift(2)
        y=air(131,1380)*(.43+.126*np.cos(gear))+.22*air(2140,6900)+.107*np.sin(gear*9)+.057*np.sin(gear*18)+.047*np.sin(gear*5)+.21*air(850,3670)*np.maximum(np.sin(gear/(11 if k=='vhs' else 6)),0)**12
    n=round(d*SR);l=len(y)-n;z=np.linspace(0,np.pi/2,l);y[:l]=y[:l]*np.sin(z)+y[n:]*np.cos(z);y=unit(y[:n])*10**(-8/20)
    pcm=np.rint(y*(2**23-1)).astype('<i4')
    with wave.open(str(D/f'{k}_01.wav'),'wb') as h:
        h.setparams((1,3,SR,0,'NONE','not compressed'));h.writeframes(pcm.view('u1').reshape(-1,4)[:,:3].tobytes())
if __name__=='__main__':
    for k in 'chop bowl mug tile chopsticks wok water wash swallow radio_key phone vhs_load'.split():
        for i in range(1,11 if k=='chop' else 7):action(k,i)
    for k,d in dict(fire=29.87,fan=16.47,ballast=12.54,tv=11.24,tape=13.76,vhs=15.21).items():bed(k,d)

