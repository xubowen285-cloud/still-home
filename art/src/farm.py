"""Original Anhui kitchen and yard objects. Units in metres, +Z up.

build() appends only the F_ prefixed assets. Textures are deterministic tiled
material samples computed from scratch and cached beside the source tree.
"""
from pathlib import Path
from math import cos, sin, pi, sqrt, atan2
import random
import bpy
from mathutils import Vector, Matrix
import numpy as np
from PIL import Image

T = 2*pi
ROOT = Path(__file__).resolve().parents[1]
TEX = ROOT / 'textures' / 'farm'
rng = random.Random(4173)
rnd = rng.uniform
V = Vector
# Low/high diffuse colours, surface recipe, roughness, metallic.
recipes = {
 '榆木': ('473021','97653a','wood',.74,0), '木芯': ('89633c','d2aa72','endgrain',.77,0),
 '旧木': ('241c17','705035','wood',.83,0), '老树皮': ('211a16','64482f','bark',.94,0),
 '枯枝': ('493320','987245','bark',.9,0), '竹': ('76542c','d7b064','wood',.62,0),
 '藤编': ('654523','d7a255','basket',.87,0), '黄麻': ('78562c','d6af6c','thread',.92,0),
 '秋叶': ('90582c','e9c583','wood',.87,0), '穗皮': ('907343','f1d396','bark',.88,0),
 '玉米': ('753512','ffc039','kernel',.52,0), '玉米橙': ('6a290d','e59524','kernel',.52,0),
 '辣椒': ('66110c','cd3320','organic',.48,0), '辣椒干': ('430d08','aa2512','organic',.62,0),
 '叶绿': ('233817','779340','wood',.72,0), '葱白': ('939464','ebe4b8','wood',.58,0),
 '蓝印花': ('1d2a39','446283','indigo',.97,0), '棉线': ('786a53','c1b28c','thread',.97,0),
 '锈': ('341f18','8e4f29','oxide',.81,.31), '铸铁绿': ('102923','35675a','patina',.53,.4),
 '铁': ('151615','434039','oxide',.58,.64), '锅底': ('11100f','292828','stone',.79,.3),
 '刀': ('565753','c0bfb1','zinc',.4,.78), '白铁': ('565851','a2a496','zinc',.53,.63),
 '铁锈红': ('56241e','963c2d','patina',.55,.38), '黄铜': ('584322','c59347','oxide',.56,.62),
 '水泥': ('4d4941','a09c8f','stone',.88,0), '水泥旧': ('302f27','696756','stone',.94,0),
 '灶土': ('534437','a89374','stone',.91,0), '砂浆': ('352f26','64594b','stone',.94,0),
 '灰砖': ('453b32','786652','stone',.93,0), '砖红': ('593326','9b6345','stone',.92,0),
 '砖褐': ('492f26','81513b','stone',.92,0), '熏黑': ('191612','43332a','stone',.95,0),
 '烟灰': ('211b16','958574','smoke',.97,0), '煤': ('101011','373738','stone',.96,0),
 '煤渣': ('38332c','89776b','stone',.97,0), '深暗': ('090707','100f0d','stone',1,0),
 '瓷片': ('8a8b72','cec8ac','glaze',.41,0), '瓷青': ('475c51','7e9384','glaze',.37,0),
 '青边': ('122339','27466b','glaze',.32,.08), '蓝釉': ('253645','437189','glaze',.29,.14),
 '搪瓷': ('b2ac91','ebe5ca','enamel',.34,.13), '红边': ('6f1613','bd3329','glaze',.31,.12),
 '酱釉': ('211914','704226','glaze',.29,.04), '酱色': ('191314','35221b','glaze',.33,.02),
 '水面': ('253330','384542','water',.13,.12), '苔': ('263020','52563d','stone',.92,0),
 '池沿': ('4a483f','a09a8e','moss',.87,0),
}

PRIMARY={'榆木','旧木','老树皮','铸铁绿','铁','白铁','水泥','灶土','烟灰','瓷片','搪瓷','玉米','玉米橙','蓝印花','锅底','池沿'}

def maps_for(key):
    stem='F_%02d_%d'%(list(recipes).index(key),2048 if key in PRIMARY else 512)
    return [TEX/(stem+'_'+role+'.jpg') for role in ('BaseColor','Normal','ORM')]

def generate(name,ident):
    # All maps share the same procedural wear field. No raster sources, upscaling
    # or internet assets. Heights are sampled in texture space, +Y tangent normals.
    from scipy.ndimage import map_coordinates,gaussian_filter
    a,b,k,rough,metal=recipes[name]
    n=2048 if name in PRIMARY else 512
    r=np.random.default_rng(8713+ident)
    y,x=np.mgrid[:n,:n].astype('f')/n
    def noise(i,j=None):
        j=j or i
        arr=r.standard_normal((j,i),dtype='f')
        return map_coordinates(arr,(y*j,x*i),order=1,mode='grid-wrap',prefilter=False)
    def rgb(h):return np.array(list(bytes.fromhex(h)),dtype='f')
    def rgbmix(c1,c2,v):return c1+(c2-c1)*v[...,None]
    def sat(v):return np.clip(v,0,1)
    def blur(v,s):return gaussian_filter(v,s,mode='wrap')
    f=noise(5)*.42+noise(14)*.35+noise(38)*.27+noise(87)*.25+noise(168)*.26
    grain=r.standard_normal((n,n),dtype='f')
    fine=noise(n//3);macro=noise(8)+noise(43)*.5
    v=.55+.22*f+.08*grain+.065*fine
    height=.024*f+.0016*grain+.006*fine
    rm=rough+.042*f+.025*fine;mt=metal+0*f
    if k in ('wood','bark'):
        g=noise(7,4)+noise(18,4)*.42
        strand=noise(169,12)+noise(473,20)*.47
        knots=np.zeros_like(x)
        for j in range(6):
            qx=(x-r.random()+.5)%1-.5;qy=((y-r.random()+.5)%1-.5)*.33
            dist=np.hypot(qx,qy)
            g+=np.sign(qx)*np.exp(-dist*33)*3.8
            knots+=np.exp(-dist*62)*(1+.57*np.sin(dist*488+f*.3))
        fissure=np.clip(strand-1.18,0,.87)
        ridges=np.sin(T*x*47+g*2.3+f*.33)
        v=.52+.16*f+.11*strand+.11*ridges+.032*grain+.039*fine-.38*fissure-.62*knots
        height=.011*strand+.017*ridges+.006*fine-.017*knots-.053*fissure
        rm+=.083*strand-.034*ridges
        if k=='bark':
            ridges=noise(36,6)+.6*noise(65,10)
            v+=.21*ridges+.07*grain
            height+=.054*ridges+.022*fine-.072*fissure
    elif k=='endgrain':v=.55+.11*f+.16*np.sin(np.hypot(x-.5,y-.5)*T*23+f*1.2)+.09*grain
    elif k=='basket':
        X,Y=x*42,y*42
        v=.26+np.where(((X.astype(int)+Y.astype(int))%2)==0,np.sin(pi*(X%1)),np.sin(pi*(Y%1)))*.48+grain*.06+f*.14
        height=.061*v
    elif k=='thread':v=.5+.2*f+.12*np.sin((x+y)*T*44)+grain*.1
    elif k=='indigo':
        weave=np.sin(T*319*x)*np.sin(T*318*y)
        v=.43+.22*f+.059*grain+.08*weave
        height=.004*weave+.004*fine+.012*f
    elif k=='kernel':
        u=((x*14+noise(8,9)*.038+.5)%1)-.5
        w=((y*26+noise(7,10)*.085+.5)%1)-.5
        q=(abs(2*u)**3.2+abs(2*w)**3.2)**.3125
        v=.85-.61*q**3+.095*noise(19,29)+.1*w+.17*np.exp(-((u-.19)**2+(w-.2)**2)*35)+grain*.031+.052*fine
        height=.31*sat(1-q**2.6)+.004*fine+.009*f;rm+=.14*q
    elif k in ('oxide','zinc','patina','enamel'):
        grit=noise(80,7)
        if k=='oxide':v+=.16*noise(68)+.07*grain
        if k=='zinc':v=.5+.17*f+.092*grit+.057*grain+.09*fine
        if k=='enamel':v=.76+.11*f+.029*grain+.03*fine
        if k=='patina':v=.56+.175*f+.061*grain+.076*fine
        height*=.4
        # Directional scratches and bare metal at margins of damaged paint.
        cut=sat((noise(20,n//2)+fine*.31-1.63)*2.36)
        v+=.31*cut;rm-=.08*cut;height-=.014*cut
    elif k=='stone':
        dents=sat((grain+fine*.62-1.39)*1.1)
        v+=.086*grain-.36*dents+.076*noise(40,67)+.077*macro
        height=.037*f+.021*fine+.058*macro-.032*dents
        if name=='锅底':height*=.3
    elif k=='glaze':
        crazing=sat(noise(35)+f+.17*grain-1.13)
        v=.76+.116*f+grain*.043-.42*crazing-.119*macro
        height=.012*f+.003*fine-.019*crazing;rm+=.17*crazing
    elif k=='smoke':
        v=.112+.82*sat(y*.91+.169*f+.037*noise(124,19))+.04*grain
        height=.056*f+.019*fine+.002*grain
        rm+=.044*v
    elif k=='organic':
        crease=noise(44,6);v+=.12*crease;height+=.014*crease
    elif k=='water':v=.48+.062*f;height=.007*f
    c=rgbmix(rgb(a),rgb(b),v)
    if k=='moss':
        bloom=np.clip((y-.62)*3.8+noise(14,7)*.22+noise(86,19)*.112+f*.24,0,1)
        wet=np.clip((y-.38)*2.8+noise(46,12)*.12+f*.15,0,1)
        c*=1-.28*wet[...,None]
        c+=((rgb('414626')*(1+.26*f+.116*grain)[...,None])-c)*bloom[...,None]
        height=.047*f+.028*fine+.055*macro+.042*bloom
        rm-=wet*.19
    if k in ('patina','enamel','oxide','zinc'):
        mask=noise(9)+noise(21)*.53+noise(91)*.44+grain*.16+fine*.31
        lim={'patina':1.38,'oxide':1.92,'enamel':2.61,'zinc':2.1}[k]
        keep=mask>lim
        c[keep]=rgbmix(rgb('452b20'),rgb('a8592a'),f[keep]*.23+.43+fine[keep]*.31)
        damage=sat((mask-lim+.041)*3.9)
        rm=rm*(1-damage)+(.777+.052*grain)*damage
        mt=mt*(1-damage)+.148*damage
        if k in ('patina','enamel'):
            c[mask>lim+.23]*=.46
            height-=.046*damage
        else:height+=.035*damage
        height+=damage*(.009*fine+.006*grain)
    if k=='indigo':
        dx,dy=x*10-.5,y*10-.5
        u=dx-np.round(dx)-.5*(np.round(dy)%2);u-=np.round(u)
        w=dy-np.round(dy);rho=np.hypot(u,w)
        mark=(rho<.042)|((rho<.145+.059*np.cos(5*np.arctan2(w,u)))&(rho>.071))|(np.hypot(abs(u)-.39,abs(w)-.38)<.031)
        c[mark]=rgb('c9c2a1')*(.94+.075*weave[mark]+.054*f[mark]+.037*grain[mark])[:,None]
    base,normal,orm=maps_for(name)
    Image.fromarray(np.uint8(np.clip(c,0,255))).save(base,quality=91,subsampling=0)
    del c
    slope=blur(height,.61)
    qx=(np.roll(slope,1,1)-np.roll(slope,-1,1))*(n/188.)
    qy=(np.roll(slope,-1,0)-np.roll(slope,1,0))*(n/188.)
    normal_scale=1./np.sqrt(1+qx*qx+qy*qy)
    nm=np.stack((qx*normal_scale,qy*normal_scale,normal_scale),axis=-1)
    Image.fromarray(np.uint8(np.clip(nm*127.5+127.5,0,255))).save(normal,quality=94,subsampling=0)
    del nm
    ao=1-np.clip((blur(height,3.4)-height)*2.15,0,.6)
    packed=np.stack((ao,sat(rm),sat(mt)),axis=-1)
    Image.fromarray(np.uint8(np.round(packed*255))).save(orm,quality=90,subsampling=0)

materials={}
def material(key):
    if key not in materials:
        ident=list(recipes).index(key)
        paths=maps_for(key)
        if not all(p.is_file() for p in paths):generate(key,ident)
        _,col,_,rough,metal=recipes[key]
        m=bpy.data.materials.new('F_'+key);m.use_nodes=True
        m.diffuse_color=[(v/255)**2.2 for v in bytes.fromhex(col)]+[1]
        m.roughness=rough;m.metallic=metal
        tree=m.node_tree;bs=tree.nodes.get('Principled BSDF')
        def tex(path,y,color=False):
            t=tree.nodes.new('ShaderNodeTexImage');t.location=(-830,y)
            t.image=bpy.data.images.load(str(path),check_existing=True)
            if not color:t.image.colorspace_settings.name='Non-Color'
            return t.outputs[0]
        albedo=tex(paths[0],615,True);norm=tex(paths[1],-69);orm=tex(paths[2],289)
        split=tree.nodes.new('ShaderNodeSeparateColor');split.location=(-492,286);split.mode='RGB'
        bump=tree.nodes.new('ShaderNodeNormalMap');bump.location=(-485,-96)
        tree.links.new(albedo,bs.inputs['Base Color']);tree.links.new(norm,bump.inputs['Color'])
        tree.links.new(bump.outputs[0],bs.inputs['Normal']);tree.links.new(orm,split.inputs[0])
        tree.links.new(split.outputs[1],bs.inputs['Roughness']);tree.links.new(split.outputs[2],bs.inputs['Metallic'])
        # The standard Blender glTF export marker preserves AO with roughness and metal.
        occlusion=bpy.data.node_groups.get('glTF Material Output')
        if not occlusion:
            occlusion=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree')
            occlusion.interface.new_socket(name='Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
        marker=tree.nodes.new('ShaderNodeGroup');marker.node_tree=occlusion;marker.location=(-435,710)
        if marker.inputs.get('Occlusion'):tree.links.new(split.outputs[0],marker.inputs['Occlusion'])
        materials[key]=m
    return materials[key]

# Group geometry by real object, keeping face-varying UVs for the glTF exporter.
class Part:
    def __init__(self,name,origin=(0,0,0),angle=0):
        self.name='F_'+name;self.o=V(origin);self.angle=angle
        self.verts=[];self.faces=[];self.mats=[];self.slots=[];self.uv=[];self.shade=[]
    def add(self,p):
        i=len(self.verts);self.verts.append(tuple(p));return i
    def face(self,ids,m,uv=None,smooth=False):
        if m not in self.slots:self.slots.append(m)
        self.mats.append(self.slots.index(m));self.faces.append(ids);self.shade.append(smooth)
        if uv is None:
            p,q,r=[V(self.verts[i]) for i in ids[:3]]
            n=(q-p).cross(r-p);main=max(range(3),key=lambda k:abs(n[k]))
            a,b=[k for k in range(3) if k!=main]
            if recipes[m][2]=='wood' and max(abs((q-p)[a]),abs((r-p)[a]))>max(abs((q-p)[b]),abs((r-p)[b])):
                a,b=b,a
            uv=[(self.verts[i][a]/.66,self.verts[i][b]/.66) for i in ids]
            if m=='烟灰':uv=[(self.verts[i][a]/.66,.98-(self.verts[i][2]-.83)*.83) for i in ids]
            if m=='池沿' and b!=2:uv=[(self.verts[i][a]/.72,.848+self.verts[i][b]/8) for i in ids]
            if m=='池沿' and b==2:uv=[(self.verts[i][a]/.72,.055+(self.verts[i][2]-.121)*4.34) for i in ids]
        self.uv.extend(uv)
    def panel(self,ps,m,back=False,uv=None):
        ids=[self.add(p) for p in ps];self.face(ids,m,uv)
        # glTF materials are double-sided. Add a separate back only for shells
        # whose two sides are distinct solid surfaces.
    def box(self,c,size,m,bev=0,rot=None):
        p=V(c);s=V(size)*.5
        if isinstance(rot,(int,float)):rot=Matrix.Rotation(rot,3,'Z')
        def pt(v):return self.add(p+(rot@v if rot else v))
        corners=[(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]
        sides=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        if not bev:
            ii=[pt(V([v[j]*s[j] for j in range(3)])) for v in corners]
            for f in sides:self.face([ii[t] for t in f],m)
            return
        b=min(bev,min(s)*.8)
        points=[[pt(V([v[j]*(s[j]-(0 if j==k else b)) for j in range(3)])) for k in range(3)] for v in corners]
        edges={}
        for side,axis in zip(sides,(2,2,1,0,1,0)):
            self.face([points[t][axis] for t in side],m)
            for i,j in zip(side,side[1:]+side[:1]):
                if (j,i) in edges:
                    a=edges[j,i];self.face((points[j][axis],points[i][axis],points[i][a],points[j][a]),m)
                edges[i,j]=axis
        for p,(x,y,z) in zip(points,corners):self.face(p if x*y*z>0 else p[::-1],m)
    def lathe(self,c,profile,m,n=24,axis=(0,0,1),caps=True,stretch=False,irregular=0,smooth=True,aspect=1):
        center=V(c);d=V(axis).normalized();u,v=basis(d)
        rings=[];length=len(profile)-1;lo=profile[0][1];hi=profile[-1][1]
        radii=[1+rnd(-irregular,irregular) if irregular else 1 for _ in range(n)]
        for j,(radius,z) in enumerate(profile):
            row=[]
            for i in range(n):
                phi=T*i/n;r=radius*radii[i]
                row.append(self.add(center+z*d+r*(u*cos(phi)+aspect*v*sin(phi))))
            rings.append(row)
            if j:
                r0,z0=profile[j-1];mat=m[j-1] if isinstance(m,list) else m
                y0,y=( (z0-lo)/(hi-lo),(z-lo)/(hi-lo)) if stretch and hi!=lo else (z0/.39,z/.39)
                if abs(y-y0)<.000001:y=y0+abs(radius-r0)/.3+.001
                for i in range(n):
                    h=(i+1)%n
                    self.face((rings[-2][i],rings[-2][h],row[h],row[i]),mat,[(i/n,y0),((i+1)/n,y0),((i+1)/n,y),(i/n,y)],smooth)
        if caps:
            for j in (0,-1):
                col=m[j] if isinstance(m,list) else m
                ids=rings[j] if j else rings[0][::-1]
                self.face(ids,col,[(.5+.5*cos(T*i/n),.5+.5*sin(T*i/n)) for i in (range(n) if j else reversed(range(n)))])
    def rod(self,p,q,r,m,n=10,r2=None,**opt):
        d=V(q)-V(p);self.lathe(p,[(r,0),(r if r2 is None else r2,d.length)],m,n,d,**opt)
    def ring(self,c,r,w,m,n=24,k=6,axis=(0,0,1)):
        self.lathe(c,[(r+w*cos(T*j/k),w*sin(T*j/k)) for j in range(k+1)],m,n,axis,caps=False)
    def path(self,ps,r,m,n=8):
        pts=list(map(V,ps));rings=[];dist=0;u=None
        for j,p in enumerate(pts):
            d=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized()
            if u is None:u,v=basis(d)
            else:v=d.cross(u).normalized();u=v.cross(d).normalized()
            radius=r[j] if isinstance(r,(list,tuple)) else r
            row=[self.add(p+radius*(u*cos(T*i/n)+v*sin(T*i/n))) for i in range(n)]
            if j:
                y0=dist;dist+=(p-pts[j-1]).length/.32
                for i in range(n):
                    h=(i+1)%n;self.face((rings[-1][i],rings[-1][h],row[h],row[i]),m,[(i/n,y0),((i+1)/n,y0),((i+1)/n,dist),(i/n,dist)],True)
            rings.append(row)
        self.face(rings[0][::-1],m);self.face(rings[-1],m)
    def finish(self):
        me=bpy.data.meshes.new(self.name);me.from_pydata(self.verts,[],self.faces)
        for m in self.slots:me.materials.append(material(m))
        me.polygons.foreach_set('material_index',np.array(self.mats,dtype=np.int32))
        me.polygons.foreach_set('use_smooth',np.array(self.shade,dtype=np.bool_))
        uv=me.uv_layers.new(name='UVMap');uv.data.foreach_set('uv',np.array(self.uv,dtype=np.float32).ravel());me.update()
        ob=bpy.data.objects.new(self.name,me);ob.location=self.o;ob.rotation_euler.z=self.angle
        bpy.context.collection.objects.link(ob);return ob

def basis(d):
    u=(V((0,1,0)) if abs(d.z)>.9 else V((0,0,1))).cross(d).normalized()
    return u,d.cross(u)

def well():
    # The spout projects towards the basin. A worn wood grip hangs off the rocker.
    g=Part('手压井_井台',(3.14,-2.55,0),-.19)
    g.box((-.21,-.22,.029),(1.13,1.08,.083),'水泥旧',.013)
    g.box((.036,.028,.132),(.434,.42,.158),'水泥',.017)
    for x in (-.066,.066):
        for y in (-.066,.066):
            g.rod((x,y,.219),(x,y,.245),.013,'锈',6)
            g.rod((x,y,.239),(x,y,.252),.0075,'铁',9)
    g.finish()
    g=Part('井泵_铁铸筒',(3.14,-2.55,0),-.19)
    g.lathe((0,0,0),[(.119,.211),(.119,.228),(.09,.234),(.052,.257),(.046,.284),(.046,.54),(.054,.545),(.055,.564),(.071,.571),(.074,.587),(.074,.802),(.085,.822),(.085,.836),(.07,.837),(.069,.771)],['锈','铸铁绿','铸铁绿','铸铁绿','铸铁绿','铸铁绿','锈','铸铁绿','铸铁绿','铸铁绿','铸铁绿','铸铁绿','铁','铁'],32)
    for z,r,m in ((.255,.057,'锈'),(.302,.047,'铸铁绿'),(.52,.047,'锈'),(.597,.075,'铸铁绿'),(.78,.075,'锈'),(.839,.08,'铸铁绿')):g.ring((0,0,z),r,.004,m,28,5)
    a=V((-.646,-.763,0)).normalized()
    g.lathe((0,0,.741),[(.045,.056),(.044,.076),(.038,.087),(.031,.31),(.037,.313),(.037,.331),(.027,.331),(.024,.31),(.025,.089)],['铸铁绿']*5+['锈','铁','深暗'],20,axis=a)
    g.rod((0,0,.777),(-.016,.001,.967),.011,'刀',12)
    for y in (-.023,.023):
        g.path([(.064,y,.709),(.104,y,.744),(.122,y,.844),(.125,y,.939)], [.021,.019,.016,.016],'铸铁绿')
    g.rod((.125,-.047,.939),(.125,.047,.939),.013,'锈',10)
    for y in (-.045,.045):g.rod((.125,y,.939),(.125,y*1.19,.939),.018,'铁',6)
    g.finish()
    g=Part('井泵_压杆',(3.14,-2.55,.939),-.19)
    g.path([(-.035,0,.026),(.019,0,.023),(.125,0,0),(.255,0,-.072),(.362,0,-.208),(.488,0,-.316),(.56,0,-.333)], [.021,.021,.018,.015,.014,.013,.012],'铸铁绿',10)
    g.rod((-.018,-.027,.024),(-.018,.027,.024),.011,'锈',8)
    g.lathe((.504,0,-.322),[(.014,0),(.02,.007),(.018,.046),(.02,.149),(.022,.159),(.018,.167)],'旧木',14,axis=(.99,0,-.232))
    g.rod((.511,0,-.324),(.524,0,-.327),.021,'锈',12);g.finish()
    c=(2.805,-2.966,0)
    g=Part('青苔_水泥池',c,-.19)
    g.box((0,0,.094),(.774,.575,.095),'水泥旧',.013)
    for x in (-.351,.351):
        g.box((x,0,.226),(.074,.569,.205),'池沿',.009)
    for y in (-.25,.25):
        g.box((0,y,.224),(.632,.07,.203),'池沿',.009)
    g.box((0,0,.16),(.637,.437,.045),'水面',.005)
    g.box((0,0,.118),(.759,.553,.031),'苔',.004)
    g.rod((-.366,-.038,.163),(-.456,-.038,.15),.024,'锈',14);g.rod((-.443,-.038,.152),(-.458,-.038,.15),.018,'深暗',14)
    for x in (-.032,.21):g.box((x,0,.338),(.051,.649,.026),'旧木',.003,.025)
    g.finish()
    g=Part('红边搪瓷脸盆_牡丹',(c[0]+.096,c[1]+.086,.351),-.18)
    g.lathe((0,0,0),[(.14,0),(.158,.009),(.18,.035),(.198,.103),(.213,.119),(.219,.119),(.218,.124),(.207,.124),(.196,.116),(.175,.04),(.158,.016),(.139,.009)],['搪瓷']*5+['红边']*2+['搪瓷']*4,48)
    g.ring((0,0,.12),.217,.0049,'红边',48,7)
    for r in (.122,.129):g.ring((0,0,.009),r,.0013,'红边',36,4)
    for i in range(17):
        a=rnd(0,T);b=a+rnd(.008,.11)
        def chip(phi,R,z):return (R*cos(phi),R*sin(phi),z)
        g.panel([chip(a,.212,.1235),chip(a,.221,.1234),chip(b,.221,.1236),chip(b,.214,.1249),chip((a+b)*.5,.211,.125)],'铁',True)
        g.panel([chip(a,.2218,.1224),chip(a+.005,.2204,.1162),chip(b,.2216,.1192),chip(b,.222,.1227)],'锈',True)
    # Original stylised enamel peony motif. Layered petals retain their shape in glTF.
    for i in range(9):
        a=i*T/9+.3;u=V((cos(a),sin(a),0));v=V((-sin(a),cos(a),0))
        g.panel([u*.023+V((0,0,.0093)),u*.071+v*.017+V((0,0,.0093)),u*.114+v*.022+V((0,0,.0093)),u*.081-v*.009+V((0,0,.0093))],'铸铁绿',True)
    for j in range(3):
        r=.042-j*.016
        for i in range(7):
            a=i*T/7+j*.6;u=V((cos(a),sin(a),0));v=V((-sin(a),cos(a),0));o=u*r+V((0,0,.0095+.00019*j+.00001*i))
            g.panel([o+u*(r*.65*cos(t*T/10))+v*(r*.56*sin(t*T/10)) for t in range(10)], '红边' if (i+j)%3 else '铁锈红')
    g.finish()
    p=(3.535,-3.345,0)
    g=Part('镀锌提水桶',p,.42)
    g.lathe((0,0,0),[(.126,0),(.13,.008),(.128,.026),(.151,.266),(.155,.273),(.158,.291),(.153,.291),(.148,.269),(.126,.027),(.122,.012)],'白铁',32)
    for r,z in ((.131,.014),(.134,.087),(.135,.097),(.151,.242),(.157,.291)):g.ring((0,0,z),r,.0033,'锈' if z==.014 else '白铁',32,5)
    for s in (-1,1):
        g.box((.155*s,0,.251),(.009,.034,.055),'铁',.003)
        g.rod((.149*s,0,.26),(.173*s,0,.26),.009,'锈',10)
    g.path([(.169*cos(i*pi/14),-.079*sin(i*pi/14),.26+.178*sin(i*pi/14)) for i in range(15)],.0048,'铁',6)
    g.rod((-.055,-.077,.434),(.055,-.077,.434),.013,'旧木',10)
    g.lathe((0,0,.086),[(.131,0),(.132,.001)],'水面',32);g.finish()


def stove():
    # Nominal stove centre. The mouth faces east towards the courtyard door.
    at=(-4.345,-2.58,.08)
    g=Part('柴灶_土坯与炉门',at)
    g.box((-.197,-.061,.361),(.659,1.697,.72),'灶土',.014)
    for y,span in ((-.556,.717),(.491,.59)):
        g.box((.31,y,.349),(.361,span,.695),'灶土',.018)
    g.box((.307,0,.564),(.359,.446,.303),'熏黑',.009)
    g.box((.312,0,.08),(.359,.419,.148),'熏黑',.008)
    g.box((.154,0,.267),(.038,.398,.302),'深暗')
    g.box((.528,0,.094),(.402,.532,.111),'水泥旧',.011)
    g.box((.537,0,.155),(.313,.385,.023),'煤',.004)
    for s in (-1,1):
        for i in range(4):
            g.box((.452,s*(.213+rnd(-.004,.004)),.105+.067*i),(.127,.094,.063),rng.choice(['砖褐','熏黑','灰砖']),.004)
    for i in range(11):
        a=pi*i/11+.007;b=pi*(i+1)/11-.007
        def wedge(x,a,r):return (x,r*cos(a),.334+.777*r*sin(a))
        pts=[g.add(wedge(x,phi,r)) for x in (.35,.519+rnd(-.002,.003)) for phi,r in ((a,.161),(a,.26),(b,.26),(b,.161))]
        for j,ids in enumerate(((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7))):
            g.face([pts[t] for t in ids], '熏黑' if j in (0,5) else rng.choice(['灰砖','砖褐','砖褐','熏黑']))
    # Smoked lime partly obscures the clay brick courses.
    for i in range(6):
        for j in range(4):
            x=-.523+j*.251
            span=rnd(.166,.243)
            if rnd(0,1)>.56:g.box((x+span*.5,-.914,.055+.083*i),(span,.021,.078),rng.choice(['砖褐','砖红','灰砖']),.004)
    for j in range(4):
        g.box((.49,-.734,.058+j*.094),(.029,.249,.086),rng.choice(['砖褐','砖红','灰砖']),.003)
    g.finish()
    g=Part('柴灶_青边瓷台',at)
    g.box((-.015,-.06,.702),(1.077,1.732,.085),'砂浆',.008)
    for i in range(7):
        for j in range(11):
            x=(i-3)*.154-.014;y=(j-5)*.157-.061
            if abs(x)<.24 and abs(y)<.211:continue
            g.box((x,y,.746+rnd(-.0005,.0005)),(.151,.154,.017),'瓷片' if i>0 else '瓷青',.0019)
    for i in range(11):
        y=(i-5)*.157-.061
        g.box((.526,y,.677),(.014,.154,.147),'瓷片',.0017)
        g.box((.521,y,.589),(.015,.154,.026),'瓷青',.0015)
    for i in range(7):
        x=(i-3)*.154-.014;g.box((x,-.928,.681),(.151,.018,.144),'瓷片',.002)
    for j in range(11):
        g.box((-.522,-.061+(j-5)*.157,.843),(.061,.153,.188),'瓷青',.004)
    g.lathe((0,0,.727),[(.352,.009),(.368,.031),(.354,.048),(.296,.048),(.278,.03)],['砂浆','熏黑','铁','深暗'],44)
    g.finish()
    g=Part('柴灶_烟道',at)
    g.box((-.443,0,1.42),(.207,.3,1.122),'烟灰',.01)
    for i in range(10):
        g.box((-.437,0,1.785+i*.08),(.221,.304,.078),rng.choice(['灰砖','熏黑','砖褐']),.006)
    for h in (.967,1.72,2.425):g.box((-.44,0,h),(.244,.329,.055),'砂浆',.005)
    for s in (-1,1):
        g.box((-.443,.184*s,.913),(.214,.094,.154),'熏黑',.006)
    g.finish()
    g=Part('灶膛_余灰与柴',at)
    for i in range(6):
        y=rnd(-.126,.11);z=.208+rnd(0,.049)
        g.rod((.188,y,z),(.449,y,z-.012),.024,'煤',8,.031,irregular=.18)
        end=(rnd(.61,.923),y+rnd(-.083,.083),.193+rnd(0,.028))
        g.rod((.423,y,z-.012),end,.029,rng.choice(['老树皮','枯枝']),8,.032,irregular=.23)
        g.rod(end,(end[0]+.002,*end[1:]),.024,'木芯',7,.027,irregular=.17)
    for i in range(36):
        r=rnd(.004,.018);x=rnd(.372,.662)
        g.rod((x,rnd(-.155,.155),.17),(x,rnd(-.155,.155),.18),r,rng.choice(['煤渣','煤','熏黑']),5,r*.57)
    g.finish()
    g=Part('双耳铁锅',(-4.33,-2.58,.851))
    g.lathe((0,0,0),[(.087,-.166),(.16,-.146),(.218,-.113),(.287,-.035),(.327,.052),(.331,.061),(.322,.064),(.316,.055),(.282,-.031),(.213,-.107),(.156,-.139),(.086,-.158)],['锅底']*4+['铁']*7,48)
    g.ring((0,0,.059),.329,.005,'铁',48,6)
    for s in (-1,1):
        g.path([(-.051,s*.317,.03),(-.05,s*.351,.058),(-.036,s*.375,.071),(.035,s*.375,.071),(.05,s*.351,.058),(.051,s*.317,.03)],.009,'铁')
    g.finish()
    g=Part('杉木锅盖',(-4.308,-2.613,.926),-.31)
    for i in range(-4,5):
        x=i*.0625
        ys=[sqrt(max(0,.286**2-(x+j*.0308)**2)) for j in (-1,1)]
        for s in (-1,1):
            g.panel([(x-.0308,-ys[0],s*.013),(x+.0308,-ys[1],s*.013),(x+.0308,ys[1],s*.013),(x-.0308,ys[0],s*.013)][::s],'榆木' if i%3 else '旧木')
            g.panel([(x-.0308,s*ys[0],-.013),(x+.0308,s*ys[1],-.013),(x+.0308,s*ys[1],.013),(x-.0308,s*ys[0],.013)][::-s],'木芯')
            g.box((x+s*.03,0,0),(.0015,2*ys[0 if s==-1 else 1],.026),'旧木')
    for y in (-.127,.127):
        g.box((0,y,.024),(.47,.037,.024),'旧木',.003)
        for x in (-.195,0,.195):g.rod((x,y,.034),(x,y,.038),.005,'锈',8)
    g.path([(0,-.129,.026),(0,-.119,.072),(0,-.1,.086),(0,.1,.086),(0,.119,.072),(0,.129,.025)],.016,'旧木',8);g.finish()
    # Long wooden bellows, piston rod and iron air tube.
    g=Part('榆木风箱',(-3.432,-3.29,.081))
    for x in (-.271,.279):g.box((x,0,.039),(.075,.303,.078),'旧木',.006)
    g.box((0,0,.207),(.744,.261,.284),'榆木',.006)
    for x in (-.359,.36):
        g.box((x,0,.205),(.036,.295,.321),'旧木',.004)
        for y in (-.115,.115):
            for z in (.075,.336):g.rod((x,y,z),(x*1.06,y,z),.007,'铁',7)
    for s in (-1,1):
        for j in range(4):g.box((0,s*.129,.101+.071*j),(.681,.013,.068),'旧木' if j==0 else '榆木',.002)
        g.box((.289*s,0,.207),(.027,.286,.304),'铁',.003)
    g.box((0,0,.359),(.694,.278,.023),'旧木',.002)
    g.rod((.369,0,.239),(.61,0,.239),.016,'榆木',12)
    g.rod((.612,-.108,.239),(.612,.108,.239),.017,'旧木',12)
    for y in (-.079,.079):g.rod((.375,y,.117),(.38,y,.117),.028,'深暗',14)
    g.path([(-.254,.118,.143),(-.307,.229,.135),(-.404,.258,.144),(-.469,.26,.231)],.032,'锈',10);g.finish()


def kitchen():
    # North window work surface. The end-grain board and cleaver are separate assets.
    p=(-3.12,-1.48,.08)
    g=Part('灶房_案桌',p)
    for x in (-.627,.627):
        for y in (-.231,.231):
            g.box((x,y,.375),(.07,.069,.75),'旧木',.004)
            g.box((x,y,.038),(.072,.071,.076),'熏黑',.003)
        g.box((x,0,.228),(.059,.498,.052),'榆木',.004)
    for y in (-.229,.229):
        g.box((0,y,.689),(1.252,.051,.115),'旧木',.004)
        g.box((0,y,.246),(1.295,.043,.06),'旧木',.003)
    for j in range(4):g.box((0,(j-1.5)*.151,.765),(1.446,.148,.043),'榆木' if j!=2 else '旧木',.0038)
    for j in range(5):g.box((0,(j-2)*.096,.287),(1.176,.093,.023),'旧木',.003)
    for x in (-.29,.29):
        g.box((x,-.259,.689),(.554,.017,.092),'榆木',.004)
        g.rod((x,-.264,.699),(x,-.289,.699),.011,'黄铜')
        g.ring((x,-.285,.681),.021,.0031,'黄铜',18,5,(0,1,0))
    g.finish()
    g=Part('榆木砧板',(-3.068,-1.55,.867),-.175)
    g.lathe((0,0,0),[(.196,.002),(.207,.009),(.202,.067),(.195,.073)],['旧木','榆木','木芯'],36,irregular=.029)
    g.ring((0,0,.021),.211,.0042,'铁',36,5)
    g.rod((0,0,.071),(0,0,.074),.194,'木芯',36)
    for i in range(33):
        x=rnd(-.09,.095);y=rnd(-.065,.063)
        g.panel([(x-.003,y-.045,.0742),(x-.002,y-.04,.0742),(x+rnd(-.012,.021),y+rnd(.018,.068),.0742)],'榆木')
    g.finish()
    g=Part('菜刀',(-3.068,-1.55,.867),-.175)
    knife=[(-.099,-.012,.068),(.089,-.012,.077),(.098,-.012,.161),(-.109,-.012,.161)]
    g.panel(knife,'刀',True)
    g.panel([(x,-.016,z) for x,_,z in knife],'刀',True)
    g.box((-.005,-.014,.16),(.211,.005,.006),'铁',.001)
    g.rod((-.106,-.013,.142),(-.254,-.013,.149),.014,'旧木',10,.019)
    g.rod((-.106,-.013,.142),(-.126,-.013,.143),.017,'黄铜',10)
    for x in (-.164,-.218):g.rod((x,-.031,.147),(x,.004,.147),.0034,'黄铜',7)
    g.finish()
    g=Part('案桌_小葱',(-2.728,-1.535,.869),-.41)
    for i in range(6):
        x,y,z=rnd(-.03,.038),rnd(-.162,-.129),rnd(.007,.021)
        g.rod((x,y,z),(x,.012,z),.009,'葱白',7,.005)
        for j in (0,1):
            g.path([(x,-.006,z),(x+rnd(-.022,.028),.054,z+.018),(x+rnd(-.042,.048),.129,z+.021),(x+rnd(-.065,.069),rnd(.152,.21),.011)],[.006,.006,.004,.0009],'叶绿',6)
    g.finish()
    for j,(x,y,r,height) in enumerate(((-3.683,-1.384,.093,.204),(-3.492,-1.307,.076,.164),(-3.48,-1.491,.066,.119),(-3.374,-1.262,.037,.212),(-2.519,-1.307,.07,.147),(-3.418,-1.493,.156,.286),(-2.738,-1.494,.18,.345))):
        g=Part('粗瓷_调料与酱缸%02d'%j,(x,y,.868 if j<5 else .381))
        m=['酱釉','蓝釉','瓷片','酱色','搪瓷','酱色','酱釉'][j]
        g.lathe((0,0,0),[(r*.7,0),(r*.79,height*.06),(r*.92,height*.26),(r,height*.68),(r*.97,height*.78),(r*.66,height*.88),(r*.66,height*.964),(r*.72,height*.98),(r*.72,height),(r*.55,height),(r*.55,height*.81)],m,24)
        g.ring((0,0,height*.68),r,.0027,'青边' if j in (2,4) else '酱釉',24,5)
        if j not in (0,4):
            g.rod((0,0,height),(0,0,height+.011),r*.777,'旧木' if j>4 else m,24,r*.713)
            g.rod((0,0,height+.009),(0,0,height+.033),r*.146,'榆木' if j>4 else m,12,r*.18)
        else:
            for k in range(13):
                a=rnd(0,T);w=rnd(.01,r*.48);h=rnd(.045,.127)
                g.rod((0,0,height*.51),(w*cos(a)*1.55,w*sin(a)*1.55,height+h),.003,rng.choice(['竹','榆木','旧木']),6,.004)
        g.finish()
    g=Part('蓝花饭碗',(-3.578,-2.003,0))
    for j in range(4):
        z=.837+j*.017
        g.lathe((-.562,0,z),[(.039,0),(.041,.012),(.059,.022),(.078,.049),(.083,.074),(.082,.079),(.077,.078),(.072,.054),(.054,.027),(.036,.014)],['瓷片','青边','搪瓷','搪瓷','青边','青边','搪瓷','搪瓷','搪瓷'],24)
        g.ring((-.562,0,z+.067),.082,.0018,'蓝釉',24,4)
    g.finish()
    g=Part('老铝壶',(-4.229,-3.188,.835),1.1)
    g.lathe((0,0,0),[(.114,0),(.136,.023),(.141,.081),(.136,.119),(.119,.145),(.085,.158),(.089,.17),(.078,.176)],['锅底','铁','白铁','白铁','白铁','白铁','白铁'],32)
    g.lathe((0,0,.171),[(.085,0),(.087,.007),(.067,.016),(.026,.024)],'白铁',28)
    g.rod((0,0,.192),(0,0,.223),.013,'锅底',12,.021)
    g.path([(.115,0,.049),(.165,0,.071),(.183,0,.132),(.204,0,.162),(.234,0,.179)],[.033,.026,.019,.016,.019],'白铁',14)
    g.rod((.232,0,.178),(.236,0,.18),.014,'深暗',12)
    g.path([(0,.132*cos(i*pi/16),.129+.186*sin(i*pi/16)) for i in range(17)],.006,'铁',8)
    g.path([(0,.132*cos(i*pi/16),.129+.186*sin(i*pi/16)) for i in range(5,12)],.012,'旧木',10)
    for s in (-1,1):g.rod((0,.112*s,.126),(0,.143*s,.126),.014,'白铁',9)
    g.finish()
    # Wooden pegs on the north wall hold a flower-print apron away from the fire.
    g=Part('围裙_木钩',(-4.312,-1.147,1.907))
    g.box((0,0,0),(.955,.051,.073),'旧木',.004)
    for x in (-.388,-.198,0,.198,.388):g.rod((x,0,0),(x,-.119,.036),.011,'榆木',9,.014)
    g.finish()
    g=Part('蓝印花围裙',(-4.31,-1.253,1.941))
    g.path([(-.106,0,-.221),(-.052,.008,-.049),(-.009,.001,.023),(.014,.001,.022),(.066,.008,-.075),(.113,.003,-.221)],.008,'蓝印花',6)
    rows=[]
    J,K=17,20
    for j in range(J+1):
        t=j/J;width=.141+.066*t+.072*min(1,max(0,(t-.297)*11))
        row=[]
        for k in range(K+1):
            u=k/K;v=2*u-1
            x=width*v-.028*t*t+.013*sin(4*t+v)
            y=.006+.022*sin(v*12+t*4)+.011*sin(v*21+t*5)-.047*t+.024*cos(t*4)
            z=-.195-t*.934-.011*cos(7*v)-.019*v*t
            row.append(g.add((x,y,z)))
            if j and k:
                ids=(rows[-1][k-1],row[k-1],row[k],rows[-1][k])
                uv=[(u-1/K,(1-t+1/J)*1.7),(u-1/K,(1-t)*1.7),(u,(1-t)*1.7),(u,(1-t+1/J)*1.7)]
                g.face(ids,'蓝印花',uv,True)
        rows.append(row)
    for j in (0,6,17):g.path([g.verts[i] for i in rows[j]],.0041,'棉线',5)
    for s in (0,-1):g.path([g.verts[row[s]] for row in rows],.003,'蓝印花',5)
    for s in (-1,1):g.path([(s*.181,0,-.52),(s*.241,-.012,-.563),(s*.274,-.013,-.694),(s*.241,.019,-.904)],.008,'蓝印花',6)
    g.finish()
    g=Part('灶房_厨具挂架',(-4.827,-3.453,1.82))
    g.box((0,0,0),(.142,.685,.062),'旧木',.004)
    g.finish()
    for j,y in enumerate((-.238,-.08,.067,.186)):
        g=Part(('锅铲' if j%2 else '铁勺')+str(j//2+1),(-4.827,-3.453,1.82))
        g.rod((.042,y,0),(.125,y,.019),.006,'铁',8)
        g.ring((.105,y,.006),.021,.003,'铁',16,5,(1,0,0))
        g.rod((.105,y,-.011),(.106,y,-.174),.013,'旧木',8,.011)
        g.rod((.105,y,-.166),(.103,y,-.382),.006,'白铁',8)
        if j%2:
            g.panel([(.102,y-.021,-.379),(.154,y-.055,-.483),(.154,y+.055,-.483),(.103,y+.021,-.379)],'白铁',True)
        else:g.lathe((.086,y,-.416),[(.017,0),(.048,.012),(.066,.037),(.066,.044),(.062,.043),(.045,.017),(.017,.005)],'白铁',18,(1,0,0))
        g.finish()


def leaf(g,spine,normal,widths,m):
    rows=[]
    for j,p in enumerate(spine):
        d=(V(spine[min(j+1,len(spine)-1)])-V(spine[max(0,j-1)])).normalized()
        u=d.cross(normal).normalized();v=u.cross(d).normalized();w=widths[j]
        row=[g.add(V(p)+u*s*w+v*w*(.29 if s==0 else 0)) for s in (-1,0,1)]
        if j:
            for k in range(2):
                g.face((rows[-1][k],rows[-1][k+1],row[k+1],row[k]),m,[(k/2,(j-1)/len(spine)),((k+1)/2,(j-1)/len(spine)),((k+1)/2,j/len(spine)),(k/2,j/len(spine))],True)
        rows.append(row)


def corn():
    # Maize is tied by the leaves. The slightly irregular husks fold back over
    # a horizontal bamboo pole held off the wall by two bent iron brackets.
    o=(4.711,-3.52,1.815)
    g=Part('玉米_挂杆',o)
    g.rod((0,-1.513,-.008),(0,1.516,.012),.025,'竹',12,.029,irregular=.036)
    for j in range(-5,6):g.ring((0,j*.28,.002+j*.002),.027,.0032,'黄麻',12,5,(0,1,0))
    for y in (-1.244,1.231):
        g.rod((.297,y,-.036),(-.068,y,-.038),.016,'铁',10)
        g.rod((.289,y,-.217),(.008,y,-.061),.012,'锈',8)
        g.rod((-.056,y,-.038),(-.064,y,.024),.012,'铁',8)
        for x in (-.032,.026):
            g.path([(x,y-.019,-.044),(x-.012,y-.018,.02),(x,y+.013,.034),(x+.008,y+.021,-.048)],.0048,'黄麻',5)
    g.finish()
    for j in range(9):
        y=-1.284+j*.321+rnd(-.024,.024);z=.002+y*.006
        g=Part('秋收_晾玉米%02d'%j,(o[0],o[1]+y,o[2]+z))
        count=[5,6,4,5,6,5,4,6,5][j]
        length=.168*count+.05
        g.path([(.038,0,-.158),(.034,0,.009),(.012,0,.04),(-.02,0,.038),(-.041,0,.005),(-.014,0,-.169),(-.021,.015,-length)],.009,'黄麻',6)
        for k in range(count):
            neck=V((-.019+.017*sin(k*.7),.019*sin(k*2.41),-.083-.156*k))
            for i in range(3):
                phi=T*i/3+j*.4+k*1.37+rnd(-.19,.21)
                outward=V((cos(phi),sin(phi),0));across=V((-sin(phi),cos(phi),0))
                head=neck+outward*rnd(.04,.056)+V((0,0,rnd(-.077,-.033)))
                end=head+outward*rnd(.012,.067)+V((0,0,-rnd(.191,.246)))+across*rnd(-.022,.022)
                d=head-end;h=d.length;r=rnd(.031,.041)
                g.lathe(end,[(r*.28,0),(r*.67,h*.086),(r*.887,h*.26),(r,h*.56),(r*.98,h*.84),(r*.827,h*.967),(r*.61,h)],rng.choice(['玉米','玉米','玉米橙']),12,d,stretch=True,irregular=.033)
                mat=rng.choice(['秋叶','穗皮'])
                g.rod(head,neck,.014,mat,5,.011)
                for a in (-1,1):
                    side=outward*.66+across*a*.7
                    leaf(g,[head-d*.133+side*.028,head+side*.028,neck+side*.018,neck+side*.069+V((0,0,rnd(.047,.127))),neck+side*.115+V((0,0,rnd(.002,.068)))],side,[.003,.018,.013,.014,.0009],mat)
                if rnd(0,1)>.65:
                    leaf(g,[head+outward*.009,head-.18*d+outward*.036,head-.46*d+outward*.046,end+outward*.063+V((0,0,.054))],outward,[.007,.017,.013,.0008],'穗皮')
                if i%2==0:g.rod(end,end+outward*.006+V((0,0,-.019)),r*.213,'枯枝',5,.003)
            g.ring(neck,.033,.0045,'黄麻',10,4)
        g.finish()


def firewood():
    g=Part('柴堆_木桩',(-3.485,-5.909,0))
    for x in (-.856,.856):
        g.rod((x,0,-.012),(x*1.061,-.054,.946),.036,'老树皮',8,.027,irregular=.18)
        g.rod((x,.242,-.008),(x*1.035,.222,.911),.029,'枯枝',8,.026,irregular=.14)
        g.rod((x,-.18,.05),(x,.224,.056),.044,'老树皮',8,.042)
    for y in (-.146,.145):g.box((0,y,.063),(1.816,.106,.112),'旧木',.008)
    g.finish()
    for row,count in enumerate((14,14,14,13,13,12,11,9,5)):
        g=Part('柴堆_柴火%02d'%row,(-3.485,-5.899,0))
        for j in range(count):
            x=(j-(count-1)*.5)*.114+rnd(-.009,.009)+.018*(row%2)
            z=.164+row*.099+rnd(-.009,.012)
            y0=rnd(.14,.254);y1=rnd(-.357,-.178)
            r=rnd(.048,.067)
            q=V((x+rnd(-.027,.024),y1,z));p=V((x,y0,z+rnd(-.023,.03)))
            axis=q-p;h=axis.length;n=rng.randrange(6,11)
            mat=rng.choice(['老树皮','老树皮','旧木','枯枝'])
            g.lathe(p,[(r*.92,0),(r,h*.58),(r*.94,h),(r*.81,h+.002),(r*.81,h+.004)],[mat,mat,mat,'木芯'],n,axis,irregular=.206,smooth=False,aspect=rnd(.813,1.032))
            if j%2==0:
                a=rnd(0,T);v=V((cos(a),0,sin(a)))
                base=q+axis.normalized()*.005
                g.panel([base-v*.01,base+v*r*.65,base+v*r*.43+V((.003,0,.003))],'旧木')
            if rnd(0,1)>.85:g.rod(q+.027*V((0,1,0)),q+V((rnd(-.081,.077),-.044,.09)),.019,'老树皮',6,.011,irregular=.17)
        g.finish()
    g=Part('柴堆_枯枝捆',(-3.499,-5.885,.934))
    for i in range(29):
        y=rnd(-.158,.107);z=.078+(.122-abs(y))*.63+rnd(-.022,.033);r=rnd(.008,.023)
        g.path([(-rnd(.604,.898),y+rnd(-.072,.048),z+rnd(-.025,.097)),(-.3,y,z),(.354,y,z+rnd(-.013,.029)),(rnd(.614,.86),y+rnd(-.051,.048),z+rnd(-.031,.113))],[r,r*.84,r*.69,rnd(.004,.009)],rng.choice(['枯枝','老树皮','榆木']),6)
    for x in (-.311,.298):
        for w in (-.005,.005):g.ring((x+w,-.019,.065),.154,.006,'黄麻',18,5,(1,0,0))
    g.finish()



def coal_piece(g,c,spent=False):
    from mathutils.geometry import tessellate_polygon
    o=V(c);h=.088
    mat='煤渣' if spent else '煤'
    def circle(cx,cy,r,n,s):return [o+V((cx+r*cos(i*T/n),cy+s*r*sin(i*T/n),h)) for i in range(n)]
    rings=[circle(0,0,.071,20,1)]
    phi=rnd(0,T)
    for n,r in ((3,.017),(9,.047)):
        for i in range(n):
            a=phi+i*T/n
            rings.append(circle(r*cos(a),r*sin(a),.0108,7,-1))
    tops=[];bots=[]
    for j,row in enumerate(rings):
        top=[g.add(p) for p in row];btm=[g.add(p-V((0,0,h))) for p in row]
        tops.extend(top);bots.extend(btm)
        for i in range(len(row)):
            g.face((btm[i-1],btm[i],top[i],top[i-1]),mat if not j else '深暗')
    for tri in tessellate_polygon(rings):
        g.face([tops[k] for k in tri],mat)
        g.face([bots[k] for k in tri[::-1]],mat)


def coal():
    p=(-4.533,-4.896,.081)
    g=Part('蜂窝煤炉与烟筒',p)
    g.lathe((0,0,0),[(.18,.012),(.182,.04),(.165,.052),(.155,.365),(.176,.372),(.176,.407),(.158,.407),(.139,.394),(.125,.338),(.077,.335),(.077,.256)],['锅底','铁','铁锈红','锈','铁','铁','煤渣','熏黑','熏黑','煤'],32)
    for h,r in ((.061,.167),(.328,.158),(.368,.158)):g.ring((0,0,h),r,.004,'锈',28,5)
    g.box((.157,0,.114),(.045,.163,.121),'铁',.006)
    g.box((.179,0,.114),(.012,.138,.086),'深暗',.005)
    g.box((.189,-.041,.109),(.013,.093,.099),'锈',.003)
    g.rod((.192,-.032,.11),(.225,-.032,.11),.009,'铁',8)
    for i in range(4):
        a=i*pi*.5+.19
        g.box((.129*cos(a),.129*sin(a),.423),(.081,.017,.042),'铁',.003,a)
    g.path([(-.116,0,.287),(-.194,0,.301),(-.24,0,.359),(-.249,0,.449),(-.249,0,2.1),(-.27,0,2.163),(-.379,0,2.204)],.054,'白铁',14)
    for z in (.534,1.32,2.054):g.ring((-.249,0,z),.055,.007,'锈',14,5)
    for y in (-.119,.119):g.box((-.301,y,1.32),(.137,.025,.028),'铁',.004)
    g.box((-.246,0,1.32),(.026,.258,.024),'铁',.003)
    for s in (-1,1):
        g.path([(-.065,s*.141,.273),(-.056,s*.193,.261),(.05,s*.193,.261),(.065,s*.141,.273)],.006,'铁',6)
    g.finish()
    g=Part('蜂窝煤_煤垛',(-3.955,-5.229,.081))
    for j,h in enumerate([4,5,4,4,3,3,2]):
        x=(j%4)*.15;y=(j//4)*.15
        for k in range(h):coal_piece(g,(x+rnd(-.003,.003),y+rnd(-.003,.003),k*.088))
    coal_piece(g,(.443,.174,0),True);coal_piece(g,(.599,.146,0),True)
    g.finish()
    g=Part('火钳',(-4.226,-5.291,.074))
    for s in (-1,1):
        g.path([(.064*s,0,.01),(.072*s,-.019,.13),(0,-.036,.216),(-.046*s,-.094,.515),(-.047*s,-.103,.558)],.006,'铁',6)
        g.ring((-.046*s,-.104,.584),.029,.005,'锈',14,5,(0,1,0))
    g.rod((0,-.045,.216),(0,-.021,.216),.011,'白铁',8);g.finish()
    g=Part('粗陶水缸',(-2.695,-4.955,.081))
    g.lathe((0,0,0),[(.196,0),(.201,.016),(.228,.109),(.289,.342),(.293,.44),(.277,.552),(.251,.586),(.253,.621),(.278,.632),(.278,.653),(.248,.657),(.239,.618),(.235,.589),(.26,.55),(.271,.452),(.268,.344),(.211,.118),(.175,.033)],'酱釉',36)
    for h,r in ((.343,.289),(.469,.29),(.482,.289),(.62,.255)):g.ring((0,0,h),r,.0042,'酱色',36,5)
    g.rod((0,0,.431),(0,0,.434),.269,'水面',36);g.finish()
    g=Part('水瓢',(-2.629,-4.97,.735),.371)
    g.lathe((-.12,0,0),[(.052,-.066),(.089,-.041),(.116,.013),(.117,.024),(.109,.025),(.108,.019),(.082,-.032),(.046,-.055)],'竹',21,aspect=.793)
    g.path([(-.013,0,.013),(.039,0,.014),(.121,0,.017),(.215,0,.033),(.239,0,.036)],[.028,.021,.019,.024,.016],'竹',9);g.finish()


def pepper_tray():
    c=(-1.528,-1.837,0)
    g=Part('竹匾_木架',c)
    for i in range(3):
        a=i*T/3
        g.rod((.257*cos(a),.257*sin(a),0),(-.234*cos(a),-.234*sin(a),.533),.021,'竹',9,.016)
        g.rod((.241*cos(a),.241*sin(a),.017),(-.215*cos(a),-.215*sin(a),.511),.018,'榆木',8)
        g.ring((0,0,.282+i*.013),.051,.005,'黄麻',13,4)
    g.ring((0,0,.521),.229,.014,'枯枝',28,6);g.finish()
    g=Part('竹匾_手编',(*c[:2],.535))
    g.rod((0,0,-.001),(0,0,.007),.298,'藤编',40)
    g.lathe((0,0,0),[(.295,0),(.32,.039),(.328,.081),(.323,.083),(.314,.039),(.291,.006)],'藤编',40,caps=False)
    for i in range(4):g.ring((0,0,.079+i*.0048),.326,.0034,'竹' if i%2 else '榆木',40,5)
    for i in range(34):
        a=i*T/34;u=V((cos(a),sin(a),0))
        g.path([u*.294+V((0,0,.003)),u*.327+V((0,0,.068)),u*.331+V((0,0,.096)),u*.322+V((0,0,.096)),u*.313+V((0,0,.037))],.0027,'黄麻',4)
    g.finish()
    g=Part('秋晒红辣椒',(*c[:2],.545))
    for j in range(114):
        a=rnd(0,T);r=sqrt(rnd(0,1))*.251
        p=V((r*cos(a),r*sin(a),.013+.04*max(0,(j/114-.2))*(1-r*.7)))
        t=rnd(0,T);u=V((cos(t),sin(t),0));v=V((-sin(t),cos(t),0));b=rnd(-.031,.031)
        w=rnd(.741,1.23)
        head=p-u*(.037*w)-v*(b*.3)
        g.path([head-u*.017*w+v*.009,head-u*.009*w,head,head+u*.006],[.002,.0029,.006,.007],rng.choice(['叶绿','枯枝']),5)
        g.path([head,p-.024*u*w,p,p+.032*u*w+v*b*.35+V((0,0,.006)),p+.055*u*w+v*b+V((0,0,rnd(-.004,.011)))],[.007*w,.012*w,.01*w,.006*w,.0007],rng.choice(['辣椒','辣椒','辣椒干']),6)
    g.finish()


def yard_tools():
    # A tied sorghum broom and hoe lean against the rendered east face of the kitchen.
    o=(-1.694,-2.371,0)
    g=Part('高粱扫帚',o,-.173)
    g.rod((-.046,0,.254),(-.237,.129,1.358),.015,'竹',10,.013)
    for i in range(6):
        t=i/6;v=V((-.046,0,.254)).lerp(V((-.237,.129,1.358)),t)
        g.ring(v,.015,.0027,'黄麻',10,4,(-.191,.129,1.104))
    for i in range(106):
        u=rnd(-1,1);a=rnd(-.032,.034)
        g.path([(-.074+a*.21,.009+u*.017,.437),(-.05+a*.6,u*.049,.279),(-.033+a,u*.093,.142),(.021+a*.86,u*.183+rnd(-.011,.011),rnd(.004,.042))],[.004,.0046,.004,.0014],rng.choice(['枯枝','竹','秋叶','黄麻']),4)
    for k,(x,z,w) in enumerate(((-.065,.364,.039),(-.058,.326,.048),(-.042,.234,.074))):
        for j in range(3):
            g.path([(x+w*.546*cos(i*T/14),w*sin(i*T/14),z+j*.008) for i in range(15)],.004,'铁锈红' if k!=1 else '黄麻',5)
    g.finish()
    g=Part('铁锹',(-1.688,-4.363,.002))
    g.rod((-.038,0,.179),(-.215,.17,1.207),.019,'榆木',12,.016)
    g.rod((-.037,0,.188),(-.063,.027,.343),.025,'锈',12,.022)
    points=[(-.026,-.107,.257),(.009,-.102,.059),(.021,-.069,.014),(.027,0,0),(.021,.069,.014),(.009,.102,.059),(-.026,.107,.257)]
    for p,q in zip(points,points[1:]):g.panel([p,q,(.005,0,.221)],'铁')
    g.path(points[1:6],.0026,'白铁',5)
    for s in (-1,1):
        g.rod((-.029,.104*s,.254),(-.029,.009*s,.254),.007,'铁',8)
        g.rod((-.215,.17,1.186),(-.248,.199+.071*s,1.343),.008,'铁',8)
    g.rod((-.248,.113,1.344),(-.248,.283,1.344),.013,'旧木',10);g.finish()
    g=Part('锄头',(-1.715,-4.943,.009))
    g.rod((0,0,.038),(-.207,.131,1.536),.022,'旧木',11,.016)
    g.rod((0,0,.034),(-.008,.011,.118),.028,'锈',10)
    g.panel([(0,-.041,.071),(.211,-.081,.002),(.211,.081,.002),(0,.041,.071)],'铁')
    g.rod((.208,-.081,.004),(.208,.081,.004),.003,'白铁',6)
    g.path([(0,0,.057),(.051,0,.055),(.147,0,.025)],.007,'锈',6);g.finish()
    g=Part('斗笠',(-1.902,-5.184,1.668),0)
    g.rod((-.067,0,.123),(.128,0,.137),.01,'锈',7)
    g.lathe((0,0,0),[(.317,0),(.294,.017),(.144,.108),(.096,.158),(.038,.202),(.015,.21)],'藤编',36,(1,0,.059),caps=False)
    for r,x in ((.315,.001),(.311,.006),(.286,.022),(.157,.102),(.096,.159),(.04,.199)):
        g.ring((x,0,x*.059),r,.004,'竹' if r>.1 else '旧木',36,4,(1,0,.059))
    g.path([(.013,-.146,.013),(.014,-.096,-.33),(.019,-.022,-.422),(.017,.059,-.37),(.009,.13,.016)],.003,'铁锈红',5)
    g.rod((.195,0,.011),(.214,0,.012),.024,'旧木',12,.012);g.finish()


def build():
    """Append the fixtures. Does not touch the view, world, lighting or other objects."""
    TEX.mkdir(parents=True,exist_ok=True)
    rng.seed(4173);materials.clear()
    well();stove();kitchen();coal();corn();firewood();pepper_tray();yard_tools()
