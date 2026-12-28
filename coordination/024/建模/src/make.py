"""T024 original geometry. Local +X inward, +/-Z along boundary, ground at y=-.0375."""
import numpy as np, math, random, json, struct, csv
from pathlib import Path
from math import cos,sin,pi,tau
D=Path(__file__).resolve().parent
V=lambda *x:np.array(x,dtype='f');X=V(1,0,0);Y=V(0,1,0);Z=V(0,0,1)
unit=lambda v:v/np.linalg.norm(v)
WALL=[(i%2*1024,i//2*512,1024,512) for i in range(4)]
pine,tin,slate,heart,check,quilt,leaf,soil=[(i%4*512,1024+i//4*512,512,512) for i in range(8)];red=pine
exec((D/'mesh.inc').read_text(encoding='utf8'))
ALL=[];coll=[];lots=[]
def hit(desc,low,high):
    a=V(*low);b=V(*high);at=origin+axes*((a+b)/2);size=b-a
    coll.append([m.name,desc,*np.round(at,4).tolist(),*np.round(size,4).tolist()]);assert min(size)>0

def stick(a,b,radius,mat=pine,color=1.,sides=6,r2=None,end=False):
    if r2 is None:r2=radius
    axis=unit(b-a);u=unit(np.cross(axis,X if abs(axis[0])<.87 else Y));v=np.cross(axis,u)
    ang=r.uniform(0,tau);dirs=[u*cos(ang+tau*i/sides)+v*sin(ang+tau*i/sides) for i in range(sides)]
    left=[a+d*radius for d in dirs];right=[b+d*r2 for d in dirs];base=r.uniform(.012,.64);span=min(.31,radius*4.)
    for i in range(sides):
        k=(i+1)%sides;u0=base+span*i/sides;u1=base+span*(i+1)/sides
        m.poly([left[i],left[k],right[k],right[i]],[(u0,.94),(u1,.94),(u1,.04),(u0,.04)],mat,color,[.77,.82,1.,.95])
    if end:
        for pts in [left,right]:m.poly(pts,[(.5+.474*sin(i*tau/sides+ang),.5+.474*cos(i*tau/sides+ang)) for i in range(sides)],heart if mat==pine else mat,color,rev=pts is left)

def spade(a,b,kind):
    up=unit(b-a);n=unit(np.cross(Z,up))*-1;f=unit(np.cross(n,up));base=a+up*.21
    stick(base,b,.019,pine,1.,8,.015,True);stick(base-up*.048,base+up*.153,.026,tin,.65,7)
    if kind==0:
        for i in range(6):
            t0=i/3-1;t1=(i+1)/3-1
            def lower(t):return a+f*.114*t+up*(.068*t*t)+n*.043*(t*t)
            def upper(t):return base+f*.108*t+n*.036*(t*t)
            m.poly([lower(t0),lower(t1),upper(t1),upper(t0)],[(i/6,1),((i+1)/6,1),((i+1)/6,0),(i/6,0)],tin,.76,[.48,.56,.98,1.])
        for s in [-1,1]:stick(b,b+up*.094+f*s*.064,.012,tin,.76,5)
        stick(b+up*.094-f*.071,b+up*.094+f*.071,.018,pine,.87,7,end=True)
    if kind==1:
        stick(base-f*.238,base+f*.238,.019,tin,.76,6)
        for k in range(-5,6):
            q=base+f*k*.043;stick(q,q-up*.173,.007,tin,.7,5);stick(q-up*.173,q-up*.2+n*.037,.007,tin,.74,4,.004)
    if kind==2:
        for j in range(26):
            d=f*r.uniform(-.158,.158)+n*r.uniform(-.027,.027);stick(base+up*.217,a+d,.008,pine,V(1.,1.01,.7)*r.uniform(.83,1.19),4,.004)
        for t in [.014,.056,.205]:stick(base+up*t,base+up*(t+.021),.034 if t>.1 else .073,pine,V(.96,.32,.23),8)

def foliage(p,axis,width,col,drop=.0,large=False):
    # Folded leaf edges and raised vein.
    side=unit(np.cross(axis,Y if abs(unit(axis)[1])<.91 else X))*width
    tip=p+axis-Y*drop;mid=p+axis*.53+Y*width*.4
    for s in [-1,1]:
        outside=mid+s*side-Y*width*.27
        m.poly([p,outside,mid],[(.5,.98),(.5+s*.45,.5),(.5,.5)],leaf,col,[.63,.86,1.]);m.poly([mid,outside,tip],[(.5,.5),(.5+s*.45,.5),(.5,.02)],leaf,col,[1.,.88,.91])

def vines(z,top,extent,amount):
    for j in range(amount):
        start=z+r.uniform(-extent,extent);span=r.uniform(.35,1.83);p=V(.02,top+.08,start);phase=r.uniform(.0,6.28)
        for k in range(11):
            d=(k+1)/11.;q=V(.102+.026*sin(d*11+phase),top+.047-span*d,start+.154*sin(d*6+phase)+.12*d)
            stick(p,q,.0065 if j%3 else .009,pine,.46,4,.004)
            if r.random()>.26:
                s=(-1)**k;dir=V(r.uniform(.024,.105),r.uniform(-.17,.025),s*r.uniform(.075,.18));tint=r.choice([V(.49,.52,.42),V(.86,.56,.28),V(.65,.62,.48),V(.88,.38,.27)])
                foliage(q,dir,.056*r.uniform(.69,1.28),tint)
            p=q

def old_wall(k):
    end=5.68;tex=[2,0,1,3][k];stone=[V(.79,.81,.73),V(.68,.66,.57),V(.68,.75,.73),V(.84,.8,.68)][k]
    for j in range(3):
        lo=-end+j*(2*end/3);span=2*end/3;mat=WALL[tex if j==1 or k%2 else (tex+2)%4]
        face(V(.014,-.051,lo+span),-Z*span,Y*2.166,mat,stone,(.057*j,.01,.73+.057*j,.999),[.57,.6,.76,.72])
        for s in range(9):
            z=lo+span*(s+.5)/9;y=2.101+r.uniform(-.006,.009);w=span/9-.007
            box(V(-.106,y,z),(.434,.107,w),slate,r.uniform(.48,.77))
            box(V(-.104,y+.07,z),(.295,.047,w),WALL[1],r.uniform(.51,.85))
    # Continuous damp brick base, capping each pier in two courses.
    for z in [-end,-end/3,end/3,end]:
        box(V(.036,1.037,z),(.142,2.171,.293),WALL[1],.71)
        face(V(.109,-.04,z+.143),-Z*.286,Y*2.165,WALL[1],.92,(.533,0,.588,.999),[.48,.51,1.,.91])
        for s in range(2):box(V(-.066,2.157+s*.086,z),(.477-.091*s,.089,.44-.089*s),slate,.56+s*.21)
    for z in ([-3.55,1.64] if k%2==0 else [-2.19,3.85]):vines(z,2.171,.86,9 if k<2 else 7)
    # Different traces on each end wall, away from eye-level route clearance.
    if k in [1,3]:
        for j in range(8):
            q=V(.034,1.05+r.uniform(-.09,.29),r.uniform(-.74,.62))
            face(q,-Z*r.uniform(.063,.195),Y*r.uniform(.15,.33),slate,V(.78,.75,.53) if j%3 else V(.72,.18,.12),(.05,.1,.65,.76))
    else:
        q=V(.046,1.87,.02);stick(q,-Z*.26+q,.013,tin,.71,6)
        for j in range(3):
            p=q-Z*(.04+.085*j);stick(p,p-Y*.131,.004,pine,.53,4)
            for t in range(4):
                k0=p-Y*(.13+t*.047);stick(k0,k0+V(.026,-.079,(-1)**t*.024),.018,pine,V(.95,.175,.07),6,.003,True)

def stack(z,shed=False,old=False):
    length=2.54 if shed else 1.73;width=1.13 if shed else .73
    bottom=-.045;front=width+.093;rows=7 if shed else 5;cols=13 if shed else 9
    for y in [.017,.083]:box(V(width*.5+.07,y,z),(width,.077,length),pine,.55)
    for row in range(rows):
        for k in range(cols):
            zz=z+(k-(cols-1)*.5)*.176+.023*(row%2);cy=.195+row*.151+r.uniform(-.011,.01)
            a=V(.153,cy,zz);b=V(front-.105+r.uniform(-.085,.034),cy+r.uniform(-.019,.013),zz+r.uniform(-.018,.013));radius=r.uniform(.075,.101)
            stick(a,b,radius,pine,r.uniform(.48,.95),7,radius*.95,True)
    if shed:
        # Corrugated retired tin roof. Separate under-rails, lashings, saw-cut ends and open space above the fuel.
        for s in [-1,1]:
            zz=z+s*(length*.5-.065)
            for x,h in [(.201,2.053),(front,1.835)]:
                p=V(x,bottom,zz);stick(p,V(x,h,zz),.053,pine,.72,8,.047,True)
                for dy in [0,.016,.034]:stick(V(x,h-.155+dy,zz),V(x,h-.139+dy,zz),.059,pine,.97,8)
            stick(V(front,.98,zz),V(.318,1.93,zz),.038,pine,.71,6)
            stick(V(.11,2.032,zz),V(front+.18,1.784,zz),.048,pine,.78,7)
            for y in [.314,.714,1.089]:box(V(.635,y,zz),(.999,.089,.055),pine,.83)
        for x in [.27,front]:stick(V(x,2.095-.196*x,z-1.39),V(x,2.095-.196*x,z+1.39),.039,pine,.67,7,end=True)
        def sheet(i,x):return V(x,2.185-.194*x+.024*sin(i*pi*.5)+.01*sin(i*.19+x),z-1.444+i*2.888/120)
        for j in range(120):
            t0=j/120;t1=(j+1)/120;mat=V(.72,.84,.83) if old else V(.84,.71,.66)
            m.poly([sheet(j,.092),sheet(j+1,.092),sheet(j+1,1.537),sheet(j,1.537)],[(t0,.05),(t1,.05),(t1,.95),(t0,.95)],tin,mat*[.74,.92,.81][j//40]);
        for j in range(4):
            zz=z-.47+j*.334
            stick(V(.175,1.218,zz),V(front-.101,1.29,zz+.095),.058,pine,.68,6,.024,True)
    else:
        for s in [-1,1]:stick(V(front,-.052,z+s*.81),V(front,.97,z+s*.81),.031,pine,.72,6,end=True)
    hit('fuel_shed' if shed else 'wood_rick',(.026,-.033,z-length*.5),(front+.04,1.196 if shed else .865,z+length*.5))
    if shed:
        for s in [-1,1]:
            zz=z+s*(length*.5-.065);hit('front_pole',(front-.054,1.196,zz-.054),(front+.054,1.852,zz+.054))

def bed(z,span,w,mode,isolated=False):
    lo=z-span/2;hi=z+span/2;x0=.151 if not isolated else .05;x1=x0+w
    box(V(x0+w*.5,.056,z),(w,.21,span),soil,.67)
    rows=max(2,int(w/.414));each=w/rows
    for s in [-1,1]:
        zz=z+s*span*.5;box(V(x0+w*.5,.06,zz),(w+.113,.226,.089),pine,.67)
        for x in [x0,x1]:stick(V(x,-.049,zz),V(x,.347,zz),.032,pine,.71,6,end=True)
    for x in [x0,x1]:
        for i in range(7):box(V(x,.056,lo+span*(i+.5)/7),(.085,.233+r.uniform(-.022,.03),span/7-.006),WALL[0],r.uniform(.61,.92))
    for i in range(rows):
        x=x0+each*(i+.5)
        for k in range(4):
            def ridge(l):return V(x+each*(l/4-.5),.165+.058*sin(l*pi/4),lo+.035)
            face(ridge(k),ridge(k+1)-ridge(k),Z*(span-.07),soil,.81,(k*.23,.035,k*.23+.23,.95))
        for j in range(int(span/.376)):
            if r.random()<.145:continue
            p=V(x+r.uniform(-.047,.044),.20,lo+.204+j*.376+r.uniform(-.037,.047));phase=r.random()*tau
            if (i+mode)%3==1:
                for q in range(7):
                    d=V(cos(q*2.4+phase),0,sin(q*2.4+phase));foliage(p,d*r.uniform(.047,.10)+Y*r.uniform(.189,.397),.012,V(.49,.68,.59),.02)
            else:
                for q in range(11):
                    d=V(cos(q*2.4+phase),0,sin(q*2.4+phase));rad=.186-.013*q
                    foliage(p,d*rad+Y*(.094+q*.014),r.uniform(.044,.079),V(.66,.76,.54)*(.64+q*.043),.069 if q<4 else .011)
    hit('bed',(x0-.042,-.042,lo-.046),(x1+.042,.213,hi+.046))

def laundry(z,span,mode):
    x=.661;lo=z-span/2;hi=z+span/2
    for zz in [lo,hi]:
        stick(V(x,-.061,zz),V(x,2.185,zz),.036,pine,.86,8,.027,True)
        for j in range(4):stick(V(x,1.985+j*.013,zz),V(x,1.999+j*.013,zz),.037,pine,.62,7)
    def rope(t):return V(x+.018*sin(t*6.283),2.037-.162*sin(pi*t),lo+span*t)
    for i in range(28):stick(rope(i/28),rope((i+1)/28),.006,pine,.88,4)
    details=[(.074,.498,1.156,quilt),(.582,.821,.825,check),(.85,.948,.467,slate)] if mode==0 else [(.055,.254,.733,check),(.31,.68,.923,slate),(.72,.946,.69,quilt)]
    for j,(a,b,h,mat) in enumerate(details):
        tint=(V(.67,.75,.81) if j==1 else V(.91,.82,.73)) if mode==0 else (V(.61,.72,.72) if j==2 else V(.84,.83,.71))
        def drape(u,t):
            val=a+(b-a)*u;phase=u*27+.68*t+1.3*j;d=.036*sin(phase)+.022*cos(phase*.43+2*t)
            return rope(val)+V(.014+d*(.29+.71*t)+.078*t*t,-t*h+.027*cos(12*u)*t*t+.009,.024*sin(4*t+1)*t)
        for q in range(25):
            for k in range(8):
                uv=[(q/25,k/8),((q+1)/25,k/8),((q+1)/25,(k+1)/8),(q/25,(k+1)/8)]
                m.poly([drape(u,t) for u,t in uv],uv,mat,tint,[.82+.169*cos(u*27+.68*t+j*1.3) for u,t in uv])
            p=drape(q/25,0);p1=drape((q+1)/25,0);face(p,p1-p,V(-.044,-.094,0),mat,tint,(q/25,0,(q+1)/25,.108))
        for u in [.069,.931]:box(drape(u,0)+Y*.013,(.044,.094,.018),pine,.96)
        hit('hanging_cloth',(x-.034,1.859-h,lo+a*span),(x+.119,2.064,lo+b*span))
    for zz in [lo,hi]:hit('bamboo_post',(x-.035,0,zz-.035),(x+.035,2.172,zz+.035))

def tools(z,kind):
    box(V(.221,.812,z),(.135,.084,1.35),pine,.78)
    for off in [-.597,.597]:stick(V(.23,-.045,z+off),V(.23,1.18,z+off),.043,pine,.79,6,end=True)
    for j in range(3):spade(V(.474,-.021,z-.423+j*.43),V(.13,1.42+(j%2)*.215,z-.45+j*.438+r.uniform(-.074,.067)),(j+kind)%3)
    hit('farm_tools',(.031,-.038,z-.636),(.503,.851,z+.636))

def trellis(z):
    for zz in [z-1.24,z,z+1.24]:
        for x in [.36,1.59]:stick(V(x,-.05,zz),V(.975,1.397,zz),.021,pine,.88,6,end=True)
    stick(V(.975,1.347,z-1.385),V(.975,1.347,z+1.385),.022,pine,.87,6)
    for j in range(5):
        p=V(.975,1.345,z-1.179+j*.56)
        for q in range(7):
            d=V(.085*sin(1.3*q),-.15,.097*cos(q*.729+j));stick(p,p+d,.004,pine,.59,4);foliage(p+d,V(.059,-.126,.129*(-1)**q),.041,V(.82,.66,.39));p+=d

def capwall(z,length):
    center=V(.002,.743,z);box(center,(.228,1.58,length),WALL[1],.69)
    for side in [-1,1]:
        face(V(side*.119,-.047,z+side*length/2),-Z*side*length,Y*1.58,WALL[2 if side==1 else 0],.93,(.01,.269,.01+length/5.28,1.),[.52,.49,.91,.82]);
    for j in range(11):box(V(0,1.578+r.uniform(-.004,.008),z-length*.5+length*(j+.5)/11),(.354,.1,length/11-.006),slate,r.uniform(.61,.83))
    hit('garden_wall',(-.12,-.05,z-length/2),(.12,1.622,z+length/2))
    vines(z,1.61,.91,6)

for k,(name,cx,cz) in enumerate([('West30_Fuel',-41.865,30.5),('East30_Wash',41.865,30.5),('West48_Quilt',-41.865,48.5),('East48_Tin',41.865,48.5),('WestGarden',-16.4,18.4),('EastGarden',16.5,53.8)]):
    m=Mesh(name);ALL.append(m);origin=V(cx,0.,cz);axes=V(1,1,1) if cx<0 else V(-1,1,-1);r=random.Random(24008+97*k)
    if k<4:old_wall(k)
    if k==0:stack(-3.62,True);bed(3.79,2.89,1.67,1);trellis(3.79)
    if k==1:bed(-3.798,3.03,1.38,2);laundry(-3.798,2.72,1);tools(2.962,0);stack(4.81)
    if k==2:bed(-3.781,3.131,1.44,1);laundry(-3.781,2.869,0);bed(3.504,2.513,1.097,0);tools(5.49,1)
    if k==3:stack(3.81,True,True);bed(-3.992,3.454,1.83,0);trellis(-3.992)
    if k==4:capwall(0,3.849);bed(.02,3.574,1.367,1);trellis(0)
    if k==5:capwall(0,4.492);stack(-1.017);tools(1.21,2)
    m.p=[origin+axes*p for p in m.p];lots.append([name,cx,cz]);print(name,np.min(m.p,0),np.max(m.p,0))
for row in coll:row[2:]=[round(x,4) for x in row[2:]]
with (D.parent/'collision.csv').open('w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f);w.writerow(['lot','part','x','y','z','width','height','depth']);w.writerows(coll)
(D.parent/'qa'/'colliders.json').write_text(json.dumps(coll),encoding='utf8')
exec((D/'save.inc').read_text(encoding='utf8'))
