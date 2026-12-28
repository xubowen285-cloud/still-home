"""Generate all exterior geometry as 12 static batches, anchored at the home centres."""
import math,random,struct,json,re,ast
import numpy as np
from pathlib import Path
D=Path(__file__).resolve().parent
root=D.parents[3]
source=(root/'game/village.gd').read_text(encoding='utf-8-sig')
row=next(l.strip().split(' in ',1)[1].split(':_home(')[0] for l in source.splitlines() if ':_home(v[0]' in l)
houses=ast.literal_eval(row.replace('false','False').replace('true','True'));assert len(houses)==12
(D/'coordinates.json').write_text(json.dumps(houses,ensure_ascii=False,indent=2),encoding='utf8')
V=lambda *x:np.array(x,dtype='f');X=V(1,0,0);Y=V(0,1,0);Z=V(0,0,1)
unit=lambda v:v/np.linalg.norm(v)
WALL=[(0,0,1536,1024),(1536,0,1536,1024),(0,1024,1536,1024),(1536,1024,1536,1024)]
tiles=(3072,0,1024,1024);pine=(3072,1024,512,512);red=(3584,1024,512,512);tin=(3072,1536,512,512);glass=(3788,1852,296,189);fu=(3584,1840,191,208)
ALL=[]
class Mesh:
    def __init__(self,name):self.p=[];self.uv=[];self.colors=[];self.idx=[];self.name=name
    def poly(self,pts,uv,tile,shade=1.,ao=None,rev=False):
        k=len(self.p);self.p.extend(pts);x,y,w,h=tile
        self.uv.extend([((x+4+u*(w-8))/4096,(y+4+v*(h-8))/2048) for u,v in uv]);s=np.ones(3)*shade
        self.colors.extend([s*(ao[j] if ao is not None else 1.) for j in range(len(pts))]);
        for j in range(2,len(pts)):self.idx.extend([k,k+j,k+j-1] if rev else [k,k+j-1,k+j])
    def data(self):
        p=np.array(self.p);tri=np.array(self.idx).reshape(-1,3);a,b,c=p[tri].transpose(1,0,2);norm=np.zeros_like(p);cross=np.cross(b-a,c-a)
        for j in range(3):np.add.at(norm,tri[:,j],cross)
        nn=np.linalg.norm(norm,axis=-1);assert nn.min()>1e-11 and len(p)<65000
        return p,norm/nn[:,None],np.array(self.uv),np.clip(self.colors,0,1.25),np.array(self.idx)
def face(o,r,u,mat,shade=1.,rect=(0.,0.,1.,1.),ao=None):
    a,b,c,d=rect;m.poly([o,o+r,o+r+u,o+u],[(a,d),(c,d),(c,b),(a,b)],mat,shade,ao)
def box(o,sz,mat,shade=1.,axes=(X,Y,Z),skip=()):
    vec=[a*b for a,b in zip(axes,sz)]
    for i in range(3):
        a=vec[(i+1)%3];b=vec[(i+2)%3]
        if sz[(i+1)%3]<sz[(i+2)%3]:a,b=b,-a
        for side in [-1,1]:
            if (i,side) in skip:continue
            r=a*side;u=b;w=np.linalg.norm(r);h=np.linalg.norm(u)
            rect=(.09,.08,.09+min(.85,w*.62),.08+min(.85,h*.9)) if mat!=pine and mat!=red else (.1,.024,min(.96,.1+h*1.52),min(.97,.024+w*.66))
            if mat in (pine,red):r,u=u,-r
            face(o+vec[i]*side*.5-(r+u)*.5,r,u,mat,np.array(shade)*(.68 if i==1 and side==-1 else 1.),rect)
def pipe(a,b,rad,mat,c=1.,sides=7):
    n=unit(b-a);u=unit(np.cross(n,X if abs(n[0])<.8 else Y));v=np.cross(n,u)
    def loop(i):return rad*(math.cos(i*math.tau/sides)*u+math.sin(i*math.tau/sides)*v)
    for j in range(sides):face(a+loop(j),loop(j+1)-loop(j),b-a,mat,c,(.1+j*.08,.1,.18+j*.08,.91))
    for o in (a,b):m.poly([o+loop(j) for j in range(sides)],[(.5+.24*math.cos(i*math.tau/sides),.5+.24*math.sin(i*math.tau/sides)) for i in range(sides)],mat,c,rev=o is a)
def wall(o,r,w,h0,h1,mat,offset=0.,shade=1.,low=-.055):
    # Keep course height (65 mm) matched on front, return and triangular gable.
    def coord(x,h):return (clamp((x+offset)/10),clamp(1-(h+.068)/5.18))
    def clamp(n):return min(1,max(0,n))
    for b,t in [(low,.34),(.34,2.42),(2.42,None)]:
        if min(h0,h1)<=b:continue
        lo=b;ta=min(h0,t) if t else h0;tb=min(h1,t) if t else h1
        if t and min(h0,h1)<t:continue
        pts=[o+r*x+Y*y for x,y in [(0,lo),(w,lo),(w,tb),(0,ta)]]
        ao=[.57,.57,.91,.91] if b<.1 else ([.91,.91,1.,1.] if t else [1.,1.,.62,.62]);m.poly(pts,[coord(x,y) for x,y in [(0,lo),(w,lo),(w,tb),(0,ta)]],mat,shade,ao)
def panel(o,r,n,w,h,frame,tint,k,show=True):
    # Recessed dark sash with chipped rails, stone sill and individual iron bars.
    ax=(r,Y,n);c=o+Y*1.58
    if show:
        face(c-r*.5*w-Y*.5*h,r*w,Y*h,glass,V(.63,.76,.74)*tint,ao=[.5,.51,.97,.78]);cols=[3,4,3,2][k%4]
        for j in range(1,cols):box(c+r*w*(j/cols-.5)+n*.027,(.038,h,.036),frame,.72,ax)
        for f in ([.19] if k%2==0 else [-.17,.21]):box(c+Y*h*f+n*.031,(w,.042,.039),frame,.75,ax)
    for s in [-1,1]:
        box(c+r*s*w*.5+n*.028,(.072,h+.093,.075),frame,tint,ax)
        box(c+Y*h*.5*s+n*.026,(w+.121,.071,.081),frame,tint,ax)
    if k%3!=2:
        for i in range(6):pipe(c+r*w*(i-2.5)/6-Y*h*.515+n*.081,c+r*w*(i-2.5)/6+Y*h*.515+n*.081,.009,tin,.42,5)
        box(c+n*.085,(w+.08,.027,.022),tin,.44,ax)
    box(c-Y*(h*.5+.093)+n*.017,(w+.22,.093,.185),WALL[1],.92,ax)
    box(c+Y*(h*.5+.079)+n*.03,(w+.161,.074,.172),frame,.68,ax)
    for s in [-1,1]:
        q=c+r*s*w*.385-Y*(h*.5+.21)-n*.055
        box(q,(.105,.15,.152),WALL[1],.69,ax)
def arch(center,axis,A,B,radius,length,mat,tone,n=8):
    pts=[]
    for j in range(n+1):
        t=math.pi*j/n;pts.append(center+radius*(math.cos(t)*A+math.sin(t)*B))
    for j in range(n):face(pts[j],pts[j+1]-pts[j],axis*length,mat,tone,(.04+.085*j,.05,.125+.085*j,.9))
    for sign in (0,1):
        poly=[p+axis*length*sign for p in pts];m.poly(poly,[(.5+.38*math.cos(j*math.pi/n),.5+.38*math.sin(j*math.pi/n)) for j in range(n+1)],mat,tone*.74,rev=sign==0)
def roof(w,h,i):
    pitch=math.tan(.36);span=w+.895;count=round(span/.19);step=span/count;depth=3.365
    peak=h+1.264
    for s in [-1,1]:
        # Long overlapping grey barrel courses with curved drip faces and a dark fascia.
        def pt(x,z,dy):return V(x,peak-z*pitch+dy,z*s)
        for j in range(count):
            x=-span*.5+j*step;hue=r.uniform(.69,1.)*roof_tone;dist=depth+r.uniform(-.019,.017)
            cross=[(0,.059),(.18,.045),(.283,.014),(.51,.0),(.74,.012),(.85,.043),(1,.059)]
            for a,b in zip(cross,cross[1:]):
                x0=x+step*a[0];x1=x+step*b[0];q0=(j%16+a[0])/16;q1=(j%16+b[0])/16
                pts=[pt(x0,dist,a[1]),pt(x1,dist,b[1]),pt(x1,0,b[1]),pt(x0,0,a[1])]
                m.poly(pts,[(q0,1),(q1,1),(q1,0),(q0,0)],tiles,hue,[.83,.84,1.,1.],s<0)
                face(pts[0]-Y*.046,pts[1]-pts[0],Y*.046,tiles,hue*.71,(q0,.785,q1,.82))
            if j%3==1:
                box(pt(x,3.026,-.159),(.087,.102,.704),pine,.61,(X,Y*math.cos(.36)+Z*s*math.sin(.36),-Y*s*math.sin(.36)+Z*math.cos(.36)))
        box(V(0,h-.106,s*3.286),(span,.151,.067),pine,.65)
        # Board under each slope closes the visible gap from the street.
        for side in [-1,1]:
            q=pt(side*(span*.5-.026),depth*.5,-.076)
            box(q,(.068,.16,depth/math.cos(.36)),pine,.67,(X,Y*math.cos(.36)+Z*s*math.sin(.36),-Y*s*math.sin(.36)+Z*math.cos(.36)))
        face(V(-span*.5,h-.173,s*2.676),X*span,Z*(.637*s),pine,.48,(.02,.15,.95,.75))
    for j in range(16):
        span2=w+1.034;length=span2/16
        q=V(-span2/2+length*j,h+1.251,0)
        arch(q,X,Z,Y,.207,length,tiles,roof_tone*.94,7)
        arch(q,X,Z,Y,.218,.037,tiles,roof_tone*.79,7)
    # Old chimney stack plus overhanging course, soot-darkened throat and weather cap.
    o=V(w*.38,h+.84,-1.46)
    for t,sz in [(0.,(.456,1.662,.481)),(.73,(.549,.089,.568)),(.84,(.574,.066,.594))]:
        a=o+Y*t
        for d in [X,Z,-X,-Z]:
            p=np.cross(Y,d);sw=sz[0] if d[2] else sz[2];dz=sz[2] if d[2] else sz[0]
            face(a+d*dz*.5-Y*sz[1]*.5-p*sw*.5,p*sw,Y*sz[1],WALL[0],.69,(.22,.26,.22+sw/10,.26+sz[1]/5.18),[1.,1.,.59,.59])
    box(o+Y*.889,(.562,.045,.58),tiles,.61);box(o+Y*.918,(.348,.02,.33),tin,.12)

def door(w,h,i,opened,trim):
    for s in [-1,1]:
        box(V(.831*s,1.169,2.858),(.114,2.353,.04),trim,.82)
        box(V(.861*s,.16,2.859),(.169,.35,.153),WALL[1],.74)
        box(V(.863*s,2.348,2.869),(.171,.128,.132),trim,.71)
    box(V(0,2.319,2.858),(1.858,.11,.105),trim,.84)
    if not opened:
        for j in range(10):
            x=(j-4.5)*.153;u=r.uniform(0,.88);shade=r.uniform(.63,.96)
            face(V(x-.074,.0,2.652),X*.148,Y*2.248,trim,shade,(u,0.,u+.086,.999),[.44,.48,1.,1.])
        for s in [-1,1]:
            for y in [.276,1.944]:
                box(V(s*.389,y,2.676),(.725,.081,.044),trim,.83)
                for t in [.117,.66]:pipe(V(s*t,y,2.695),V(s*t,y,2.713),.013,tin,.73,7)
            box(V(s*.114,1.077,2.675),(.097,.169,.027),tin,.68)
            pipe(V(s*.114,1.113,2.67),V(s*.114,1.113,2.761),.022,tin,.58,7)
            if i%2:
                for j in range(9):
                    def ring(a):return V(s*.114+.065*math.cos(a),1.053+.066*math.sin(a),2.749)
                    pipe(ring(j*math.tau/9),ring((j+1)*math.tau/9),.009,tin,.88,5)
        box(V(0,1.005,2.723),(.229,.046,.038),tin,.51)
        if i in [0,2,4,8,10]:face(V(-.628,1.339,2.66),X*.425,Y*.45,fu,r.uniform(.7,.97))
    # Independent enamel house number on the hinge side, away from store lettering.
    tile=(3584+(i%3)*168,1536+(i//3)*76,168,76)
    box(V(1.19,2.063,2.749),(.32,.157,.03),tin,.54)
    face(V(1.031,1.99,2.769),X*.314,Y*.146,tile,.96)

def extras(w,h,i):
    # Details on the street-facing gable: a screened opening or a bricked-up arch,
    # a meter board, insulator lead, spalling sill and a rain leader.
    for s in [-1,1]:
        n=X*s;right=-Z*s;ax=(right,Y,n);o=n*(w/2+.021)
        for j in [-1,0,1]:
            q=o+right*(j*.24)+Y*(h+.215)
            box(q,(.182,.258,.033),tin,.137,ax)
            for y in [-.065,0,.065]:box(q+Y*y+n*.017,(.196,.021,.042),pine,.63,ax)
        box(o+Y*(h+.028),(.957,.073,.112),WALL[1],.72,ax)
        if (i+s)%3:
            panel(o+n*.027+right*(.32 if i%2 else -.21),right,n,1.195 if i%2 else .969,.855,pine,.71,i+s)
        else:
            face(o-right*.646+Y*.98,right*1.292,Y*1.235,WALL[(i+1)%2],.83,(.34,.36,.469,.598),[.56,.64,.89,.83])
            box(o+Y*2.25,(1.48,.128,.127),pine,.72,ax)
            box(o+Y*.946,(1.393,.094,.101),WALL[1],.75,ax)
        # Non-interactive, rusted downpipe secured to brick. Wall fixings only.
        if (i+s)%2 or i<2:
            foot=o+n*.049+right*1.963
            pipe(foot+Y*.165,foot+Y*(h-.245),.044,tin,.81,9)
            pipe(foot+Y*.165,foot+n*.108+Y*.069,.044,tin,.51,9)
            pipe(foot+Y*(h-.245),foot+right*.78+Y*(h-.031),.043,tin,.78,8)
            for y in [.388,1.596,h-.391]:box(foot+Y*y,(.146,.038,.107),tin,.48,ax)
        q=o-right*1.747+Y*1.66
        if s==(-1 if cx>0 else 1):
            box(q,(.41,.588,.041),pine,.76,ax);box(q+n*.067,(.315,.407,.134),tin,.72,ax)
            box(q+n*.141+Y*.041,(.193,.099,.017),glass,.42,ax)
            for a in [-.085,.085]:
                pipe(q+n*.071+right*a+Y*.201,q+right*a+Y*(h-1.79)+n*.031,.012,tin,.44,6)
                pipe(q+right*a+Y*(h-1.89)+n*.016,q+right*a+Y*(h-1.89)+n*.087,.029,WALL[2],1.,7)
    # Front edge bricks, stepped under-gable band and rear window.
    for s in [-1,1]:
        q=V(s*(.77+(w-1.54)/4),.55,2.739);box(q,((w-1.54)/2,.047,.077),WALL[1],.74)
        box(V(s*(w/2+.017),h-.072,0),(.108,.11,5.641),pine,.75)
    panel(V(w*.176,0,-2.754),-X,-Z,1.267,.91,pine,.64,i)

for i,(cx,cz,w,h,tone,opened,sign) in enumerate(houses):
    r=random.Random(7289+i*31);m=Mesh('House_%02d'%(i+1));ALL.append(m)
    which=[2,0,0,1,3,0,1,2,0,3,0,1][i];trim=[red,pine,pine,red,pine,red,pine,red,pine,pine,red,pine][i]
    roof_tone=V(*[(.72,.74,.78),(.83,.8,.7),(.67,.72,.72),(.79,.77,.77)][i%4]);tint=V(*[(1,.96,.89),(.84,.88,.91),(.91,.85,.81),(.82,.855,.84)][i%4]);base=r.uniform(.03,9.87-w)
    half=(w-1.54)/2;sidew=w+.034
    for s in [-1,1]:
        o=V(-w*.5-.017 if s<0 else .77,0,2.735)
        wall(o,X,half+.017,h-.078,h-.078,WALL[which],base if s<0 else base+half+1.54,tint)
        face(o+Y*.002+Z*.022,X*(half+.017),Y*.544,WALL[1],tint*.85,(base*.1,.87,base*.1+(half+.017)/10,.985),[.48,.5,.94,.94])
        # Keep the two original luminous shop panes exposed.
        panel(V(s*w*.286,0,2.798),X,Z,1.494,1.244,trim,.86,i,not (opened and s<0))
        n=X*s;right=-Z*s;edge=n*(w*.5+.017);off=r.uniform(.18,4.32)
        for a,b,h0,h1 in [(-2.735,0,h+.179,h+1.224),(0,2.735,h+1.224,h+.179)]:
            wall(edge+right*a,right,b-a,h0,h1,WALL[which],off+a+2.735,tint)
    # Lintel is above the existing 1.54m by 2.26m opening, no surrogate front plane.
    face(V(-.77,2.266,2.735),X*1.54,Y*(h-.078-2.266),WALL[which],tint,(.34,1-(h-.01)/5.18,.494,1-2.334/5.18),[1.,1.,.66,.66])
    wall(V(w*.5+.017,0,-2.735),-X,sidew,h-.082,h-.082,WALL[which],r.uniform(.05,9.88-w),tint)
    door(w,h,i,opened,trim);roof(w,h,i);extras(w,h,i)

buf=bytearray();doc={'asset':{'version':'2.0','generator':'Outer houses / T023'},'buffers':[{}],'bufferViews':[],'accessors':[],'materials':[{'name':'Weathered_outer_houses','doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':.885},'normalTexture':{'index':1,'scale':.86}}],'images':[],'textures':[{'source':0},{'source':1}],'meshes':[],'nodes':[],'scenes':[{'nodes':list(range(12))}],'scene':0}
def store(data):
    n=len(doc['bufferViews']);doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(data)));buf.extend(data);buf.extend(b'\0'*(-len(buf)%4));return n
def attr(data,typ):
    n=len(doc['accessors']);ix=typ=='SCALAR';view=store(data.astype('<u2' if ix else '<f4').tobytes());a=dict(bufferView=view,componentType=5123 if ix else 5126,count=len(data),type=typ)
    if not ix:a.update(min=data.astype('f').min(0).tolist(),max=data.astype('f').max(0).tolist())
    doc['accessors'].append(a);return n
for f in ['base','n']:doc['images'].append({'bufferView':store((D/(f+'.jpg')).read_bytes()),'mimeType':'image/jpeg','name':'Facade_'+f})
total=0
for i,b in enumerate(ALL):
    p,n,uv,c,idx=b.data();total+=len(idx)//3;print(b.name,len(p),len(idx)//3);attrs=dict(POSITION=attr(p,'VEC3'),NORMAL=attr(n,'VEC3'),TEXCOORD_0=attr(uv,'VEC2'),COLOR_0=attr(c,'VEC3'))
    doc['meshes'].append(dict(name=b.name,primitives=[dict(attributes=attrs,indices=attr(idx,'SCALAR'),material=0)]));doc['nodes'].append({'name':b.name,'mesh':i,'translation':[houses[i][0],0,houses[i][1]]})
doc['buffers'][0]['byteLength']=len(buf);js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
(D/'houses.glb').write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(js)+len(buf),len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+buf)
print('triangles',total)

