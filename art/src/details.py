"""A worn 28-inch roadster, laundry, tools and threshold props."""
from house import *
def loop(k,p,a,b,th,n=28,start=0,end=2*pi):
    q=V(p)+V(a)*cos(start)+V(b)*sin(start)
    for i in range(1,n+1):
        t=start+(end-start)*i/n
        x=V(p)+V(a)*cos(t)+V(b)*sin(t)
        tube(k,q,x,th,n=8,cap=False);q=x
def bicycle():
    # Side stand by the north-facing boundary wall; +X is forward.
    x0,y0=-2.81,-7.54
    def p(x,y,z):
        return V((x0+x,y0+y-z*.071,z))
    def rod(k,a,b,w,n=10):tube(k,p(*a),p(*b),w,n=n)
    def arc(k,x,y,z,rad,w,n=36,start=0,end=2*pi):
        loop(k,p(x,y,z),(rad,0,0),(0,-rad*.071,rad),w,n,start,end)
    for cx in [-.542,.552]:
        pivot('P01_BikeWheel'+str(cx),p(cx,0,.356))
        for radius,w,k in [(.334,.023,'rubber'),(.311,.009,'spokes'),(.304,.005,'iron')]:
            arc(k,cx,0,.356,radius,w,52)
        rod('glint',(cx,-.084,.356),(cx,.084,.356),.025,14)
        for i in range(32):
            a=i*pi/16
            rod('spokes',(cx+.023*cos(a+.45),(-1)**i*.043,.356+.023*sin(a+.45)),
                (cx+.303*cos(a),0,.356+.303*sin(a)),.00186,5)
        setg('P01_Bicycle')
        arc('frame',cx,0,.356,.376,.026,35,.39 if cx<0 else .84,2.93)
        for side in [-1,1]:
            rod('rust',(cx,side*.064,.356),(cx-.349,side*.021,.506),.004)
    setg('P01_Bicycle')
    hub=(-.086,0,.31);seat=(-.256,0,.947)
    head=(.328,0,.94);post=(.393,0,.706)
    for a,b,w in [(seat,head,.018),(post,head,.0245),(hub,post,.024),(seat,hub,.019),(head,(.296,0,1.076),.016)]:
        rod('frame',a,b,w,14)
    for a in [seat,head,post,hub]:
        rod('brass',a,(a[0]-.008,a[1],a[2]+.034),.022)
    for j in [-1,1]:
        t=(-.542,j*.054,.356)
        rod('frame',(seat[0],0,.846),t,.011)
        rod('frame',t,hub,.012)
        rod('frame',post,(.486,j*.051,.411),.014)
        rod('frame',(.486,j*.051,.411),(.552,j*.052,.356),.013)
        rod('rust',t,(-.686,j*.068,.803),.007)
        rod('frame',(-.807,j*.069,.803),(-.31,j*.069,.803),.009)
        rod('iron',(-.313,j*.069,.803),(-.234,0,.854),.007)
        rod('spokes',(.296,0,1.076),(.36,j*.196,1.123),.014)
        rod('spokes',(.36,j*.196,1.123),(.243,j*.255,1.12),.014)
        rod('rubber',(.243,j*.255,1.12),(.115,j*.255,1.11),.022)
        wire('black',p(.23,j*.244,1.102),p(.41,j*.035,.735),.148,.004)
        wire('iron',p(-.33,j*.045,.951),p(-.30,j*.045,.997),.035,.011)
    for i in range(6):rod('glint',(-.799+i*.092,-.071,.803),(-.799+i*.092,.071,.803),.005)
    box('redtail',p(-.871,0,.524),(.025,.049,.072),(0,-.42,0))
    tube('leather',p(-.37,0,1.011),p(-.133,0,1.022),.089,.022,18)
    rod('spokes',seat,(-.256,0,1.001),.018)
    tube('glint',p(.268,.161,1.132),p(.268,.161,1.179),.037,.021,16)
    for j in [-1,1]:
        rod('iron',(-.086,j*.096,.31),(-.086+j*.089,j*.096,.31+j*.124),.011)
        box('rubber',p(-.086+j*.089,j*.137,.31+j*.124),(.075,.105,.023),(0,-.09,0))
        rod('iron',(-.086,.064,.31+j*.094),(-.542,.064,.356+j*.049),.006)
    arc('rust',-.086,.064,.31,.094,.011)
    arc('iron',-.542,.064,.356,.048,.011)
    rod('glint',(-.086,-.099,.31),(-.086,.099,.31),.027)
    for i in range(5):
        t=i*1.257
        rod('glint',(-.086,.064,.31),(-.086+.094*cos(t),.064,.31+.094*sin(t)),.011)
    rod('rust',(-.428,.041,.339),(-.61,.212,.002),.012)
    # wire shopping basket
    for z in [.811,.887,1.032]:
        loop('iron',p(.56,0,z),(.133,0,0),(0,.181,0),.005,27)
    for i in range(22):
        t=i*2*pi/22
        rod('rust',(.56+.133*cos(t),.181*sin(t),.811),(.56+.133*cos(t),.181*sin(t),1.032),.0027,5)
    rod('iron',(.33,0,.954),(.425,0,.943),.014)
    rod('rust',(.552,0,.356),(.579,0,.809),.009)
def lathe(k,x,y,z,profile):
    for (h,a),(hh,b) in zip(profile,profile[1:]):
        tube(k,(x,y,z+h),(x,y,z+hh),a,b,n=28,cap=False)
def props():
    setg('P02_PickleJar')
    for x,y,s in [(2.823,-.635,1),(2.28,-.656,.74)]:
        lathe('pot',x,y,.18,[(h*s,a*s) for h,a in [(0,.136),(.04,.164),(.18,.214),(.369,.212),(.499,.128),(.509,.154),(.549,.154),(.551,.131),(.49,.11)]])
        tube('wood',(x,y,.18+.552*s),(x,y,.18+.571*s),.169*s,n=24)
        box('bluebrick',(x,y,.18+.572*s+.031),(.177,.09,.063),(0,0,.24))
    setg('P03_BambooLadder')
    def ladder(y,t):return V((4.201+.958*t,y,2.614*t))
    for y in [-1.108,-.636]:
        tube('bark',ladder(y,0),ladder(y,1),.039,.031)
        for j in range(9):
            t=.077+j*.111
            tube('wicker',ladder(y,t),ladder(y,t+.008),.043-.008*t)
    for i in range(8):
        t=.098+i*.117
        tube('wicker',ladder(-1.16,t),ladder(-.584,t),.024)
    setg('P04_PorchShoes')
    for i in [-1,1]:
        x=-1.517+.119*i
        def shoe(u,v,z):return V((x+u+i*.15*v,-.6+v+.042*i,z+.18))
        sole=[]
        for j in range(36):
            a=2*pi*j/36
            v=.136*sin(a)
            sole.append(shoe(.056*math.copysign(abs(cos(a))**.61,cos(a))*(1-.15*sin(a)),v,0))
        pts=[p+V((0,0,h)) for h in (0,.018) for p in sole]
        geometry('rubber',pts,[tuple(reversed(range(36))),tuple(range(36,72))]+[(j,(j+1)%36,(j+1)%36+36,j+36) for j in range(36)])
        for j in range(11):
            v=-.095+j*.008
            loop('teal',shoe(0,v,.019),(.055,0,0),(0,0,.044+.002*j),.0059,16,0,pi)
        for j in (0,9):
            v=-.095+j*.008
            loop('wicker',shoe(0,v,.019),(.055,0,0),(0,0,.047+.002*j),.0023,16,0,pi)
    setg('P05_ShoeBrush')
    box('wicker',(-1.814,-.62,.211),(.089,.195,.025))
    for i in range(5):
        for j in range(11):
            x=-1.845+.015*i;y=-.701+j*.016
            tube('brown',(x,y,.18),(x,y,.201),.007,.006,n=5)
    setg('P06_CoiledHose')
    for i in range(5):
        loop('teal',(4.09,-3.344,.019+i*.021),(.302,0,0),(0,.228,0),.013,30)
    tube('teal',(4.09,-3.116,.097),(3.655,-3.172,.018),.013)
    setg('P07_Dustpan')
    x=1.625;y=-.461
    box('rust',(x,y,.194),(.31,.309,.027))
    box('rust',(x,y+.148,.256),(.314,.016,.148))
    for j in [-1,1]:
        a=x+j*.153
        geometry('rust',[(a,y+.152,.328),(a,y+.152,.198),(a,y-.159,.198)],[(0,1,2)])
    tube('wicker',(x,y+.152,.263),(x+.023,y+.201,.969),.014)
    setg('P08_OldSieve')
    p=V((1.93,-.863,.186))
    for j in range(5):loop('wicker',p+V((0,0,.011*j)),(.196,0,0),(0,.196,0),.0065,30)
    for i in range(-20,21):
        m=.0096*i;l=sqrt(.196**2-m**2)
        box('straw',p+V((m,0,.003)),(.006,2*l,.004))
        box('wicker',p+V((0,m,.007)),(2*l,.006,.005))
    setg('P09_Rainspout')
    tube('rust',(-3.404,-1.069,2.77),(-3.404,-1.069,.398),.052)
    tube('rust',(-3.404,-1.069,.398),(-3.404,-1.336,.249),.052,cap=False)
    for z in [.479,1.511,2.668]:tube('iron',(-3.404,-1.069,z),(-3.404,-1.069,z+.049),.061)
    setg('P10_PorchSwitch')
    box('ceramic',(.984,.043,1.529),(.09,.076,.123))
    box('iron',(.984,.086,1.526),(.057,.016,.074),(.25,0,0))
    tube('iron',(.982,.023,1.544),(.982,.023,2.917),.011)
    setg('P11_StreetMilestone')
    for i in range(7):
        box('cement',(5.52+1.643*i,-11.979,.297),(.183,.182,.704),(0,.03,0))
        box('oxide',(5.528+1.643*i,-11.979,.519),(.187,.185,.09),(0,.03,0))
def build():
    bicycle();props()
