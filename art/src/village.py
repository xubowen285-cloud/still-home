"""Field edges, late-autumn trees, village silhouette and overhead wires."""
from house import *
def leaf(p,axis,width,k):
    axis=V(axis);p=V(p)
    side=axis.cross(V((0,0,1))).normalized()*width
    if width>.06:
        rows=[];faces=[]
        for i in range(9):
            t=i/8;m=p+axis*t+V((0,0,.056*sin(pi*t)))
            w=sin(pi*t*.96+.046)**.64*(.71+t*.51)
            for j in range(5):
                s=j*.5-1
                rows.append(m+side*s*w*r(.91,1.09)+V((0,0,s*s*w*.048+r(-.01,.01))))
                if j and i:
                    a=i*5+j;faces.append((a-6,a-1,a,a-5))
        geometry(k,rows,faces,smooth=True)
        tube('sage',p,p+axis*.58+V((0,0,.051)),.009,.003,n=5)
        return
    mid=p+axis*.45;end=p+axis
    geometry(k,[p,mid+side,mid+V((0,0,width*.29)),mid-side,end],
             [(0,3,2,1),(1,2,3,4)])
def tuft(x,y,z,size):
    for j in range(8):
        a=r(0,6.28);w=r(.008,.026)*size
        P=V((x+r(-.055,.055)*size,y+r(-.055,.055)*size,z))
        B=P+V((cos(a)*r(.015,.096),sin(a)*r(.015,.096),r(.084,.18)))*size
        C=B+V((cos(a)*.103,sin(a)*.103,r(-.06,.16)))*size
        u=V((-sin(a),cos(a),0))*w
        geometry(R.choice(['olive','sage2','green','straw','ochre']),[P-u,P+u,B+u*.72,B-u*.72,C],[(0,1,2,3),(3,2,4)])
def fruit(p):
    x,y,z=p
    tube('persimmon',(x,y,z-.067),(x,y,z-.052),.017,.043,8,False)
    tube('persimmon',(x,y,z-.052),(x,y,z-.022),.043,.042,8,False)
    tube('persimmon',(x,y,z-.022),(x,y,z-.008),.042,.018,8,False)
    tube('olive',(x,y,z-.014),(x,y,z+.013),.026,.003,6,False)
def tree(pos,size,rich=False,poplar=False):
    def limb(p,axis,w,depth):
        q=p+axis
        m=p+axis*.52+V((r(-1,1),r(-1,1),r(-.45,.45)))*w*.88
        tube('bark',p,m,w,w*.84,8 if depth>1 else 5,cap=False)
        tube('bark',m,q,w*.855,w*.59,8 if depth>1 else 5,cap=False)
        if depth:
            for j in range(3 if rich or depth>1 else 2):
                an=r(-.75,.75)+j*2*pi/3
                v=V((cos(an),sin(an),r(.11,1.45) if not poplar else r(1.54,3.72)))
                v=(v.normalized()+axis.normalized()*(.52 if j else 1.28)).normalized()
                st=q if j!=2 else m
                limb(st,v*axis.length*r(.47,.76),w*r(.395,.615),depth-1)
        else:
            if not rich and abs(pos[0])<20 and abs(pos[1])<16:
                # Narrow shoots continue beyond the cut ends of pollarded trees.
                axis_n=axis.normalized()
                for j in (0,1):
                    fork=(axis_n+V((.48*cos(p.x*11+j*3.12),.51*sin(p.y*13+j*3.12),.27))).normalized()
                    a=q if not j else m.lerp(q,.37)
                    b=a+fork*(.14+axis.length*.32)
                    c=b+(fork+V((.077,.131,.195)))*(.085+axis.length*.17)
                    tube('bark',a,b,w*.48,w*.175,n=5,cap=False)
                    tube('bark',b,c,w*.181,.0015,n=4,cap=False)
            if rich and R.random()<.24:fruit(q)
            for j in range(5 if rich else 3):
                a=r(0,6.28)
                v=V((cos(a),sin(a),r(-1,.5)))*r(.065,.16)*min(size,1.5)
                leaf(q-axis*r(.01,.77),v,v.length*.26,R.choice(['leaf1','leaf2','leaf3','ochre','olive']))
    base=V(pos)
    top=base+V((.11,-.12,1.84))*size
    tube('bark',base,top,.187*size,.123*size,10)
    for i in range(5 if rich else 4):
        a=i*2.395
        limb(top-V((0,0,i*.10*size)), V((cos(a),sin(a),r(.8,2.66) if not poplar else r(1.9,3.3)))*size*r(.7,1.04),.103*size,4 if rich else 2)
        if rich:tube('bark',base+V((0,0,.6)),base+V((cos(a)*.58,sin(a)*.58,0)),.112,.046)
def garden():
    setg('D01_Ground')
    box('soil',(0,0,-.324),(122,122,.526))
    box('cement',(-.36,-4.02,-.058),(9.32,8.1,.11))
    box('path',(0,-10.15,-.042),(74,4.37,.061))
    box('soil',(3.56,-5.963,-.035),(2.87,3.4,.187))
    setg('D02_KitchenGarden')
    for y in [-4.218,-7.692]:
        for j in range(11):
            box(R.choice(['redbrick','bluebrick']),(2.156+j*.272,y,.067),(.262,.13,.151),(0,r(-.11,.12),r(-.067,.067)))
    for x in [2.106,4.927]:
        for j in range(13):box('bluebrick',(x,-4.363-j*.257,.071),(.11,.248,.148),(r(-.057,.057),0,0))
    for i in range(3):
        x=2.538+i*.733
        box('soil',(x+.088,-5.94,.064),(.46,3.23,.103))
        for j in range(6):
            y=-4.616-.546*j
            for a in range(15):
                u=a*2.4
                leaf((x,y,.12),(.239*cos(u),.239*sin(u),r(.09,.37)),.095,R.choice(['green','sage','olive']))
    for j in range(25):
        x=2.1+r(-.069,.069);y=-4.26-j*.139
        tube('wicker',(x,y,0),(x+r(-.15,.13),y,r(.46,.764)),.019,n=6)
    for z in [.27,.41]:tube('bark',(2.082,-7.81,z),(2.093,-4.151,z+.017),.022,n=7)
    setg('D03_Grass')
    for _ in range(226):
        x,y=R.choice([(r(-1.68,4.8),-7.86),(r(-1.57,4.95),-1.196),(4.84,r(-7.84,-.54)),(-1.82,r(-5.7,-1.1)),(r(-4.78,-2.26),-7.85),(r(2.3,4.5),-4.22)])
        if abs(x)<1.32 or -3.84<y<-2.56 and x<0:continue
        tuft(x+r(-.09,.09),y+r(-.15,.15),.001,r(.35,1.42))
    setg('D04_Persimmon')
    tree((3.951,-1.834,-.04),1.16,True)
    setg('D05_FallenLeaves')
    for i in range(674):
        x=r(-1.81,4.87);y=r(-7.971,-1.228)
        if x>2.06 and y< -4.15:continue
        if x<.3 and R.random()<.71:continue
        t=r(0,6.28);s=r(.068,.188)
        leaf((x,y,r(.009,.026)),(s*cos(t),s*sin(t),r(-.006,.016)),.28*s,R.choice(['leaf1','leaf2','leaf3','brown','wicker']))
    setg('D06_CourtyardDetails')
    for i in range(296):
        x=r(-1.94,4.84);y=r(-7.98,-1.793)
        if x>2 and y< -4.16:continue
        if abs(x)<1:continue
        n=r(.004,.035)
        box(R.choice(['ash','mud','earth','slate']),(x,y,0),(n,n*.73,n*.52),(r(0,.57),r(0,.57),r(0,3)))
    for _ in range(19):
        x=r(-1.74,4.72);y=r(-7.45,-1.43)
        a=r(0,6.28)
        for j in range(9):
            a+=r(-.88,.88)
            u=x+.12*cos(a);v=y+.12*sin(a)
            if abs(x)>1:
                quad('mud',(x,y,.0004),(x+.008,y+.007,.0004),(u+.006,v+.006,.0004),(u,v,.0004))
            x,y=u,v
    # weathered drying poles, clothes line and cloth pegs
    for x,y in [(1.79,-6.926),(4.372,-3.385)]:
        tube('wicker',(x,y,-.03),(x+.08,y,2.48),.034,.026)
        for z in [1.89,2.32]:tube('brown',(x+.074,y,z),(x+.074,y,z+.04),.037)
    wire('mud',(1.864,-6.926,2.35),(4.448,-3.385,2.35),.237,.006)
    for t in [.11,.13,.29,.61,.80,.823]:
        box('wicker',(1.864+t*2.584,-6.926+t*3.541,2.36-.948*t*(1-t)),(.017,.022,.101),(r(-.4,.4),.18,.34))

def skyline():
    setg('E01_Neighbours')
    for x,y,w in [(-11,1.4,7),(12,1,8),(-16,-16,8),(-5,-18,7),(5,-16,8),(16,-18,7),(0,13,8),(10,13,8),(-12,13,7)]:
        h=r(2.83,4.1)
        box(R.choice(['redbrick','limewall','bluebrick']),(x,y,h/2-.05),(w,5.3,h))
        for k in [-1,1]:
            box('slate',(x,y+1.52*k,h+.489),(w+.58,3.37,.163),(-k*.376,0,0))
            box('tileC',(x,y+2.96*k,h-.126),(w+.66,.27,.177))
            for j in [-1,1]:
                box('pane',(x+j*2,y+k*2.658,1.71),(1.553,.056,1.23))
                box('wood',(x+j*2,y+k*2.71,1.71),(.081,.072,1.25))
                box('wood',(x+j*2,y+k*2.71,1.71),(1.58,.072,.081))
            box('wood',(x,y+k*2.678,1.14),(1.319,.083,2.32))
        box('slate',(x,y,h+1.144),(w+.78,.282,.238))
        box('redbrick',(x+2.3,y-1.5,h+.77),(.386,.423,1.71))
    setg('E02_Telegraph')
    for i in range(-1,3):
        x=-4.35+i*13.3
        tube('cement',(x,-8.89,-.3),(x-.12,-8.89,7.42),.135,.082,12)
        for z in [7.189,6.47]:
            box('iron',(x-.11,-8.89,z),(.086,1.69,.079))
            for v in [-.67,0,.67]:
                tube('ceramic',(x-.11,-8.89+v,z),(x-.11,-8.89+v,z+.18),.041,.052)
                if i<2:wire('black',(x-.11,-8.89+v,z+.14),(x+13.19,-8.89+v,z+.142),.65+.064*v,.012)
        if i==0:
            wire('black',(x,-8.89,5.36),(3.31,-.406,3.19),.91,.013)
            wire('black',(x,-8.89,5.55),(3.42,-.39,3.19),1.17,.01)
            tube('iron',(x,-8.89,4.18),(x+.48,-9.56,4.71),.033)
            tube('slate',(x+.48,-9.56,4.71),(x+.48,-9.56,4.52),.054,.229,n=20)
            tube('bulb',(x+.48,-9.56,4.52),(x+.48,-9.56,4.441),.089,.062,n=16)
    setg('E03_Poplar')
    for i in range(27):
        x,y=R.choice([(r(-19,19),r(6.34,9.31)),(r(-16,17),r(-13.86,-12.6)),(r(5.87,7.55),r(-7,5)),(r(-7.22,-5.73),r(-7,6))])
        if 4.3<x<10 and -14<y<-10:continue
        tree((x,y,-.164),r(.92,1.38),False,True)
    setg('E04_Harvest')
    for i in range(640):
        x,y=R.choice([(r(-19,19),r(-14.1,-12.42)),(r(5.45,11.6),r(-8,-3.2)),(r(-12.22,-5.51),r(-8,-3.6))])
        h=r(.14,1.29);p=V((x,y,-.081));end=p+V((r(-.197,.19),.11,h))
        tube('seed',p,end,.016,.009,4,False)
        for j in range(4):
            a=j*2.6+x
            leaf(p.lerp(end,.25+j*.19),(.25*cos(a),.25*sin(a),r(-.145,.29)),.034,R.choice(['field','straw','seed']))
    setg('E05_WheatFields')
    for j in range(22):
        y=-10.86+j*.171
        box('soil',(0,y,-.054),(86,.165,.056))
    for i in range(53):
        a=i*2*pi/53; x=32*cos(a);y=32*sin(a)
        tree((x,y,-.135),r(.61,1.043),False,False)
    for i in range(26):
        x=r(-31,31);y=R.choice([r(17,28),r(-26,-21)])
        box('bluebrick',(x,y,1.4),(6.3,4.7,2.97))
        for j in [-1,1]:box('slate',(x,y+j*1.26,3.347),(6.83,2.91,.23),(-j*.38,0,0))
    for side in [-1,1]:
        for i in range(11):
            y=-8.15+i*.45
            box('soil',(side*11.82,y,-.021),(12.59,.413,.114))
        for y in [-10.951,-9.431]:
            for i in range(42):
                box('soil',((i+.5)*.731*side,y+.092*sin(i*.54),-.026),(.754,.19,.036))
        for i in range(72):
            tuft(r(5.53,15.09)*side,r(-8.68,-8.14),-.035,r(.49,1.531))
    for i in range(7):
        x=19+i*.53
        tree((x,-9.34+r(-2,2),-.113),r(.98,1.37),False,True)
    box('redbrick',(23.11,-9.34,1.21),(5.41,7.33,2.61))
    box('slate',(23.11,-9.34,2.59),(5.57,7.68,.23))
    # Interrupted rows of stubble and stacked bundles alongside the dirt lane.
    setg('E06_FieldEdge')
    for side in [-1,1]:
        for i in range(220):
            x=side*r(5.43,11.87)
            y=r(-7.93,-3.35)
            h=r(.104,.28)
            tube('seed',(x,y,.012),(x+r(-.08,.08),y+.036,h),.009,.005,4,False)
            if i%4==0:tuft(x,y,.015,r(.6,.99))
        for x,y in [(7.31,-6.06),(8.34,-6.51),(7.68,-5.01),(12.73,-7.25)]:
            x*=side
            scale=r(.81,1.31)
            for i in range(55):
                a=2*pi*i/55
                off=V((cos(a),sin(a),0))
                btm=V((x,y,-.052))+off*r(.32,.5)
                mid=V((x,y,scale*.91))+off*.157
                tip=V((x,y,scale*r(1.16,1.59)))+off*r(.04,.227)
                k=R.choice(['seed','straw','field','ochre'])
                tube(k,btm,mid,.028,.019,5,False)
                tube(k,mid,tip,.019,.009,5)
            for j in range(3):
                h=scale*.908+j*.016
                tube('wicker',(x,y,h),(x,y,h+.014),.182,n=16,cap=False)
    for i in range(163):
        x=r(-13,15)
        y=r(-12.29,-8.33)
        if abs(x)<1 and y>-9.62:continue
        if i%3:
            leaf((x,y,-.007),(r(-.14,.14),.086,.026),.037,R.choice(['leaf1','leaf2','leaf3']))
        else:
            tube('ash',(x,y,-.021),(x+.031,y+.008,.007),.03,.019,n=5)
    # Low roof lines at the ends of the road and distant field windbreak.
    for i in range(13):
        x=r(16.5,29); y=r(-6.46,6.14)
        tree((x,y,-.069),r(.53,1.11),False,i%2==0)

def build():
    garden();skyline()
