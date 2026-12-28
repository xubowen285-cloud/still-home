"""北屋守夜。米制，北为 +Y。直接调用 build() 即可加入当前场景。"""
from pathlib import Path
from math import sin, cos, pi, sqrt
import calendar, random
import bpy
from mathutils import Vector
import numpy as np
from PIL import Image, ImageFont, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
TEX = ROOT / 'textures' / 'hall'
FLAMES = [(-.59,4.22,1.62),(.59,4.22,1.62),(.32,4.045,1.235)]
SCREEN = (-2.948,2.2,1.26)
M = {}
R = random.Random(1142)
P = pi*2


def textures():
    """Generate original tileable model materials and labels once, retaining user edits."""
    TEX.mkdir(exist_ok=True, parents=True)
    rng = np.random.default_rng(1986)
    def save(im,name):
        dst = TEX/(name+'.png')
        if not dst.exists():
            im.save(dst)
    def font(size, name='simkai.ttf'):
        return ImageFont.truetype('C:/Windows/Fonts/'+name,size)
    def noise(x,y,w,h):
        a=rng.standard_normal((y,x)).astype('f')
        return np.asarray(Image.fromarray(a).resize((w,h),Image.Resampling.BICUBIC))
    if not (TEX/'calendar_2k.png').exists():
        w,h=896*3,1280*3
        xy=np.clip([227,209,170]+(noise(10,8,w,h)*3+noise(380,560,w,h)*5)[:,:,None],0,255).astype('uint8')
        im=Image.fromarray(xy)
        class CalendarArt:
            def __init__(self):
                self.ctx=ImageDraw.Draw(im,'RGBA')
            def __getattr__(self,key):
                def draw(xy,*args,**kw):
                    coords=[(3*u,3*v) for u,v in xy] if isinstance(xy[0],tuple) else tuple(u*3 for u in xy)
                    if key!='text' and len(args)==2:args=args[0],args[1]*3
                    if 'width' in kw:kw['width']*=3
                    if 'font' in kw:kw['font']=kw['font'].font_variant(size=3*kw['font'].size)
                    getattr(self.ctx,key)(coords,*args,**kw)
                return draw
        d=CalendarArt()
        russet=(154,42,25)
        def text(x,y,s,f,c=russet): d.text((x,y),s,c,font=f,anchor='mm')
        d.rectangle((29,31,866,1248),outline=russet,width=4)
        text(449,107,'太 平 乡 农 资 站',font(95,'SIMLI.TTF'))
        d.rectangle((45,176,850,528),(202,199,166))
        d.ellipse((598,202,701,305),(193,85,48))
        for i in range(6):
            pts=[(k,302+i*38+int(19*cos(k*.018+3*i))+int(12*sin(k*.007+i))) for k in range(45,851,5)]
            d.polygon(pts+[(850,527),(45,527)],(126-i*8,138-i*8,117-i*6))
        for k in [130,220,274,337,508,580,665]:
            a=429+int(49*cos(k*.008));b=int(rng.integers(30,85))
            d.rectangle((k,a-47,k+b,a),(219,205,170))
            d.polygon([(k-13,a-47),(k+5,a-74),(k+b-5,a-74),(k+b+12,a-47)],(62,68,65))
            d.rectangle((k+11,a-26,k+24,a),(84,73,59))
        for k in range(120):
            a=int(rng.integers(190,861))
            d.line((a,520,a+19,510+int(rng.integers(-12,12))),(206,179,126,88),3)
        text(210,600,'2008 年',font(69,'simhei.ttf'))
        text(459,604,'11',font(132,'msyhbd.ttc'))
        text(686,600,'月   戊子',font(57))
        d.rectangle((47,687,850,747),russet)
        small=font(53,'simhei.ttf')
        big=font(61,'msyhbd.ttc')
        for j,s in enumerate('日一二三四五六'): text(103+j*115,717,s,small,(242,226,194))
        for i,week in enumerate(calendar.Calendar(6).monthdayscalendar(2008,11)):
            for j,num in enumerate(week):
                if num: text(103+j*115,787+i*73,str(num),big,russet if j in (0,6) else (54,53,48))
        d.line((48,1194,847,1194),russet,3)
        text(448,1220,'五  谷  丰  登       ·       六  畜  兴  旺',font(32))
        for i in range(120):
            u,v=rng.integers(0,896),rng.integers(0,1280)
            d.ellipse((u,v,u+rng.integers(2,10),v+rng.integers(2,11)),(96,47,18,35))
        save(im,'calendar_2k')
    if not (TEX/'crochet_2k.png').exists():
        im=Image.new('RGBA',(2048,2048),(191,179,150,0))
        d=ImageDraw.Draw(im)
        for i in range(-1,6):
            for j in range(-1,6):
                x,y=i*512,j*512
                for a in range(8):
                    t=a*P/8
                    u,v=x+144*cos(t),y+144*sin(t)
                    d.line((x,y,x+260*cos(t),y+260*sin(t)),(193,179,149,255),19)
                    for k in range(3):
                        r=60-k*11
                        d.ellipse((u-r,v-r,u+r,v+r),outline=(212,202,180,255),width=9)
                        d.ellipse((u-r,v-r,u+r,v+r),outline=(236,225,197,255),width=3)
                for radius in (64,220,252):
                    d.ellipse((x-radius,y-radius,x+radius,y+radius),outline=(202,190,162,255),width=20)
                    for a in np.linspace(0,P,120):
                        d.line((x+radius*cos(a),y+radius*sin(a),x+(radius-18)*cos(a+.04),y+(radius-18)*sin(a+.04)),(155,143,120,255),3)
        save(im,'crochet_2k')
    for label,txt in [('shou','壽'),('brand','华  星'),('motto','奠'),('label','喜 雀 牌')]:
        if (TEX/(label+'_2k.png')).exists(): continue
        w=2048 if len(txt)==1 else 5000
        im=Image.new('RGBA',(w,2048),(181,143,77,0))
        d=ImageDraw.Draw(im)
        c=(207,165,98,255) if label!='motto' else (29,27,26,255)
        d.text((w//2,1012),txt,c,font=font(1748 if w==2048 else 1332),anchor='mm')
        save(im,label+'_2k')


def pbr_maps(name):
    scans=TEX/'scans'
    pbr=TEX/'pbr'
    source={
        'walnut':'wood_table_worn','pine':'wood_table_worn','bamboo':'bamboo_veneer',
        'blackwood':'fine_grained_wood','lacquer':'lacquered_cherry_wood',
        'linen':'rough_linen','satin':'rough_linen','bronze':'rusty_metal_02',
        'iron':'rusty_metal_02','copper':'rusty_metal_02'
    }.get(name)
    kind='glaze' if name in ('jade','china','berry') else ('scuffed' if name in ('case','black') else 'wax')
    color=pbr/(name+'.jpg')
    if (TEX/(name+'_2k.png')).exists():color=TEX/(name+'_2k.png')
    n=pbr/'fine_normal.jpg'
    orm=pbr/(kind+'_orm.jpg')
    if source:
        n=scans/(source+'_nor_gl_2k.jpg')
        if name not in ('iron','copper','linen','satin','pine'):
            color=scans/(source+('_col' if name=='blackwood' else '_diff')+'_2k.jpg')
        orm=pbr/'metal_orm.jpg' if name in ('iron','bronze','copper') else scans/(source+'_arm_2k.jpg')
    return (color,n,orm) if all(f.exists() for f in (color,n,orm)) else None


def add_pbr(m,bs,normal,orm,normal_strength):
    nt=m.node_tree
    def image(path,y):
        n=nt.nodes.new('ShaderNodeTexImage')
        n.location=(-890,y)
        n.image=bpy.data.images.load(str(path),check_existing=True)
        n.image.colorspace_settings.name='Non-Color'
        return n
    n=image(normal,-640)
    normal_node=nt.nodes.new('ShaderNodeNormalMap')
    normal_node.location=(-336,-583)
    normal_node.inputs['Strength'].default_value=normal_strength
    nt.links.new(n.outputs[0],normal_node.inputs[1])
    nt.links.new(normal_node.outputs[0],bs.inputs['Normal'])
    o=image(orm,-229)
    sep=nt.nodes.new('ShaderNodeSeparateColor')
    sep.location=(-524,-261)
    nt.links.new(o.outputs[0],sep.inputs[0])
    nt.links.new(sep.outputs[1],bs.inputs['Roughness'])
    nt.links.new(sep.outputs[2],bs.inputs['Metallic'])
    group=bpy.data.node_groups.get('glTF Material Output')
    if not group:
        group=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree')
        group.interface.new_socket('Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
        group.nodes.new('NodeGroupOutput')
        group.nodes.new('NodeGroupInput')
    oc=nt.nodes.new('ShaderNodeGroup')
    oc.node_tree=group;oc.location=(-252,-227)
    nt.links.new(sep.outputs[0],oc.inputs['Occlusion'])


def material(name,col=None,metal=0.,rough=.72,em=0.,path=None,cut=False):
    maps=pbr_maps(name)
    if maps:
        path=maps[0]
        col=None
    m=bpy.data.materials.new('H_'+name)
    m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Metallic'].default_value=metal
    b.inputs['Roughness'].default_value=rough
    if col:
        m.diffuse_color=(*col,1)
        b.inputs['Base Color'].default_value=(*col,1)
        if em: b.inputs['Emission Color'].default_value=(*col,1)
    else:
        tex=m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.location=(-410,260)
        tex.image=bpy.data.images.load(str(path if path else TEX/(name+'.png')),check_existing=True)
        if tex.image.users==1 and not tex.image.name.startswith('H_'): tex.image.name='H_'+tex.image.name
        m.node_tree.links.new(tex.outputs[0],b.inputs['Base Color'])
        if em: m.node_tree.links.new(tex.outputs[0],b.inputs['Emission Color'])
        if cut:
            m.node_tree.links.new(tex.outputs[1],b.inputs['Alpha'])
            m.surface_render_method='DITHERED'
            m.blend_method='CLIP'
    b.inputs['Emission Strength'].default_value=em
    if maps:
        add_pbr(m,b,maps[1],maps[2],.45 if name in ('linen','satin') else .75)
    elif name in ('portrait','screen') and (TEX/'pbr/fine_normal.jpg').exists():
        add_pbr(m,b,TEX/'pbr/fine_normal.jpg',TEX/'pbr/glaze_orm.jpg',.12)
    M[name]=m
    return m


def palette():
    for name in ('pine','bamboo','walnut','satin','linen','calendar','paper','ash','bone','peel','berry','cinnabar'):
        material(name)
    for n,r in [('lacquer',.31),('blackwood',.44),('case',.49),('china',.24),('jade',.27)]:
        material(n,rough=r)
    for n in ('copper','bronze','iron'): material(n,metal=.65,rough=.41)
    for n in ('shou','label','brand','motto','crochet'): material(n,cut=True)
    material('black',(.008,.007,.006))
    material('blue',(.012,.042,.10),rough=.25)
    material('fire',(1,.31,.024),em=7.)
    material('tip',(1,.06,.003),em=3.)
    material('led',(.9,.015,.002),em=1.2)
    for n,path,c,e in [('portrait','portrait.png',(.22,.21,.192),0),('screen','tv.png',(.026,.048,.053),.70)]:
        p=TEX.parent/path
        material(n,None if p.exists() else c,path=p,em=e,rough=.27)


def rounded(w,h,r,n=3):
    k=[]
    for a,s,t in [(0,1,1),(1,-1,1),(2,-1,-1),(3,1,-1)]:
        for j in range(n+1):
            th=(a+j/n)*pi*.5
            k.append((s*(w/2-r)+cos(th)*r,t*(h/2-r)+sin(th)*r))
    return k


class Part:
    """Batch related primitives; local origin keeps each interactable separately transformable."""
    def __init__(self,name):
        self.name='H_'+name
        self.v=[]; self.f=[]; self.uv=[]; self.mat=[]; self.smooth=[]; self.slots=[]
    def face(self,indices,mat,uv=None,smooth=False):
        if mat not in self.slots: self.slots.append(mat)
        self.mat.append(self.slots.index(mat))
        self.f.append(indices)
        self.smooth.append(smooth)
        if uv is None:
            pts=[Vector(self.v[i]) for i in indices]
            a=pts[1]-pts[0]
            b=pts[-1]-pts[0]
            if b.length>a.length: a,b=b,a
            norm=a.cross(b)
            x=a.normalized(); y=norm.cross(x).normalized()
            u,v=R.random(),R.random()
            uv=[(p.dot(x)*1.14+u,p.dot(y)*1.84+v) for p in pts]
        self.uv.extend(uv)
    def quad(self,pts,mat,repeat=(1,1)):
        i=len(self.v);self.v.extend(pts)
        u,v=repeat
        self.face((i,i+1,i+2,i+3),mat,[(0,0),(u,0),(u,v),(0,v)])
    def panel(self,c,w,h,mat,east=False,repeat=(1,1)):
        x,y,z=c
        if east: self.quad([(x,y+i*w/2,z+j*h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],mat,repeat)
        else: self.quad([(x+i*w/2,y,z+j*h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],mat,repeat)
    def join(self,rings,mat,smooth=False,close=True,cap=True):
        i=len(self.v);n=len(rings[0])
        for row in rings: self.v.extend(row)
        if cap: self.face(tuple(reversed(range(i,i+n))),mat)
        if smooth:
            # Cylindrical coordinates keep worn glaze, corrosion and grain continuous.
            u,v=R.random(),R.random()
            perim=max((Vector(row[0])-Vector(row[1])).length*n for row in rings)
            span=max(.25,round(perim)) if perim<.6 else max(1,round(perim))
            grain=mat in ('pine','bamboo','walnut')
            def uv(a,b):
                return (u+b,v+a*span) if grain else (u+a*span,v+b)
        for r in range(len(rings)-1):
            if smooth:
                h=(Vector(rings[r][0])-Vector(rings[r+1][0])).length
                line=1.4*h
            for j in range(n if close else n-1):
                a=i+j;b=i+(j+1)%n
                coords=[uv(j/n,0),uv((j+1)/n,0),uv((j+1)/n,line),uv(j/n,line)] if smooth else None
                self.face((a,b,b+n,a+n),mat,coords,smooth=smooth)
            if smooth:
                if grain:u+=line
                else:v+=line
            i+=n
        if cap:self.face(tuple(range(i,i+n)),mat)
    def box(self,p,size,mat,bevel=0,angle=0):
        x,y,z=p;w,d,h=size
        b=min(bevel,min(size)*.36)
        rings=[]
        for offset,r,q in ([(-h/2,b*.15,b),(-h/2+b,b,0),(h/2-b,b,0),(h/2,b*.15,b)] if b else [(-h/2,0,0),(h/2,0,0)]):
            pts=rounded(w-2*q,d-2*q,r,1) if b else [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]
            rings.append([(x+u*cos(angle)-v*sin(angle),y+u*sin(angle)+v*cos(angle),z+offset) for u,v in pts])
        self.join(rings,mat)
    def rod(self,a,b,r,mat,n=8,r2=None):
        d=(Vector(b)-Vector(a)).normalized()
        u=d.orthogonal().normalized()
        v=d.cross(u)
        circle=[u*cos(t*P/n)+v*sin(t*P/n) for t in range(n)]
        self.join([[Vector(c)+k*m for k in circle] for c,m in [(a,r),(b,r if r2 is None else r2)]],mat,True)
    def wire(self,points,r,mat,n=6):
        for a,b in zip(points,points[1:]): self.rod(a,b,r,mat,n)
    def vase(self,p,profile,mat,n=24,axis='Z',width=1.,dent=0):
        x,y,z=p
        rows=[]
        for r,h in profile:
            row=[]
            for j in range(n):
                a=P*j/n; u=r*cos(a);v=r*width*sin(a)
                if axis=='Z':row.append((x+u+h*dent,y+v,z+h))
                elif axis=='X':row.append((x+h,y+u,z+v))
                else:row.append((x+u,y-h,z+v))
            rows.append(row)
        self.join(rows,mat,True)
    def ball(self,p,r,mat,zf=1.,n=12):
        self.vase(p,[(r*cos(t),r*sin(t)*zf) for t in np.linspace(-1.48,1.48,8)],mat,n)
    def output(self,origin=None):
        if origin is None:
            origin=tuple(np.mean(self.v,axis=0))
        o=Vector(origin)
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata([Vector(v)-o for v in self.v],[],self.f)
        for name in self.slots: mesh.materials.append(M[name])
        mesh.polygons.foreach_set('material_index',self.mat)
        mesh.polygons.foreach_set('use_smooth',self.smooth)
        uv=mesh.uv_layers.new(name='UVMap')
        uv.data.foreach_set('uv',np.asarray(self.uv,dtype='f').ravel())
        mesh.update()
        obj=bpy.data.objects.new(self.name,mesh)
        collection.objects.link(obj);obj.location=o
        return obj


def altar():
    # A two-drawer farmhouse table, including carved stretchers and bail pulls.
    t=Part('Offering_table')
    t.box((0,4.35,1.04),(1.91,.8,.08),'walnut',.01)
    t.box((0,4.35,.985),(1.84,.73,.03),'pine',.005)
    t.box((0,4.35,.888),(1.755,.667,.18),'walnut',.006)
    for s in (-1,1):
        x=s*.818
        for y in (4.075,4.623):
            t.box((x,y,.58),(.088,.088,.80),'walnut',.009)
            for h in (.235,.715,.79):
                t.box((x,y,h),(.098,.098,.023),'pine',.004)
        t.box((x,4.35,.388),(.04,.552,.068),'walnut',.003)
        x=s*.401
        body=t
        t=Part('Offering_drawer_'+str(s))
        t.box((x,4.011,.889),(.751,.045,.145),'pine',.005)
        t.box((x,3.989,.889),(.693,.009,.111),'walnut',.002)
        t.vase((x,3.98,.889),[(.035,0),(.038,.006),(.018,.012)],'bronze',18,'Y')
        t.wire([(x+.031*cos(a),3.955,.871+.031*sin(a)) for a in np.linspace(0,P,14)],.0035,'bronze')
        t.rod((x,3.969,.897),(x,3.948,.897),.007,'bronze')
        t.output((x,4.011,.889))
        t=body
        t.wire([(s*u,4.049,z) for u,z in [(.82,.558),(.736,.557),(.736,.633),(.664,.633),(.664,.72),(.48,.72),(.48,.76)]],.014,'walnut',6)
    t.box((0,4.055,.77),(1.59,.051,.05),'walnut',.005)
    t.box((0,4.628,.388),(1.58,.047,.062),'walnut',.004)
    t.output()
    stool=Part('Stool_under_table')
    stool.box((.17,4.22,.581),(.407,.242,.038),'pine',.006)
    for s in (-1,1):
        for j in (-1,1):
            stool.rod((.17+.167*s,4.22+j*.119,.18),(.17+.14*s,4.22+j*.065,.568),.022,'pine',6)
        stool.rod((.015,4.22+.104*s,.32),(.325,4.22+.104*s,.32),.014,'pine')
    stool.output()
    frame=Part('Framed_memorial')
    for w,h,y,d,mat,b in [(.642,.863,4.686,.071,'blackwood',.01),(.604,.82,4.65,.022,'bronze',.005),(.59,.807,4.64,.026,'blackwood',.004),(.542,.760,4.626,.009,'bone',.002)]:
        frame.box((0,y,1.53),(w,d,h),mat,b)
    frame.box((0,4.681,1.097),(.69,.14,.034),'blackwood',.004)
    for a in (-1,1):
        rings=[]
        for i in range(24):
            u=i/23
            rings.append([(a*(.275+.087*u+.016*sin(5*u)+v*.027),4.588-.041*u+.006*cos(8*u+v*4),1.921-.71*u+.016*v) for v in [-1,-.55,-.17,.33,.62,1]])
        frame.join(rings,'satin',False,False,False)
    frame.output((0,4.681,1.08))
    portrait=Part('Portrait_replaceable')
    portrait.panel((0,4.619,1.53),.486,.681,'portrait')
    portrait.output((0,4.619,1.53))['image_slot']='H_portrait'
    for s in (-1,1):
        x=s*.59
        t=Part('Candlestick_'+('east' if s>0 else 'west'))
        t.vase((x,4.22,1.08),[(.075,0),(.079,.014),(.073,.02),(.046,.036),(.034,.043),(.023,.071),(.045,.089),(.046,.106),(.023,.126),(.014,.155),(.018,.189),(.035,.204),(.086,.218),(.085,.23),(.081,.23),(.072,.224),(.022,.224)],'bronze')
        for r,h in [(.076,.02),(.032,.06),(.025,.128),(.024,.182),(.086,.224)]:
            t.vase((x,4.22,1.08+h),[(r-.004,-.006),(r,0),(r-.004,.006)],'copper')
        t.output((x,4.22,1.08))
        wax=Part('Red_candle_'+str(s))
        wax.vase((x,4.22,1.306),[(.03,0),(.033,.005),(.032,.251),(.033,.27),(.024,.277),(.005,.263)],'cinnabar',24)
        for k in range(7):
            a=R.random()*P;r=.032
            wax.rod((x+r*cos(a),4.22+r*sin(a),1.576),(x+r*cos(a),4.22+r*sin(a),1.547-R.random()*.091),.0068,'cinnabar',7,.0018)
        wax.rod((x,4.22,1.569),(x,4.22,1.601),.003,'black',7)
        wax.output((x,4.22,1.306))
    t=Part('Oil_lamp')
    t.vase((.32,4.045,1.081),[(.048,0),(.049,.014),(.036,.025),(.066,.053),(.068,.078),(.065,.091),(.052,.093),(.036,.07)],'jade')
    t.vase((.32,4.045,1.166),[(.054,0),(.058,.004),(.056,.008)],'bronze')
    t.rod((.32,4.045,1.16),(.32,4.045,1.216),.005,'black')
    t.output((.32,4.045,1.081))
    for j,(x,y,z) in enumerate(FLAMES):
        t=Part('Flame_'+str(j))
        t.vase((x,y,z),[(.003,-.024),(.012,-.017),(.013,-.007),(.009,.009),(.006,.019),(.001,.042)],'fire',12,dent=(.18 if j%2 else -.14))
        t.output((x,y,z-.024))
    t=Part('Tripod_incense_burner')
    t.vase((0,4.09,1.114),[(.079,0),(.114,.011),(.131,.04),(.126,.084),(.105,.102),(.111,.115),(.135,.119),(.132,.132),(.117,.132),(.109,.12),(.1,.111)],'bronze',32)
    t.vase((0,4.09,1.226),[(.11,0),(.114,.006),(.037,.01)],'ash')
    for a in (pi/6,5*pi/6,3*pi/2):
        t.rod((.091*cos(a),4.09+.091*sin(a),1.08),(.071*cos(a),4.09+.071*sin(a),1.14),.015,'bronze',9,.022)
    for s in (-1,1):
        t.wire([(s*(.123+.042*cos(a)),4.09,1.207+.038*sin(a)) for a in np.linspace(-pi/2,pi/2+.37,14)],.009,'copper')
    for a in np.linspace(0,P,24,endpoint=False):
        t.ball((.128*cos(a),4.09+.128*sin(a),1.176),.005,'copper',1,6)
    t.output((0,4.09,1.08))
    for s in (-1,0,1):
        t=Part('Incense_stick_'+str(s))
        x=s*.042;z=1.54+s*.019
        t.rod((s*.018,4.09,1.23),(x,4.09,z),.00265,'pine',7)
        t.rod((x,4.09,z-.005),(x+.0015,4.09,z+.003),.00295,'tip')
        t.rod((x+.0015,4.09,z+.003),(x+.003,4.09,z+.017),.00298,'ash')
        t.output((s*.018,4.09,1.23))
    for i,(x,y) in enumerate([(-.31,4.244),(.316,4.288)]):
        t=Part('Serving_plate_'+str(i))
        t.vase((x,y,1.082),[(.06,0),(.062,.009),(.123,.019),(.14,.042),(.142,.048),(.131,.046),(.089,.027),(.058,.024)],'china')
        t.vase((x,y,1.128),[(.144,-.005),(.145,0),(.142,.003)],'blue')
        t.vase((x,y,1.131),[(.14,-.001),(.141,.001),(.133,.002)],'china')
        t.output((x,y,1.082))
        t=Part('Steamed_buns' if i else 'Tangerines')
        for k in range(4):
            a=k*P/3
            px=x+(.061*cos(a) if k<3 else 0)
            py=y+(.061*sin(a) if k<3 else 0)
            pz=1.16 if k<3 else 1.236
            if i:
                t.vase((px,py,pz),[(.039,-.049),(.053,-.033),(.058,.001),(.041,.032),(.019,.047),(.003,.053)],'bone',14)
            else:
                t.ball((px,py,pz),.053,'peel',.94,15)
                t.rod((px,py,pz+.046),(px-.005,py,pz+.054),.007,'jade',6,.003)
        t.output((x,y,1.109))
    t=Part('Paper_money')
    for k in range(9):
        t.box((-.792,4.139,1.084+k*.009),(.136,.245,.009),'paper' if k%3 else 'linen',.002,R.uniform(-.078,.078))
    t.output((-.792,4.139,1.08))
    for i,x in enumerate((-.51,-.42,-.33)):
        t=Part('Wine_cup_'+str(i))
        t.vase((x,4.025,1.082),[(.025,0),(.026,.009),(.04,.052),(.035,.055),(.025,.016)],'china',16)
        t.vase((x,4.025,1.131),[(.04,0),(.041,.003),(.036,.006)],'blue',16)
        t.output((x,4.025,1.082))


def mourning():
    t=Part('Mourning_curtain')
    t.rod((-1.45,4.71,2.98),(1.45,4.71,2.98),.022,'bamboo',15)
    def cloth(n,m,fn,mat,scale=(1.,1.)):
        # Rectangular UV patches maintain the direction of the cloth grain.
        start=len(t.v)
        for j in range(m+1):
            for i in range(n+1):
                t.v.append(fn(i/n,j/m))
        for j in range(m):
            for i in range(n):
                a=start+j*(n+1)+i
                t.face((a,a+1,a+n+2,a+n+1),mat,[(scale[0]*k/n,scale[1]*l/m) for k,l in [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]],True)
    def curtain(u,v):
        return ((u-.5)*2.25,4.744+.023*cos(u*P*23+sin(v*3))+.006*cos(39*P*u),2.96*v+(.44+.024*cos(P*u*3))*(1-v))
    cloth(130,8,curtain,'linen',(3,4))
    for s in (-1,1):
        # Side panels cinched with black ties and separate paper streamers.
        def side(u,v):
            spread=.116+.30*(1-.95**(37*abs(v-.39)))
            x=(1.105+.13*sin(v*pi))*s+spread*(u-.5)
            y=4.608+.032*cos(5*P*u+v)+.006*sin(P*13*u)+.03*sin(pi*v)
            z=2.97*v+(.35+.049*cos(u*P*2))*(1-v)
            return x,y,z
        cloth(36,22,side,'linen',(1,4))
        for k in range(3):
            t.rod((s*1.224,4.617,1.324+.025*k),(s*1.224,4.617,1.349+.025*k),.081,'satin',14)
        for j in range(4):
            def streamer(u,v):
                x=s*(1.191+.092*(j-1.5)*(1-v))+.042*(u-.5)
                y=4.473+.044*sin(4*v+j)+.029*sin(v*6)*u
                return x,y,v*1.37+(1-v)*(.64+.14*sin(j+8*s)+.024*cos(2*pi*u))
            cloth(4,14,streamer,'linen',(.2,1))
        def swag(u,v):
            return ((.01+u*1.33)*s,4.55-.051*sin(pi*u)+.022*sin(v*P*4+u*5),
                    2.95-.351*sin(u*pi)-(.08+.305*sin(u*pi))*(1-v))
        cloth(34,22,swag,'linen',(2,1))
    t.box((0,4.539,2.505),(.461,.01,.538),'paper',.0015)
    t.box((0,4.524,2.505),(.436,.013,.51),'linen')
    t.panel((.0,4.515,2.496),.408,.426,'motto')
    for s in (-1,1):
        def mourning_ribbon(u,v):
            return (s*(.692-.586*v+.055*cos(v*P))+.077*(u-.5),
                    4.493+.019*sin(P*2*v+u*2),2.895*v+(1.976+.08*abs(u-.5))*(1-v))
        cloth(6,18,mourning_ribbon,'satin')
        def frame_ribbon(u,v):
            return (s*.285*v,4.558-.026*sin(v*pi)+.008*sin(u*P),1.852+.078*v+.042*(u-.5))
        cloth(6,8,frame_ribbon,'satin')
    def rosette(x,y,z,r):
        for j in range(3):
            petals=11-j*2
            for k in range(petals):
                th=(k+.37*j)*P/petals
                def petal(u,v):
                    a=th+(u-.5)*P*1.41/petals
                    d=(.12+v*.88)*(r-.24*j*r)*(1-.18*cos(P*u))
                    return (x+d*cos(a),y-r*(j*.24+.265*sin(v*pi)+.125*cos(u*P)+.065*sin(2*P*u)),z+d*sin(a))
                cloth(5,4,petal,'satin')
        t.ball((x,y-r*.55,z),r*.246,'satin')
    rosette(0,4.475,2.934,.191)
    rosette(0,4.506,1.864,.083)
    for s in (-1,1):rosette(s*1.307,4.522,2.921,.118)
    t.output((0,4.71,2.98))


def coffin():
    # Hand-finished barrel lid; the broader head is toward the north-east corner.
    t=Part('Trestles')
    y=3.76
    for x in (1.575,2.945):
        t.box((x,y,.428),(.164,.969,.074),'walnut',.011)
        for s in (-1,1):
            t.box((x,y+s*.323,.296),(.121,.123,.235),'pine',.011)
        t.box((x,y,.284),(.051,.648,.053),'pine',.009)
    t.output()
    def hull(part,x,x2,z,w,s,mat):
        # y,z cross section. x2 = head. w is half-width at the feet.
        part.join([[(xx,y+sw*d,z+dz) for sw,dz in s] for xx,d in [(x,w),(x2,w+.062)]],mat)
    def bed(part,x,x2,z,w,profile,mat):
        hull(part,x,x2,z,w,[(a,h) for a,h in profile]+[(-a,h) for a,h in reversed(profile)],mat)
    t=Part('Coffin_body')
    bed(t,1.263,3.277,.465,.291,[(.94,.0),(1,.017),(1,.057),(.97,.074)],'blackwood')
    bed(t,1.269,3.271,.529,.276,[(.96,.0),(1,.018),(1.139,.378),(1.134,.415)],'lacquer')
    bed(t,1.245,3.3,.922,.333,[(.94,.0),(1,.029),(1,.054),(.974,.068)],'blackwood')
    for z,w in [(.566,.286),(.895,.313),(.969,.334)]:
        bed(t,1.258,3.291,z,w,[(1,.0),(1,.006)],'bronze')
    def py(x,z):
        return y-.276-.062*(x-1.269)/2.002-.106*(z-.547)-.0045
    def xy(x,z):return (x,py(x,z),z)
    # Inlaid double border and stylized cloud scrolls.
    for k in (0,.012):
        a=1.344+k;b=3.208-k;c=.606+k;d=.853-k
        route=[(a,c+.055),(a+.055,c+.055),(a+.055,c),(b-.055,c),(b-.055,c+.055),(b,c+.055),(b,d-.055),(b-.055,d-.055),(b-.055,d),(a+.055,d),(a+.055,d-.055),(a,d-.055),(a,c+.055)]
        t.wire([xy(x,z) for x,z in route],.0027,'bronze',5)
    for i in range(3):
        x=1.731+.545*i
        for s in (-1,1):
            t.wire([xy(x+s*(.097+.058*cos(a)*(1-a/10)),.733+.064*sin(a)*(1-a/10)) for a in np.linspace(0,8,19)],.0034,'bronze',5)
        t.wire([xy(x+.094*cos(a),.73+.094*sin(a)) for a in np.linspace(0,P,30)],.0041,'copper',6)
        t.quad([xy(x+u*.077,.729+v*.077) for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]],'shou')
    # Handles with rings and escutcheons.
    for x in (1.492,2.006,2.539,3.055):
        t.vase(xy(x,.754),[(.044,0),(.052,.012),(.027,.022),(.009,.039)],'bronze',14,'Y')
        t.wire([(x+.048*cos(a),py(x,.754)-.028,.72+.048*sin(a)) for a in np.linspace(0,P,20)],.006,'copper')
    t.output((2.27,y,.465))
    t=Part('Coffin_lid')
    bed(t,1.237,3.307,.993,.34,[(.956,0),(1,.021),(1,.044),(.97,.063),(.906,.073),(.825,.118),(.672,.156),(.518,.182),(.314,.204),(.119,.213)],'lacquer')
    bed(t,1.235,3.309,1.019,.342,[(1,0),(1,.008)],'bronze')
    for s in (-1,1):
        t.rod((1.241,y+s*.305,1.067),(3.299,y+s*.361,1.067),.008,'bronze')
        t.rod((1.241,y+s*.112,1.194),(3.299,y+s*.132,1.194),.005,'bronze')
    t.output((2.27,y+.338,.993))


def television():
    t=Part('Television_cabinet')
    y=2.2
    for x in (-3.44,-2.988):
        for s in (-1,1):
            t.box((x,y+.493*s,.268),(.08,.075,.176),'walnut',.008)
    t.box((-3.214,y,.363),(.572,1.134,.062),'pine',.008)
    t.box((-3.234,y,.598),(.498,1.075,.419),'walnut',.006)
    t.box((-3.214,y,.835),(.576,1.145,.052),'walnut',.01)
    for s in (-1,1):
        cy=y+s*.267
        t.box((-2.97,cy,.596),(.05,.511,.387),'pine',.007)
        t.box((-2.941,cy,.596),(.013,.436,.325),'walnut',.004)
        for h in (.45,.742):
            t.box((-2.933,cy,h),(.009,.408,.017),'pine',.003)
        for j in (-1,1):
            t.box((-2.933,cy+j*.196,.598),(.009,.018,.295),'pine',.003)
        t.vase((-2.94,y+s*.072,.62),[(.024,0),(.031,.011),(.02,.018),(.014,.022),(.019,.038)],'bronze',12,'X')
    t.output()
    t=Part('Crochet_runner')
    t.quad([(-2.923,1.729,.865),(-2.923,2.671,.865),(-3.455,2.671,.865),(-3.455,1.729,.865)],'crochet',(3.5,2))
    for i in range(120):
        u=i/120;v=(i+1)/120
        def border(q):return (-2.916+.006*sin(38*P*q),1.729+q*.942,.794+.018*cos(14*P*q))
        start=len(t.v)
        t.v.extend([border(u),border(v),(-2.923,1.729+v*.942,.865),(-2.923,1.729+u*.942,.865)])
        t.face((start,start+1,start+2,start+3),'crochet',[(3.5*u,-.25),(3.5*v,-.25),(3.5*v,0),(3.5*u,0)])
    t.output()
    t=Part('CRT_television')
    # Profile corners all contain equal numbers of vertices for uninterrupted rims.
    def shell(rows,mat):
        t.join([[(x,y+u,z+v) for u,v in rounded(w,h,r,6)] for x,w,h,r,z in rows],mat,False,True,False)
    for s in (-1,1):
        t.box((-3.18,2.2+s*.255,.893),(.327,.061,.052),'case',.008)
    shell([(-3.504,.31,.275,.046,1.213),(-3.486,.338,.306,.046,1.213),(-3.27,.392,.357,.038,1.213),(-3.176,.696,.552,.034,1.213),(-3.163,.715,.587,.033,1.213),(-3.097,.719,.591,.032,1.213)],'case')
    t.box((-3.505,y,1.217),(.006,.306,.27),'black',.002)
    shell([(-3.097,.72,.592,.032,1.213),(-3.09,.726,.595,.031,1.213),(-2.978,.726,.595,.031,1.213),(-2.967,.716,.586,.03,1.213),(-2.963,.568,.436,.048,1.26)],'iron')
    shell([(-2.963,.568,.436,.048,1.26),(-2.956,.558,.429,.044,1.26),(-2.956,.545,.414,.042,1.26),(-2.97,.51,.3825,.041,1.26)],'black')
    for s in (-1,1):
        t.box((-2.963,y+s*.317,1.233),(.014,.054,.472),'case',.004)
        for j in range(51): t.box((-2.955,y+s*.317,1.036+.008*j),(.004,.036,.0038),'black')
        for j in range(22):
            t.box((-3.116,y+s*.359,1.216-.18+.018*j),(.061,.006,.009),'black')
        for j in range(16):
            t.box((-3.042,2.2+s*(.087+.012*j),1.511),(.102,.005,.004),'black')
    t.box((-2.963,2.2,.975),(.011,.542,.062),'case',.0034)
    t.box((-2.953,2.2,.976),(.01,.316,.038),'black',.003)
    for i in range(6):
        p=Part('CRT_button_'+str(i))
        pos=(-2.944,2.2+(i-2.5)*.048,.975)
        p.box(pos,(.013,.035,.017),'iron',.004)
        p.output(pos)
    p=Part('CRT_power')
    p.box((-2.946,2.42,.976),(.03,.063,.034),'case',.007)
    p.output((-2.946,2.42,.976))
    t.vase((-2.954,2.008,.976),[(.008,0),(.008,.01),(.006,.014)],'led',12,'X')
    t.panel((-2.951,2.2,1.027),.084,.032,'brand',True)
    # Rabbit ears and an old lead hanging behind the set.
    t.box((-3.16,2.2,1.514),(.088,.194,.029),'case',.009)
    for s in (-1,1):
        t.ball((-3.16,2.2+s*.053,1.534),.022,'black')
        t.rod((-3.16,2.2+s*.053,1.534),(-3.119,2.2+s*.265,1.818),.007,'iron',8)
        t.rod((-3.119,2.2+s*.265,1.818),(-3.11,2.2+s*.436,2.039+.051*s),.004,'copper',8)
        t.ball((-3.11,2.2+s*.436,2.039+.051*s),.009,'case')
    t.output((-3.18,2.2,.867))
    t=Part('Wall_socket')
    t.wire([(-3.48,2.19,1.14),(-3.54,2.513,.879),(-3.545,2.648,.488),(-3.54,2.752,.219),(-3.47,2.893,.189),(-3.422,3.101,.187),(-3.556,3.265,.426)],.007,'black')
    t.box((-3.575,3.266,.434),(.046,.101,.122),'bone',.004)
    t.box((-3.542,3.266,.434),(.038,.041,.047),'case',.005)
    t.output()
    t=Part('CRT_screen')
    # Convex glass, no changes to texture orientation. Face is +X, image right is +Y.
    w,h=.51,.3825
    nx,ny=36,26
    for j in range(ny+1):
        for i in range(nx+1):
            b=j/ny*2-1
            dz=max(0,.041-h*.5*(1-abs(b)))
            half=w/2-.041+sqrt(max(0,.041**2-dz**2))
            a=(i/nx*2-1)*half/(w/2)
            t.v.append((-2.948-.022*(a*a+b*b-a*a*b*b),y+a*w/2,1.26+b*h/2))
    for j in range(ny):
        for i in range(nx):
            a=j*(nx+1)+i
            ids=(a,a+1,a+nx+2,a+nx+1)
            t.face(ids,'screen',[((t.v[k][1]-2.2)/w+.5,(t.v[k][2]-1.26)/h+.5) for k in ids],True)
    t.output(SCREEN)['image_slot']='H_screen'


def bamboo_chair():
    t=Part('Mended_bamboo_chair')
    # A low-backed domestic chair. Every rail is split at its bamboo nodes.
    def stem(a,b,r=.019,k=3):
        a=Vector(a);b=Vector(b)
        d=(b-a).normalized()
        t.rod(a,b,r,'bamboo',12,r*.95)
        for j in range(k):
            p=a.lerp(b,(j+.48)/k)
            t.rod(p-.004*d,p+.004*d,1.04*r,'pine',12,r*1.125)
            t.rod(p+.004*d,p+.006*d,1.13*r,'bamboo',12)
    for s in (-1,1):
        stem((-.215,s*.19,0),(-.163,s*.182,.311),.024,2)
        stem((.2,s*.19,0),(.17,s*.182,.311),.025,2)
        stem((-.198,s*.187,.126),(.18,s*.187,.126),.014,2)
        stem((.161,s*.179,.292),(.259,s*.212,.72),.025,3)
        stem((-.204,s*.192,.292),(.218,s*.192,.292),.023,3)
        stem((-.149,s*.183,.293),(-.164,s*.213,.479),.015,1)
        stem((-.188,s*.222,.479),(.216,s*.222,.479),.022,3)
        stem((s*.171,.204,.268),(s*.171,-.204,.268),.019,2)
        stem((s*.187,.195,.165),(s*.187,-.195,.165),.014,2)
    for j in range(13):
        t.box((-.181+j*.03,0,.315),(.028,.354,.021),'bamboo' if j%3 else 'pine',.004)
    for z in (.407,.587,.679):
        x=.169+.214*(z-.303)
        stem((x,.205,z),(x,-.205,z),.016,3)
    for i in range(-4,5):
        t.rod((.16,.035*i,.375),(.221,.035*i,.695),.011,'bamboo',8,.014)
    # The front knee binding broke. Wire wraps around a steel reinforcement.
    t.rod((-.241,-.184,.02),(-.21,-.185,.202),.006,'iron',8)
    for j in range(7):
        h=.043+.009*j+.008*(j//4)
        t.vase((-.215+.052*h/.311,-.189,h),[(.028,-.0024),(.031,0),(.029,.0024)],'iron',12)
    t.wire([(-.207,-.221,.103),(-.232,-.231,.129),(-.218,-.24,.137),(-.227,-.229,.118)],.0027,'iron')
    for j in range(6):
        h=.641+.008*j
        t.vase((.234, .209,h),[(.029,-.0024),(.03,0),(.029,.0024)],'paper',12)
    ob=t.output((0,0,0))
    ob.location=(3.178,2.25,.18)
    ob.rotation_euler.z=.177
    t=Part('Bamboo_basket')
    # Woven tray with narrow vertical warp and contrasting circular weft.
    t.vase((2.91,1.752,.184),[(.146,0),(.18,.056),(.188,.108),(.178,.111),(.138,.013)],'pine',28)
    for j in range(46):
        a=j*P/46
        t.rod((2.91+.145*cos(a),1.752+.145*sin(a),.185),(2.91+.191*cos(a),1.752+.191*sin(a),.291),.0047,'bamboo',5)
    for j in range(7):
        r=.151+j*.006
        z=.197+j*.015
        t.wire([(2.91+r*cos(a),1.752+r*sin(a),z) for a in np.linspace(0,P,37)],.003 if j<6 else .006,'bamboo',5)
    t.wire([(2.91+.19*cos(a),1.752,.285+.13*sin(a)) for a in np.linspace(0,pi,21)],.008,'pine',7)
    for j in range(5):
        a=j*P/5
        t.ball((2.91+.084*cos(a),1.752+.081*sin(a),.238),.048,'berry',.84,12)
    t.output()


def import_household(name,root_name,xyz,angle):
    path=ROOT/'models'/(name+'.glb')
    if not path.is_file():return False
    scene=bpy.context.scene
    if scene.objects.get(root_name):return True
    active=bpy.context.view_layer.objects.active
    selection=list(bpy.context.selected_objects)
    existing=set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    added=set(scene.objects)-existing
    for ob in sorted(added,key=lambda a:a.name):
        if collection not in ob.users_collection:collection.objects.link(ob)
        for c in list(ob.users_collection):
            if c!=collection:c.objects.unlink(ob)
        ob.select_set(False)
        if ob.type=='MESH' and (TEX/'pbr/fine_normal.jpg').exists():
            for slot in ob.material_slots:
                m=slot.material
                if not (m and m.use_nodes):continue
                b=m.node_tree.nodes.get('Principled BSDF')
                if not b or any(b.inputs[k].is_linked for k in ['Normal','Metallic','Roughness']):continue
                surface='glaze' if root_name=='Enamel_Mug' else 'metal' if 'alloy' in m.name.lower() else 'scuffed'
                add_pbr(m,b,TEX/'pbr/fine_normal.jpg',TEX/f'pbr/{surface}_orm.jpg',.34)
    root=next(o for o in added if o.name==root_name)
    root.location=xyz
    root.rotation_euler.z=angle
    bpy.context.view_layer.objects.active=active
    for ob in selection:ob.select_set(True)
    return True


def cupboard():
    t=Part('Sideboard')
    x=-2.474;y=4.439
    for i in (-1,1):
        for j in (-1,1):
            t.box((x+i*.699,y+j*.186,.27),(.084,.088,.18),'walnut',.011)
    t.box((x,y,.665),(1.489,.552,.689),'walnut',.008)
    t.box((x,y,.348),(1.52,.56,.047),'pine',.005)
    t.box((x,y,1.021),(1.545,.589,.057),'pine',.008)
    for k in range(3):
        xx=x+.481*(k-1)
        t.box((xx,4.15,.899),(.46,.045,.151),'pine',.006)
        t.box((xx,4.124,.899),(.411,.011,.114),'walnut',.004)
        for s in (-1,1):t.rod((xx+s*.052,4.125,.905),(xx+s*.052,4.094,.905),.009,'bronze')
        t.rod((xx-.057,4.094,.905),(xx+.057,4.094,.905),.009,'bronze')
        t.box((xx,4.15,.588),(.458,.04,.421),'pine',.007)
        t.box((xx,4.129,.588),(.412,.019,.377),'walnut',.006)
        t.box((xx,4.116,.588),(.362,.018,.321),'pine',.004)
        for z in (.436,.74):
            t.box((xx,4.104,z),(.327,.014,.013),'walnut')
        t.vase((xx+.143,4.1,.64),[(.02,0),(.024,.02),(.013,.029)],'bronze',15,'Y')
    t.output()
    # The glass liner sits inside a stamped sheet-metal thermos with floral print.
    for i,(x,y) in enumerate([(-2.506,4.39),(-2.702,4.496)]):
        t=Part('Thermos_'+str(i))
        mat=('berry','jade')[i]
        t.vase((x,y,1.052),[(.072,.0),(.078,.019),(.077,.304),(.072,.321),(.045,.36),(.043,.39)],mat,24)
        for h,r in [(.009,.078),(.037,.079),(.291,.079),(.376,.045)]:
            t.vase((x,y,1.052+h),[(r-.003,-.007),(r,0),(r,.008),(r-.003,.011)],'iron',24)
        t.vase((x,y,1.434),[(.044,0),(.046,.007),(.04,.044),(.033,.05)],'bone',18)
        t.panel((x,y-.079,1.147),.075,.026,'label')
        t.wire([(x+.064,y,1.334),(x+.112,y,1.318),(x+.116,y,1.173),(x+.075,y,1.135)],.01,'blackwood',10)
        # A faded floral stencil conforming to the enamel cylinder.
        for cx,cz,rad in [(0,1.223,.017),(-.024,1.244,.008),(.026,1.205,.009)]:
            for a in np.linspace(0,P,8,endpoint=False):
                pts=[]
                for q in np.linspace(0,P,12,endpoint=False):
                    du,dv=rad*(1+.72*cos(q)),rad*.49*sin(q)
                    dx=cx+du*cos(a)-dv*sin(a)
                    pts.append((x+dx,y-sqrt(.0787**2-dx*dx),cz+du*sin(a)+dv*cos(a)))
                base=len(t.v)
                t.v.extend(pts)
                t.face(tuple(range(base,base+len(pts))),'linen')
            t.vase((x+cx,y-sqrt(.0786**2-cx*cx),cz),[(rad*.36,0),(rad*.34,.0006)],'paper',12,'Y')
        t.output((x,y,1.052))
    mug=import_household('enamel_mug','Enamel_Mug',(-2.245,4.296,1.0495),-.18)
    for i,x in enumerate((-2.085,-2.238)):
        if i==1 and mug:continue
        t=Part('Tea_cup_'+str(i))
        y=4.29
        t.vase((x,y,1.052),[(.037,0),(.043,.005),(.046,.082),(.044,.087),(.04,.085),(.037,.011)],'bone',18)
        t.wire([(x+.045*cos(a),y+.045*sin(a),1.138) for a in np.linspace(0,P,25)],.0024,'blue',7)
        t.wire([(x+.039+.027*cos(a),y,1.099+.025*sin(a)) for a in np.linspace(-pi/2,pi/2,10)],.004,'bone')
        t.output((x,y,1.052))
    if not import_household('chunsheng_radio','Radio_CS802',(-3.026,4.405,1.0495),0):
        simple_radio()
    t=Part('November_2008')
    t.box((-2.055,4.776,2.068),(.478,.026,.683),'paper',.004)
    t.panel((-2.055,4.761,2.068),.476,.68,'calendar')
    t.box((-2.055,4.755,2.414),(.495,.038,.019),'iron',.004)
    t.wire([(-2.218,4.775,2.414),(-2.055,4.784,2.537),(-1.897,4.775,2.414)],.002,'blackwood')
    t.vase((-2.055,4.795,2.537),[(.004,0),(.004,.02),(.012,.024)],'iron',8,'Y')
    t.output((-2.055,4.784,2.537))


def simple_radio():
    t=Part('Radio')
    x=-3.026;y=4.405;z=1.148
    t.box((x,y,z),(.322,.147,.196),'blackwood',.015)
    t.box((x,y-.079,z),(.297,.02,.168),'iron',.006)
    t.vase((x-.059,y-.092,z),[(.072,0),(.073,.007),(.064,.011)],'black',20,'Y')
    for i in range(-7,8):
        t.box((x-.059,y-.103,z+.008*i),(.122*sqrt(1-(i/8)**2),.006,.003),'case')
    t.box((x+.076,y-.093,z+.038),(.105,.01,.036),'paper')
    for i in range(13):
        t.box((x+.034+i*.007,y-.1,z+.039),(.002,.003,.018 if i%4==0 else .01),'blackwood')
    for i in (0,1):
        t.vase((x+.05+i*.053,y-.095,z-.029),[(.021,0),(.021,.023),(.015,.025)],'case',14,'Y')
    t.wire([(x-.1,y,z+.084),(x-.104,y,z+.142),(x+.101,y,z+.142),(x+.102,y,z+.09)],.008,'case')
    t.output()


def inventory():
    names={
        '木供桌':'H_Offering_table','桌下矮凳':'H_Stool_under_table',
        '遗像相框':'H_Framed_memorial','黄铜烛台':'H_Candlestick_east',
        '红蜡烛':'H_Red_candle_1','青釉长明灯':'H_Oil_lamp',
        '三足香炉':'H_Tripod_incense_burner','线香':'H_Incense_stick_0',
        '青边供碟':'H_Serving_plate_0','供果橘子':'H_Tangerines',
        '供馍':'H_Steamed_buns','黄纸钱':'H_Paper_money','小酒盅':'H_Wine_cup_0',
        '白幡黑纱花':'H_Mourning_curtain','架棺板凳':'H_Trestles',
        '寿字漆棺':'H_Coffin_body','老电视柜':'H_Television_cabinet',
        '钩花布':'H_Crochet_runner','显像管电视':'H_CRT_television',
        '双孔插座和电源线':'H_Wall_socket','铁丝修补竹椅':'H_Mended_bamboo_chair',
        '提梁竹篮':'H_Bamboo_basket','三门餐边柜':'H_Sideboard','印花暖水瓶':'H_Thermos_0',
        '白瓷茶杯':'H_Tea_cup_0','农资站挂历':'H_November_2008',
        '磁带收录机':'Radio_CS802' if bpy.context.scene.objects.get('Radio_CS802') else 'H_Radio'}
    if bpy.context.scene.objects.get('Enamel_Mug'):names['牡丹搪瓷杯']='Enamel_Mug'
    return names


def build():
    """Add only the hall furnishings, without changing the active selection or lighting."""
    global collection
    R.seed(1142)
    M.clear()
    textures()
    palette()
    collection=bpy.data.collections.new('H_Hall')
    bpy.context.scene.collection.children.link(collection)
    altar()
    mourning()
    coffin()
    television()
    bamboo_chair()
    cupboard()
    return collection

