"""Huaibei farmhouse. Metres, Z up, north +Y. Mesh batches keep export light."""
import bpy, random, math
from math import sin,cos,pi,sqrt
from mathutils import Vector as V, Euler
from pathlib import Path
from collections import defaultdict
from functools import lru_cache

ROOT=Path(__file__).resolve().parents[1]
T=ROOT/'textures'/'house'
R=random.Random(518)
r=R.uniform
rgb={
'black':'231e1a','shadow':'1e1712','iron':'37332d','glint':'978572','copper':'94744c',
'mud':'594d37','plaster':'c0af8d','ash':'756963','pot':'78432d','wine':'652b1b','oxide':'803626',
'haze':'5d6860','green':'455033','lichen':'72723f','sage':'777243','ochre':'aa803f','straw':'c79b55',
'corn':'d89328','paper':'d9bc8f','persimmon':'df5713','leaf1':'b66e22','leaf2':'965123','leaf3':'836224',
'sage2':'5c5d28','olive':'797130','brown':'69402a','wicker':'a57847','ceramic':'9b9a87',
'pane':'514c3b','shade':'927d60','milk':'ebd2a5','bulb':'ffcd78','peel':'8e7650',
'tileA':'504d48','tileB':'64605b','tileC':'373636','tileD':'716b5e',
'field':'847140','earth':'745138','seed':'9f7837','root':'433926','far':'655c4d',
'rubber':'252425','frame':'314443','spokes':'afa993','redtail':'a41b10','leather':'4d3526',
'teal':'45615a','skyblue':'80959d','jade':'535937','brass':'c9a65d'
}
tiles=['tileA','tileB','tileC','tileD']
def linear(s):
    return tuple(((int(s[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))
@lru_cache(None)
def mat(k):
    a=bpy.data.materials.new('Y_'+k)
    a.use_nodes=True
    nt=a.node_tree
    bs=nt.nodes.get("Principled BSDF")
    bs.inputs['Roughness'].default_value=.83
    if k in ('iron','rust','copper','glint','pane','ceramic','spokes','frame','brass','teal'):
        bs.inputs['Roughness'].default_value=.37
        bs.inputs['Metallic'].default_value=.38
    def tex(f,y):
        n=nt.nodes.new('ShaderNodeTexImage')
        n.image=bpy.data.images.load(str(T/f),check_existing=True)
        n.location=(-790,y)
        return n
    if k in rgb:
        color=linear(rgb[k])+(1,)
        bs.inputs['Base Color'].default_value=color
        a.diffuse_color=color
        if k in ('bulb','shade'):
            bs.inputs['Emission Color'].default_value=color
            bs.inputs['Emission Strength'].default_value=7 if k=='bulb' else .2
        elif k not in ('black','shadow','pane','iron','spokes'):
            n=tex('patina.jpg',250)
            blend=nt.nodes.new('ShaderNodeMixRGB')
            blend.blend_type='MULTIPLY';blend.inputs[0].default_value=1
            blend.inputs[2].default_value=tuple(min(1.0,v*3.5) for v in color[:3])+(1,)
            blend.location=(-360,350)
            nt.links.new(n.outputs[0],blend.inputs[1]);nt.links.new(blend.outputs[0],bs.inputs[0])
    else:
        n=tex(k+('.png' if k.startswith('paper_') else '.jpg'),250)
        nt.links.new(n.outputs[0],bs.inputs['Base Color'])
        if (T/(k+'_n.jpg')).exists():
            n=tex(k+'_n.jpg',-90)
            n.image.colorspace_settings.name='Non-Color'
            b=nt.nodes.new('ShaderNodeNormalMap'); b.location=(-350,-260)
            b.inputs['Strength'].default_value=.59
            nt.links.new(n.outputs[0],b.inputs[1]);nt.links.new(b.outputs[0],bs.inputs['Normal'])
        if (T/(k+'_orm.jpg')).exists():
            n=tex(k+'_orm.jpg',-430)
            n.image.colorspace_settings.name='Non-Color'
            sep=nt.nodes.new('ShaderNodeSeparateColor');sep.location=(-390,-590)
            nt.links.new(n.outputs[0],sep.inputs[0])
            nt.links.new(sep.outputs[1],bs.inputs['Roughness'])
            nt.links.new(sep.outputs[2],bs.inputs['Metallic'])
            oc=bpy.data.node_groups.get('glTF Material Output')
            if not oc:
                oc=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree')
                oc.interface.new_socket(name='Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
            out=nt.nodes.new('ShaderNodeGroup');out.node_tree=oc;out.location=(-130,-720)
            nt.links.new(sep.outputs[0],out.inputs['Occlusion'])
    a.use_backface_culling=False
    return a

class Part:
    def __init__(self):
        self.v=[];self.f=[];self.m=[];self.uv=[];self.s=[]
parts=defaultdict(Part)
group='A01_Porch'
def setg(name):
    global group
    group=name
def geometry(k,pts,faces,uvs=None,smooth=False):
    b=parts[group]
    base=len(b.v)
    b.v.extend(pts)
    for i,face in enumerate(faces):
        b.f.append(tuple(base+j for j in face));b.m.append(k);b.s.append(smooth)
        if uvs is not None:
            b.uv.extend(uvs[i])
        else:
            p=V(pts[face[0]]);q=V(pts[face[1]]);t=V(pts[face[2]])
            n=(q-p).cross(t-p);idx=max(range(3),key=lambda j:abs(n[j]))
            scale={'cement':2.75,'wood':1.3,'door':1.76,'bark':1.22,'soil':4,'path':3}.get(k,3.14)
            for j in face:
                x,y,z=pts[j]
                if idx==2: u,v=x,y
                else: u,v=(y if idx==0 else x),z
                if k=='limewall':v=(z-.13)*.951
                b.uv.append((u/scale,v/scale))
def quad(k,a,b,c,d,uv=None):
    geometry(k,[a,b,c,d],[(0,1,2,3)],[uv] if uv else None)
def box(k,c,dim,rot=None):
    a,b,h=[u*.5 for u in dim]
    x,y,z=c
    pts=[(-a,-b,-h),(a,-b,-h),(a,b,-h),(-a,b,-h),(-a,-b,h),(a,-b,h),(a,b,h),(-a,b,h)]
    if rot:
        M=Euler(rot).to_matrix()
        pts=[M@V(p)+V(c) for p in pts]
    else:pts=[(x+i,y+j,z+l) for i,j,l in pts]
    geometry(k,pts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
def tube(k,A,B,rad,top=None,n=9,cap=True,smooth=True):
    if top is None:top=rad
    A=V(A);B=V(B); t=(B-A).normalized()
    u=t.orthogonal().normalized();v=t.cross(u)
    pts=[];faces=[];uv=[]
    for i in range(n):
        a=i*2*pi/n;d=u*cos(a)+v*sin(a)
        pts.extend([A+d*rad,B+d*top])
        j=2*i;f=(j+2)%(2*n)
        faces.append((j,f,f+1,j+1))
        uv.append([(i/n,0),((i+1)/n,0),((i+1)/n,(B-A).length), (i/n,(B-A).length)])
    if cap:
        faces.extend([range(2*n-2,-1,-2),range(1,n*2,2)])
        uv.extend([[(.5+.5*cos(i*pi/n),.5+.5*sin(i*pi/n)) for i in F] for F in faces[-2:]])
    geometry(k,pts,faces,uv,smooth)
def wire(k,a,b,droop=.36,w=.009,n=14):
    A=V(a);B=V(b);p=A
    for i in range(1,n+1):
        t=i/n;q=A.lerp(B,t)-V((0,0,droop*4*t*(1-t)))
        tube(k,p,q,w,n=5,cap=False);p=q
def poster(k,c,w,h,facing=(1,0,0)):
    u=V(facing)*(w/2);v=V((0,0,h/2));p=V(c)
    quad('paper_'+k,p-u-v,p+u-v,p+u+v,p-u+v,[(0,0),(1,0),(1,1),(0,1)])
def finish():
    for name,p in parts.items():
        me=bpy.data.meshes.new(name)
        me.from_pydata(p.v,[],p.f)
        me.update()
        keys=list(dict.fromkeys(p.m))
        for k in keys:me.materials.append(mat(k))
        ids={k:i for i,k in enumerate(keys)}
        me.polygons.foreach_set('material_index',[ids[k] for k in p.m])
        me.polygons.foreach_set('use_smooth',p.s)
        layer=me.uv_layers.new()
        layer.data.foreach_set('uv',[c for xy in p.uv for c in xy])
        ob=bpy.data.objects.new(name,me)
        bpy.context.collection.objects.link(ob)
        if name in pivots:
            ob.location=pivots[name]
            from mathutils import Matrix
            me.transform(Matrix.Translation(-V(ob.location)))
        if name.startswith(('A03','A05','A06','C02','C03','C04','B02')):
            mod=ob.modifiers.new('Edge wear','BEVEL')
            mod.width=.005;mod.segments=2;mod.limit_method='ANGLE';mod.angle_limit=.62
            mod.harden_normals=True
    parts.clear()
pivots={}
def pivot(name,pos):
    setg(name);pivots[name]=pos

def roof(label,cx,cy,z,w,length,rise,flip=False,close=True):
    # Interlocking courses of clay tiles on a timber frame
    def pt(a,b,c):
        return V((cx-b,cy+a,z+c) if flip else (cx+a,cy+b,z+c))
    def block(k,a,b,c,u,v,h,angle=0):
        box(k,pt(a,b,c),(u,v,h),(angle,0,pi/2 if flip else 0))
    d=length/2; angle=math.atan(rise/d)
    setg(label+'_Rafters')
    for i in [-1,1]:
        if close:
            points=[pt(i*(w/2-.39),v,h) for v,h in ((-d,0),(d,0),(0,rise))]
            geometry('redbrick',points,[(0,1,2) if i>0 else (2,1,0)])
        block('wood',0,i*d,-.053,w+.03,.145,.16)
        block('slate',0,i*d/2,rise/2,w,.045+math.hypot(d,rise),.093,-angle*i)
        for j in range(round(w/.36)+1):
            a=-w/2+j*w/round(w/.36)
            block('wood',a,i*d/2,rise*.5-.131,.093,math.hypot(d,rise)+.16,.118,-angle*i)
        setg(label+'_GreyTiles')
        count=round(w/.218)
        for j in range(count+1):
            a=-w/2+j*w/count
            for row in range(round(d/.265)):
                h=round(d/.265)
                f=row/h;g=(row+1)/h
                A=pt(a,i*(d*(1-f)+.054),rise*f+.082)
                B=pt(a,i*d*(1-g),rise*g+.069)
                tube(R.choices(tiles,[4,3,2,1])[0],A,B,.056,.045,7,cap=row==0)
        for j in range(1,round(d/.265)):
            f=j/round(d/.265)
            block('tileC',0,i*d*(1-f),rise*f+.055,w,.025,.023,-angle*i)
        for side in (-1,1):
            block('bluebrick',side*(w/2-.015),i*d/2,rise*.5+.097,.135,math.hypot(d,rise)+.07,.225,-angle*i)
    setg(label+'_Ridge')
    block('bluebrick',0,0,rise+.145,w+.06,.23,.215)
    ceil=math.ceil(w/.32)
    for j in range(ceil):
        tube('slate',pt(-w/2+j*w/ceil,0,rise+.24),pt(-w/2+(j+1)*w/ceil+.01,0,rise+.24),.146,.138,n=10)
    for side in [-1,1]:
        block('bluebrick',side*w/2,0,rise+.245,.19,.245,.41)

def window(tag,x,y,z,w,h,side=False):
    # exterior faces south or east
    def p(u,v,l):
        return (x-v,y+u,z+l) if side else (x+u,y+v,z+l)
    def board(k,u,v,l,a,b,c):
        box(k,p(u,v,l),(b,a,c) if side else (a,b,c))
    setg(tag+'_Lintel')
    board('cement',0,-.036,0,w+.21,.43,.076)
    board('cement',0,-.02,h+.045,w+.21,.32,.11)
    for j in (-1,1):
        pivot(tag+('_Left' if j<0 else '_Right'),p(j*w/2,.046,.03))
        a=w*.5
        for v in [-1,1]:
            board('door',j*a/2+v*(a/2-.032),0,h*.5,.065,.087,h)
            board('door',j*a/2,0,h*.5+v*(h/2-.046),a,.09,.092)
        board('wood',j*a/2,0,h/2,.035,.05,h-.16)
        for l in [.33,.66]:board('wood',j*a/2,0,h*l,a-.09,.044,.038)
        board('iron',j*.092,-.061,h*.43,.023,.052,.126)
        for c in [-1,1]:
            for row in range(3):
                board(R.choice(['pane','pane','pane','pane','haze']),j*a*.5+c*a*.244,.026,h*(row+.5)/3,a*.493,.008,h*.329)
    setg(tag+'_Bars')
    for j in range(1,8):tube('rust',p((j/8-.5)*w,-.135,.02),p((j/8-.5)*w,-.135,h),.009,n=7)
    board('rust',0,-.136,h*.47,w+.02,.018,.022)

def mainhouse():
    setg('A01_HallBase')
    box('cement',(0,2.01,.054),(8.05,6.18,.252))
    box('bluebrick',(0,-1.08,.032),(8.08,.083,.237))
    box('cement',(0,-1.32,.017),(2.52,.51,.133))
    box('bluebrick',(0,4.92,1.76),(7.68,.24,3.16))
    box('stucco',(0,4.793,1.72),(7.19,.012,3.09))
    for j in [-1,1]:
        box('limewall',(j*3.72,2.287,1.73),(.24,5.03,3.1))
        box('stucco',(j*3.594,2.4,1.855),(.011,4.8,2.85))
        box('wood',(j*3.585,2.4,.246),(.028,4.8,.135))
        for a,b in [(.84,1.37),(3.09,3.6)]:
            box('limewall',(j*(a+b)/2,-.12,1.73),(b-a,.24,3.1))
        box('limewall',(j*2.23,-.12,.623),(1.72,.24,.886))
        box('limewall',(j*2.23,-.12,2.898),(1.72,.24,.764))
        window('A05_Window'+str(j),j*2.23,-.105,1.066,1.72,1.45)
    setg('A02_Ceiling')
    box('wood',(0,2.4,3.255),(7.2,4.8,.08))
    for x in [-3.45,-1.82,0,1.82,3.45]:box('wood',(x,2.4,3.112),(.158,4.8,.21))
    for y in [.16,2.45,4.63]:box('wood',(0,y,2.975),(7.21,.194,.17))
    box('limewall',(0,-.12,2.884),(1.68,.24,.792))
    setg('A03_Porch')
    for j in [-1,1]:
        box('wood',(j*.804,-.112,1.36),(.084,.28,2.36))
        for x in [j*1.13,j*3.62]:
            box('bluebrick',(x,-.884,.432),(.287,.298,.506))
            box('cement',(x,-.884,.68),(.325,.33,.08))
            box('door',(x,-.884,1.884),(.19,.19,2.35))
            box('wood',(x,-.884,2.86),(.264,.254,.108))
            for a in [-1,1]:
                box('wood',(x+a*.218,-.884,2.773),(.078,.127,.62),(0,a*.768,0))
    box('wood',(0,-.881,3.023),(7.9,.225,.21))
    box('wood',(0,-.116,2.49),(1.77,.282,.134))
    box('wood',(0,-.116,.221),(1.64,.26,.082))
    for j in (-1,1):
        pivot('A06_OpenDoor'+str(j),(j*.755,-.109,.25))
        for i in range(4):
            box('door',(j*.718,.19*i-.016,1.33),(.074,.185,2.16))
        for z in [.42,1.25,2.226]:
            box('wood',(j*.771,.267,z),(.053,.75,.119))
            for y in [-.03,.54]:
                tube('iron',(j*.8,y,z),(j*.81,y,z),.018)
        box('iron',(j*.672,.507,1.125),(.041,.097,.159))
        setg('A07_SpringPaper')
        poster('r' if j>0 else 'l',(j*.953,-.245,1.415),.169,1.92)
    poster('top',(0,-.246,2.679),1.206,.21)
    setg('A08_PorchLamp')
    for x,y,z in [(0,-.612,2.65),(.56,1.65,2.61)]:
        tube('black',(x,y,z),(x,y,3.34),.009)
        tube('iron',(x,y,z+.045),(x,y,z+.175),.15,.044,24)
        tube('ceramic',(x,y,z-.031),(x,y,z+.135),.036,.031,16)
        tube('bulb',(x,y,z-.095),(x,y,z-.02),.028,.05,20)
        tube('bulb',(x,y,z-.121),(x,y,z-.095),.009,.028,20)
    setg('A09_Meter')
    box('haze',(3.34,-.319,2.041),(.329,.159,.447))
    box('iron',(3.34,-.402,2.08),(.252,.012,.159))
    box('ceramic',(3.34,-.412,2.09),(.144,.009,.063))
    for i in range(7):box('black',(3.29+.016*i,-.418,2.094),(.011,.003,.024))
    for x in [3.28,3.34]:
        tube('iron',(x,-.29,2.26),(x,-.29,3.08),.012)
        wire('black',(x,-.27,2.786),(.03,-.6,2.79),.18,.006)
    roof('A10_TiledHall',0,2.08,3.235,8.38,6.98,1.44)

def kitchen():
    setg('B01_Kitchen')
    box('cement',(-3.525,-3.25,-.036),(3.23,4.73,.232))
    box('redbrick',(-5.02,-3.25,1.34),(.24,4.7,2.52))
    for y in [-5.5,-1.0]:box('redbrick',(-3.525,y,1.34),(2.75,.2,2.52))
    for a,b in [(-5.6,-3.85),(-2.65,-2.46),(-1.44,-.9)]:
        box('limewall',(-2.05,(a+b)/2,1.34),(.20,b-a,2.52))
    box('limewall',(-2.05,-3.25,2.38),(.20,1.2,.44))
    box('redbrick',(-2.05,-1.95,.56),(.20,1.02,.96))
    box('redbrick',(-2.05,-1.95,2.39),(.20,1.02,.42))
    window('B02_Window',-2.05,-1.95,1.04,1.02,1.14,True)
    setg('B02_KitchenFrame')
    for j in [-1,1]:
        box('wood',(-2.05,-3.25+j*.59,1.119),(.247,.093,2.08))
    box('wood',(-2.05,-3.25,2.16),(.237,1.36,.109))
    box('wood',(-3.53,-3.25,2.552),(2.9,4.4,.075))
    box('bluebrick',(-4.78,-2.58,3.2),(.37,.41,1.36))
    box('slate',(-4.78,-2.58,3.88),(.438,.49,.119))
    tube('black',(-4.78,-2.58,3.93),(-4.78,-2.58,4.16),.161,.15,16,False)
    pivot('B02_KitchenDoor',(-2.187,-3.787,.097))
    for i in range(6):
        box('wood',(-2.214,-3.878-i*.179,1.094),(.043,.177,1.991))
    for z in [.313,1.046,1.875]:
        box('door',(-2.254,-4.322,z),(.044,1.068,.102))
        for i in range(6):tube('iron',(-2.282,-3.878-i*.179,z),(-2.273,-3.878-i*.179,z),.009)
        tube('iron',(-2.187,-3.787,z-.06),(-2.187,-3.787,z+.06),.018)
        box('iron',(-2.174,-3.789,z),(.078,.041,.074))
    tube('iron',(-2.279,-4.72,1.098),(-2.314,-4.72,1.098),.034)
    roof('B04_KitchenRoof',-3.54,-3.25,2.59,5.24,3.95,.869,True)

def enclosure():
    setg('C01_Boundary')
    def wall(x,y,a,b,h):
        box('redbrick',(x,y,h/2-.06),(a,b,h+.12))
        box('bluebrick',(x,y,h-.02),(a+.038,b+.038,.12))
        box('slate',(x,y,h+.052),(a+.11,b+.11,.055))
        box('bluebrick',(x,y,.125),(a+.015,b+.014,.302))
    wall(5.12,-1.87,.24,12.28,1.895)
    wall(-5.12,-1.88,.24,12.32,1.886)
    for j in (-1,1):
        wall(j*4.44,4.19,1.22,.24,1.883)
        wall(j*3.212,-8.12,3.997,.24,1.84)
        box('redbrick',(j*1.256,-8.1,1.292),(.423,.5,2.65))
        box('bluebrick',(j*1.256,-8.1,.256),(.45,.532,.548))
        box('cement',(j*1.256,-8.1,2.527),(.49,.578,.14))
        for y in [-6.82,-4.58,-2.26,.02,2.26]:
            if not (j<0 and -5.74<y<-.88):box('bluebrick',(j*5,y,.944),(.159,.242,1.935))
    setg('C02_GateFrame')
    box('wood',(0,-8.09,2.405),(2.14,.26,.184))
    for j in [-1,1]:
        pivot('C03_Gate'+str(j),(j*1.04,-8.112,0))
        for i in range(6):
            x=j*(.117+i*.17)
            box('door',(x,-8.12,1.163),(.168,.097,2.251))
            for z in [.328,1.17,2.02]:
                tube('iron',(x,-8.013,z),(x,-8.0,z),.019,n=8)
        for z in [.328,1.17,2.02]:
            box('wood',(j*.543,-8.039,z),(1.002,.065,.129))
            box('rust',(j*.882,-8.18,z),(.336,.023,.088))
        for z in [1.107,1.246]:
            box('rust',(j*.26,-7.935,z),(.076,.158,.018))
        box('rust',(j*.26,-7.864,1.176),(.076,.016,.149))
        poster('fu',(j*.537,-8.174,1.40),.35,.35)
    pivot('C04_SlideBolt',(0,-7.917,1.17))
    box('wood',(0,-7.923,1.176),(1.217,.087,.105))
    box('iron',(-.427,-7.919,1.202),(.058,.097,.173))
    setg('C05_GateSign')
    poster('no',(-1.25,-8.36,2.1),.357,.122)
    roof('C06_GateRoof',0,-8.1,2.61,3.37,1.315,.336,False,False)
    setg('C08_Drain')
    for i in range(22):
        box('slate',(-1.033,-1.691-.278*i,-.004),(.118,.271,.031))
    for i in range(9):
        box('cement',(r(-.08,.08),-1.897-.697*i,-.022),(r(1.14,1.54),r(.57,.69),.055),(0,0,r(-.069,.069)))

def build():
    R.seed(518)
    mainhouse();kitchen();enclosure()
    import village,details
    village.build()
    details.build()
    finish()
