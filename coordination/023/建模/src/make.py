"""Generate original chapter 1 meshes in metres, Y up. No external art inputs."""
from pathlib import Path
import io,json,struct,math,random
from math import sin,cos,pi,tau
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates,zoom
from PIL import Image,ImageDraw
BASE=Path(__file__).resolve().parent
R=random.Random(2304); rng=np.random.default_rng(2304)
N=1024; v,u=np.mgrid[:N,:N].astype('f')/N

def cloud(a,b=None):
    b=b or a
    return zoom(rng.standard_normal((a,b)).astype('f'),(N/a,N/b),order=1)
def rgb(base,value):return np.array(base,dtype='f')*value[...,None]
def tex(col,h):
    gy,gx=np.gradient(gaussian_filter(h,.78))
    # tangent +Y in glTF points upwards in the texture
    norm=np.stack([-gx,gy,np.ones_like(gy)],axis=-1);norm/=np.linalg.norm(norm,axis=-1)[...,None]
    return np.clip(col,0,255).astype('uint8'),np.clip(128+127*norm,0,255).astype('uint8')
def weave(x,y):
    return .34*np.sin(x*tau)+.28*np.sin(y*tau)+.52*np.cos(x*pi)*np.cos(y*pi)

def curtain():
    # Indigo print, slightly misregistered woodblock flowers, darned patch and rolled hem
    stains=cloud(13,9); wear=cloud(63); fuzz=cloud(1024); warp=cloud(23)*.0013
    w=weave((u+warp)*303,(v+warp)*426)
    x=((u+warp)*8+.5)%1-.5; y=((v+warp)*12+.5)%1-.5
    r=np.hypot(x,y);a=np.arctan2(y,x);petal=.128+.061*np.cos(a*7+np.floor(12*v)*1.43)
    printmask=((r<petal)&(r>.052))| (r<.026) | (np.abs(r-.217)<.008) | (np.abs(np.abs(x)+np.abs(y)-.5)<.009)
    printmask |= ((np.abs(x)>.445)&(np.abs(y)>.445))
    fade=np.clip(.59+.11*wear+.12*stains+.14*fuzz,0,1)*printmask
    shade=.84+.052*stains+.036*wear+.065*fuzz+.092*w+.10*np.sin(2*pi*u)**2+.06*v-.32*np.exp(-55*(1-v))
    col=rgb([73,94,103],shade)+rgb([72,64,43],fade)
    patch=(abs(u-.293)<.082)&(abs(v-.756+.019*(u-.293))<.066)
    col[patch]=rgb([142,125,100],shade+.053*np.cos(190*u))[patch]
    for edge,lim,thread in [(abs(u-.293),.076,v),(abs(v-.756+.019*(u-.293)),.061,u)]:
        col[patch&(abs(edge-lim)<.0017)&((thread*56)%1<.63)]=[59,46,38]
    for i in [.014,.022,.927,.936,.956,.983]:
        col[abs(v-i)<.002]=rgb([173,148,110],shade)[abs(v-i)<.002]
    hem=np.minimum.reduce((u,v,1-u,1-v));col[hem<.012]*=.74
    return tex(col,.30*w+.075*fuzz+.68*patch+.58*(hem<.013)+.15*fade)

def bark():
    warp=cloud(4)*.027+cloud(11)*.009+cloud(41)*.002
    grain=map_coordinates(cloud(9,165),[v*N,(u+warp)*N],mode='wrap',order=1)
    cracks=map_coordinates(cloud(20,380),[v*N,(u+warp)*N],mode='wrap',order=1)
    rough=cloud(280);fuzz=cloud(1024);tone=.84+cloud(8)*.084+.13*grain+.083*cracks+.06*rough+.06*fuzz
    # reserve a peeled band for worn poles & cross rails
    tone+=.26*(u>.775)-.21*(grain<-.98)*(u<.775)
    col=rgb([114,84,57],tone); col+=rgb([17,22,24],np.clip(-cloud(18,46),0,1))
    return tex(col,.49*grain+.28*cracks+.095*rough+.074*fuzz)

def heartwood():
    x=u-.5;y=v-.5;noise=cloud(32);r=np.hypot(x+.039,y-.043)+cloud(6)*.008+.0014*noise
    a=np.arctan2(y,x);b=r*40+cloud(6)*.27;ring=np.cos(b*tau)
    split=np.zeros_like(r)
    for i in range(15):
        angle=R.uniform(-3,3);reach=R.uniform(.13,.48)
        split=np.maximum(split,((abs(a-angle+.016*noise)<.007+.012*r)&(r>reach)).astype('f'))
    h=cloud(1024); shade=.85+.058*ring+.032*noise+.055*h+.038*cloud(290,5)-.39*split-.27*(np.hypot(x,y)>.444)
    col=rgb([192,148,98],shade)
    return tex(col,.14*ring-.74*split+.11*h)

def sack():
    w=weave(u*275,v*392);ink=Image.new('L',(N,N));p=ImageDraw.Draw(ink)
    # Hand-cut generic two-character 丰收 stencil and ear of grain on a reused sack
    def line(pts,width=11):p.line(pts,fill=229,width=width,joint='curve')
    for x in (43,64,960,981):line([(x,0),(x,1024)],8)
    for y in (529,550,901,918):line([(81,y),(944,y)],6)
    for xx in (176,843):
        line([(xx,620),(xx,860)],8)
        for i in range(5):
            y=659+i*39
            for side in [-1,1]:p.polygon([(xx,y),(xx+side*37,y-28),(xx+side*44,y-65),(xx+side*14,y-36)],fill=228)
    for yy,half in ((642,86),(710,79),(783,105)):line([(372-half,yy),(372+half,yy-6)],17)
    line([(373,591),(375,860)],20);line([(541,640),(536,783),(591,756)],17);line([(590,604),(590,852)],18)
    line([(665,590),(651,654),(613,713)],16);line([(651,655),(761,655)],17);line([(736,662),(710,751),(678,801),(615,858)],17);line([(650,687),(676,760),(711,807),(765,851)],17)
    mark=np.asarray(ink)/255.; stains=cloud(10); fleck=cloud(1024)
    tone=.84+.081*stains+.052*cloud(41)+.071*w+.052*fleck-.2*np.exp(-23*(1-v))
    mask=mark*np.clip(.82+.12*stains+.23*fleck,0,1)
    col=rgb([177,160,124],tone)-rgb([107,122,103],mask*tone)
    return tex(col,.38*w+.093*fleck+.23*cloud(110))

atlas=[np.empty((2*N,2*N,3),dtype='uint8') for _ in range(2)]
for idx,fn in enumerate([curtain,bark,heartwood,sack]):
    x=(idx%2)*N;y=(idx//2)*N
    for dst,img in zip(atlas,fn()):dst[y:y+N,x:x+N]=img

def unit(a):return a/max(np.linalg.norm(a),1e-9)
def arr(x):return np.array(x,dtype=float)
class Batch:
    def __init__(self,name):self.name=name;self.points=[];self.uv=[];self.tint=[];self.faces=[]
    def pt(self,p,uv,tile,c):
        self.points.append(p);self.uv.append(((tile%2+.006+.988*uv[0])*.5,(tile//2+.006+.988*uv[1])*.5));self.tint.append(c);return len(self.points)-1
    def grid(self,cols,rows,fn,tile,cc=1.,reverse=False):
        for j in range(rows+1):
            for i in range(cols+1):
                p,uv,l=fn(i/cols,j/rows);k=self.pt(p,uv,tile,arr(cc)*l*np.ones(3))
                if i*j:
                    for f in [[k-cols-2,k-cols-1,k],[k-cols-2,k,k-1]]: self.faces.append(f[::-1] if reverse else f)
    def tube(self,a,b,r,c=1.,sides=9,rad2=None,wood=False):
        a=arr(a);b=arr(b);axis=unit(b-a);right=unit(np.cross(axis,arr([0,1,0]) if abs(axis[1])<.95 else arr([1,0,0])));up=np.cross(axis,right)
        def rim(u,t):return a+(b-a)*t+(cos(tau*u)*right+sin(tau*u)*up)*(r if rad2 is None else r+(rad2-r)*t)
        def sample(u,t):return rim(u,t),(.79+.19*u,t),1.
        self.grid(sides,1,sample,1,c)
        for side in (0,1):self.cap([rim(i/sides,side) for i in range(sides)],side,c,wood)
    def cap(self,pts,side,c,wood=True,turn=0.):
        n=len(pts);center=np.mean(pts,axis=0);ids=[]
        for i,p in enumerate(pts):
            angle=tau*i/n+turn;uv=(.5+.486*cos(angle),.5+.486*sin(angle)) if wood else (.88+.095*cos(angle),.47+.24*sin(angle));ids.append(self.pt(p,uv,2 if wood else 1,arr(c)*np.ones(3)))
        k=self.pt(center,(.5,.5) if wood else (.88,.47),2 if wood else 1,arr(c)*np.ones(3))
        for i in range(n):self.faces.append([k,ids[i-1],ids[i]] if side else [k,ids[i],ids[i-1]])
    def data(self):
        pts=np.array(self.points);faces=np.array(self.faces);norm=np.zeros_like(pts);a,b,c=pts[faces].transpose(1,0,2);tri=np.cross(b-a,c-a)
        for i in range(3):np.add.at(norm,faces[:,i],tri)
        n=np.linalg.norm(norm,axis=1);assert np.all(n>1e-12) and np.min(np.linalg.norm(tri,axis=1))>1e-12
        return pts,norm/n[:,None],np.array(self.uv),np.clip(self.tint,0,1),faces.ravel()

hall=Batch('H023_CottonDivider');yard=Batch('F023_SplitFuel')
# Repaired narrow room divider, seen from both sides. Cross rail keeps the cloth grounded.
X=1.63
for z in [-.172,-1.427]:
    hall.tube((X,.18,z),(X,2.415,z),.039,.53,11,.032,True)
    for y in [.21,.296,2.275,2.367]:hall.tube((X,y,z),(X,y+.023,z),.043 if y<1 else .038,.29,12)
    for sign in [-1,1]:hall.tube((X+sign*.098,.202,z),(X,.374,z),.014,.51,6)
    hall.tube((X-.105,.202,z),(X+.105,.202,z),.023,.46,8,wood=True)
for y,r in [(.225,.018),(2.32,.024)]:hall.tube((X,y,-1.5),(X,y,-.098),r,.7,14,wood=True)
for z in [-.172,-1.427]:
    for j in range(6):hall.tube((X-.041,2.287+.008*j,z),(X+.041,2.287+.008*j,z),.0046,1.,7)
    for side in [-1,1]:
        for j in range(4):
            y=2.293+j*.012
            hall.tube((X+side*.036,y,z-.04),(X+side*.036,y+.007,z+.04),.0052,1.,6)
# cloth grid with bowed hem, pleats, puckering at rings, broad gravity folds and soft return

def cloth(u,t):
    fold=(u*9+.027*sin(t*7+4*u)+.043*t*sin(13*u+4*t))*tau
    x=X+(.034+.009*t)*sin(fold)+.010*cos(fold*2+.47)+.009*t*sin(u*11+t*5)+.0032*sin(49*t+u*11)*t*t
    y=2.259-1.97*t-.022*(.5-.5*cos(tau*9*u))*(1-t)**5+.032*t**4*sin(4*u+1.2)+.021*t**5*cos(fold)+.029*t**4*cos(12*u+.4)
    z=-1.423+1.255*u+.007*sin(t*11+4*u)*t
    return (x,y,z),(u,t),.74+.22*sin(fold)+.03*sin(31*u+8*t)
hall.grid(126,27,cloth,0,1.)
for j in range(10):
    p=arr(cloth(j/9,0)[0]);z=p[2]
    def strap(u,t):return (X+.033*cos(tau*t),2.296+.059*sin(tau*t),z+(u-.5)*.025),(.20+u*.05,.2+.14*t),1.
    hall.grid(1,14,strap,0,.86)
for j in range(54):
    u=R.random();p=arr(cloth(u,1)[0]);hall.tube(p,p+[.003,-R.uniform(.008,.032),R.uniform(-.003,.003)],.00095,.84,4,.00037)
# A faded vermilion tie with short loose ends at hand level on the open post.
red=[.78,.15,.105]
for i in range(5):hall.tube((X,1.285+i*.009,-1.427),(X,1.295+i*.009,-1.427),.0405,red,16)
for s in [-1,1]:
    def tie(u,t):return (X-.024+s*(.01+.038*t)+(u-.5)*.018,1.321-t*(.14+s*.032),-1.466-.012*sin(6*t)-.013*t+.005*u),(.79+u*.12,.15+.74*t),1.
    hall.grid(2,14,tie,1,red)
# Cross-stack, logs point east. Slightly uneven end bevels, bark, saw marks and end grain.
for row in range(9):
    for col in range(6):
        cy=.072+row*.128+.006*sin(col*11.8+row);cz=5.69+col*.144+.012*(row%2)+.009*sin(row*5.1+col*13.1)
        left=-2.527+R.uniform(-.005,.028);right=-2.071+R.uniform(-.047,.038);rad=R.uniform(.070,.08);count=10
        angle=R.random()*tau;profile=[R.uniform(.91,1.08) for _ in range(count)];profile[R.randrange(count)]=.76
        tilt=R.uniform(-.009,.009);bend=R.uniform(-.006,.006);endoff=[R.uniform(-.006,.006) for _ in range(count)];light=R.uniform(.58,.98)*(.79 if row==0 else 1.)
        split=(col*7+row*11)%5<3
        def logpoint(i,t):
            i%=count;a=tau*i/count+angle;rr=rad*profile[i]*(.90 if t==0 or t==1 else 1.)
            if split and i in [0,1,9]:rr*=.52 if i==0 else .67
            x=left+(right-left)*t+endoff[i];return [x,cy+rr*cos(a)+tilt*(t-.5)+bend*sin(t*pi),cz+rr*sin(a)+tilt*(t-.5)]
        offset=R.uniform(.005,.29)
        def side(u,t):
            i=round(u*count);tt=[0,.022,.49,.979,1][round(t*4)]
            return logpoint(i,tt),(offset+.44*u,.05+.90*tt),1. if t not in [0,1] else .76
        yard.grid(count,4,side,1,light)
        for end in (0,1):yard.cap([logpoint(i,end) for i in range(count)],end,light*R.uniform(.76,1.12),True,R.random()*tau)
# Thin dry twigs packed into the chinks. Keep their ends inside the holding stakes.
for j in range(8):
    for i in range(5):
        a=.135+j*.128;z=5.768+.144*i
        yard.tube((-2.48,a,z),(-2.11+R.uniform(-.05,.035),a+.008,z-.009),R.uniform(.018,.025),.55,6,.016,True)
# Short side stakes holding the rick in place, plus a worn fertilizer sack against the rain.
for z in (5.597,6.515):
    for x in (-2.458,-2.132):
        yard.tube((x,-.009,z),(x+.004,1.162,z),.022,.55,8,.019,True)
        for k in range(3):yard.tube((x+.003,.95+.011*k,z),(x+.003,.961+.011*k,z),.025,.89,9)

def flap(u,t):
    z=6.491-.862*u+.004*sin(t*12+5*u);w=.013*sin(u*41+.13)+.005*sin(100*u+7*t)+.005*cos(27*t+3*u)
    if t<.43:
        x=-2.517+1.12*t;y=1.193+w+.01*sin(t*5)
    elif t<.5:
        a=(t-.43)*pi/.14;x=-2.0354+.038*sin(a);y=1.155+w+.038*cos(a)
    else:
        x=-1.9974+w*(t-.5)*2+.008*sin(7*u+13*t);y=1.155+w-(t-.5)*.992+.042*(2*t-1)**2*sin(5*u+.3)
    return (x,y,z),(u,t),.81+.087*sin(40*u+3*t)
yard.grid(62,30,flap,3,.96)
for k in range(41):
    u=R.random();p=arr(flap(u,1)[0]);yard.tube(p,p+[.003,-R.uniform(.005,.026),R.uniform(-.006,.006)],.0012,.98,4,.00055)
# Two hemp lashings around the stack, slight irregularity, short twists.
for u in (.109,.899):
    for d in [-.004,.004]:
        def band(a,t):
            p=arr(flap(u,t)[0]);turn=np.clip((t-.43)/.07,0,1)*pi/2
            p+=arr([sin(turn),cos(turn),0])*(.006+.0047*cos(tau*a));p[2]+=d+.0049*sin(tau*a)
            return p,(.81+.12*a,t),.76+.19*sin(183*t+tau*a)
        yard.grid(6,48,band,1,1.)
        p=arr(flap(u,1)[0]);p[0]+=.006;p[2]+=d
        # carry the same rope over the exposed lower ends
        q=arr([-1.984,.028,p[2]]);yard.tube(p,q,.0044,.92,6);yard.tube(q,(-2.512,.007,q[2]),.0044,.8,6)
        a=arr(flap(u,0)[0]);a[1]+=.006;a[2]+=d;yard.tube(a,(-2.521,.007,a[2]),.0044,.8,6)

buf=bytearray();doc={'asset':{'version':'2.0','generator':'Huijia T023 / split rick and cotton screen'},'buffers':[{}],'bufferViews':[],'accessors':[],'materials':[{'name':'023_Indigo_Wood_Sack','doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':.89},'normalTexture':{'index':1,'scale':.88}}],'images':[],'textures':[{'source':0},{'source':1}],'meshes':[],'nodes':[],'scenes':[{'nodes':[0,1]}],'scene':0}
def store(data):
    n=len(doc['bufferViews']);doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(data)));buf.extend(data);buf.extend(b'\0'*(-len(buf)%4));return n
def attr(data,typ):
    n=len(doc['accessors']);ix=typ=='SCALAR';view=store(data.astype('<u2' if ix else '<f4').tobytes());a=dict(bufferView=view,componentType=5123 if ix else 5126,count=len(data),type=typ)
    if not ix:a.update(min=data.astype('f').min(0).tolist(),max=data.astype('f').max(0).tolist())
    doc['accessors'].append(a);return n
for i,img in enumerate(atlas):
    b=io.BytesIO();Image.fromarray(img).save(b,'JPEG',quality=92 if not i else 89,subsampling=0,optimize=True);doc['images'].append({'bufferView':store(b.getvalue()),'mimeType':'image/jpeg','name':['Cover023_Albedo','Cover023_Normal'][i]})
for i,b in enumerate((hall,yard)):
    p,n,uv,c,idx=b.data();assert len(p)<65535;print(b.name,len(p),len(idx)//3,p.min(0),p.max(0));attrs=dict(POSITION=attr(p,'VEC3'),NORMAL=attr(n,'VEC3'),TEXCOORD_0=attr(uv,'VEC2'),COLOR_0=attr(c,'VEC3'))
    doc['meshes'].append(dict(name=b.name,primitives=[dict(attributes=attrs,indices=attr(idx,'SCALAR'),material=0)]));doc['nodes'].append({'name':b.name,'mesh':i})
doc['buffers'][0]['byteLength']=len(buf);js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
(BASE/'cover_023.glb').write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(js)+len(buf),len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+buf)
