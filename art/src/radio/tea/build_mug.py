"""Original painted steel mug. Run with the project's bpy 4.5 Python, Pillow and NumPy."""
import bpy, math, random
from math import pi, sin, cos, hypot, atan2, tau
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
from mathutils import Vector
P=Path(__file__).resolve().parent
random.seed(531)
R=random.uniform
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.unit_settings.system='METRIC'
s.unit_settings.length_unit='MILLIMETERS'
s.render.fps=30
s.world=bpy.data.worlds.new('Studio')
s.world.color=(.36,.38,.41)
# Profile is traced continuously from the foot across the rolled rim to the inside floor.
profile=[(0,1.55),(28,1.55),(33,1.4),(34,.65),(35,.1),(36,0),(38,0),(39,.18),(40,.65),(41,1.6),(41.6,2.9),(41.9,4.1),(42.15,5.6),(42.4,8),(43.7,86),(43.85,88),(44.25,89),(45.45,89.25),(46,90.2),(46,91.35),(45.55,92.35),(44.5,92.95),(43.55,92.85),(42.7,92.2),(42.38,91.2),(42.38,89.6),(42.3,87.5),(41.05,8),(40.8,5.8),(40.4,4.35),(39.45,3.2),(38.5,2.65),(37.1,2.42),(32,2.64),(0,2.75)]
t=[0.]
for (x,y),(u,v) in zip(profile,profile[1:]): t.append(t[-1]+hypot(u-x,v-y))
zero=t[13]-8
H=326; W=274; px=2048; py=2048
img=Image.new('RGB',(px,py),'#e6e0c9'); d=ImageDraw.Draw(img)
def xy(x,y):return(round((x/W+.5)*px),round((1-(y+zero)/H)*py))
def stroke(poly,c,w): d.line([xy(*p) for p in poly],fill=c,width=max(1,round(w*px/W)),joint='curve')
def fill(poly,c):d.polygon([xy(*p) for p in poly],fill=c)
def band(a,b,c):d.rectangle([xy(-W/2,b),xy(W/2,a)],fill=c)
def circ(x,y,r,c):d.ellipse([xy(x-r,y+r),xy(x+r,y-r)],fill=c)
for a,b,c in [(t[15]-zero-.45,t[25]-zero+1.12,'#133354'),(t[15]-zero-.45,t[15]-zero-.12,'#0e223a'),(84,84.65,'#215678'),(10.4,11.2,'#25536a'),(8.8,9.12,'#305e74')]:band(a,b,c)
# Tea deposits concentrated at the junction of the inside floor and wall.
for i in range(80):
    y=t[26]-zero+i
    c=int(max(0,1-abs(i-62)/3)*12+i/6)
    band(y,y+1.03,(230-c,224-int(1.3*c),201-int(c*1.65)))
for i in range(160):
    c=int(40*math.exp(-((i*.1-6.8)/3.7)**2))+10
    y=t[27]-zero+i*.1
    band(y,y+.14,(230-c,224-int(1.3*c),201-int(c*1.65)))
def xf(pos,ang,x,y):return(pos[0]+cos(ang)*x-sin(ang)*y,pos[1]+sin(ang)*x+cos(ang)*y)
def leaf(a,b,w,color):
    l=math.dist(a,b); ang=atan2(b[1]-a[1],b[0]-a[0]); bend=R(-.4,.4)*w
    def lp(u,v):return xf(a,ang,u*l,bend*sin(pi*u)+w*v*sin(pi*u)**1.1*(1-.22*u))
    us=[n/20 for n in range(21)]
    fill([lp(u,1-(i%2)*.11) for i,u in enumerate(us)]+[lp(u,-1+(i%2)*.11) for i,u in enumerate(us[::-1])],color)
    stroke([lp(u,0) for u in us[:-2]],'#abb584',.26)
    for u in [.18,.34,.5,.66]:
        for side in [-1,1]:stroke([lp(u,0),lp(u+.16,side*.66)],'#9eb188',.15)
def bloom(x,y,rad,palette):
    def petal(ang,dist,w,h,c):
        base=(x+cos(ang)*dist,y+sin(ang)*dist)
        def pp(u,v):return xf(base,ang,h*v,w*u)
        crest=[pp(u,.94-.72*u**2+.085*sin(11*u)+.03*sin(21*u)) for u in np.linspace(-1,1,24)]
        fill(crest+[pp(.8,-.4),pp(.28,-1),pp(-.26,-1),pp(-.89,-.41)],c)
        stroke(crest,palette[3],.29)
        for i in [-.68,-.45,.52,.64]:stroke([pp(i*.73,-.24),pp(i,.62-.48*i*i)],palette[2],.18)
    circ(x,y,rad*.8,palette[0]);
    for j,(n,r,w,h) in enumerate([(10,.75,.36,.29),(8,.55,.34,.27),(7,.35,.27,.26),(5,.19,.18,.18)]):
        phi=R(0,tau)
        for i in range(n):petal(phi+i*tau/n+R(-.1,.1),r*rad*R(.89,1.1),w*rad,h*rad,palette[(j+i)%2])
    circ(x,y,.135*rad,palette[2]);
    for i in range(20):
        ang=R(0,tau); r=R(.07,.2)*rad; circ(x+cos(ang)*r,y+sin(ang)*r,R(.12,.39),'#efb53b')
red=['#b02b24','#ce4031','#8e1b25','#f1af85']; pink=['#cc5844','#dc765c','#a53432','#f2ce93']
for off in [0, -137,137]:
    for branch in [[(-11,15),(-5,23),(1,34),(3,47),(-7,64)], [(-7,23),(12,37),(20,46),(26,65)],[(1,33),(-15,37),(-26,49),(-31,60)]]:
        stroke([(off+x,y) for x,y in branch],'#385839',.89)
    for i, (x,y,u,v,w) in enumerate([(-7,22,-26,18,3),(-6,24,-25,27,4.2),(-5,24,-1,15,2),(0,30,15,19,3.6),(1,31,22,28,4.2),(-13,37,-33,32,4),(-18,42,-36,44,4.7),(-21,46,-38,54,3.6),(-24,47,-29,66,4),(-15,58,-20,75,4),(-6,58,-5,78,4),(-3,58,6,74,3.4),(12,40,30,34,3.8),(17,45,37,45,4),(19,48,35,55,3.5),(22,53,17,70,3.4),(23,57,34,65,2.63),(2,54,12,66,3.6)]):
        leaf((x+off,y),(u+off,v),w,['#22574e','#35715e','#455f42','#467860'][i%4]);
    bloom(off+12,46,11,pink); bloom(off-7,50,16,red); bloom(off+26,66,5.2,red)
# Chipped glaze, exposed steel and oxide at contact points.
def chip(x,y,r):
    samples=[(i*tau/28,R(.56,1.18)) for i in range(28)]
    for k,c in [(1.15,'#b4875a'),(.98,'#713b20'),(.71,'#302e28'),(.4,'#383435')]:
        fill([(x+1.35*k*r*m*cos(a),y+.7*k*r*m*sin(a)) for a,m in samples],c)
    for _ in range(11):circ(x+R(-2,2)*r,y+R(-1,1)*r,r*R(.01,.08),'#8b522e')
for _ in range(49):chip(R(-131,131),random.choice([R(1,5),R(88,96)]),R(.25,1.68))
for item in [(32,5,2.45),(-26,89,1.78),(28,27,.74),(-39,12,1.55),(65,77,1.5),(64,21,1.22)]:chip(*item)
for _ in range(2200):
    x=R(-134,134); y=R(-3,86);circ(x,y,R(.024,.109),random.choice(['#beb9a7','#cdc5ab','#d8cfbb','#ede3d3']))
# The handle occupies the last strip of the same atlas.
for i in range(7):chip(R(-42,42),301-zero+R(-4,4),R(.2,.74))
rng=np.random.default_rng(820)
arr=np.asarray(img).astype(np.float32)
for n,amount in [(32,2.85),(128,2),(512,2.2),(2048,2.9)]:
    noise=Image.fromarray(rng.normal(0,amount,(n,n)).astype('float32')).resize((px,py),Image.Resampling.BICUBIC)
    arr+=np.asarray(noise)[:,:,None]
tex=P/'peony.png'; Image.fromarray(np.clip(arr,0,255).astype('uint8')).save(tex)
mat=bpy.data.materials.new('Porcelain enamel • Peony');mat.use_nodes=True
nodes=mat.node_tree.nodes;bs=nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.302;bs.inputs['Metallic'].default_value=.065
tx=nodes.new('ShaderNodeTexImage');tx.location=(-480,350);tx.image=bpy.data.images.load(str(tex));tx.image.pack();mat.node_tree.links.new(tx.outputs['Color'],bs.inputs['Base Color'])
def mesh(name,vs,fs,uvs):
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(q*.001 for q in v) for v in vs],[],fs);m.update()
    u=m.uv_layers.new()
    for f,coords in zip(m.polygons,uvs):
        f.use_smooth=True
        for i,c in zip(f.loop_indices,coords):u.data[i].uv=c
    m.materials.append(mat);o=bpy.data.objects.new(name,m);s.collection.objects.link(o);return o
N=96;vs=[];fs=[];uv=[];rings=[]
for r,z in profile:
    ix=len(vs);rings.append([ix+(i%N if r else 0) for i in range(N+1)])
    for i in range(N if r else 1):
        a=tau*(i/N-.5);vs.append((r*sin(a),-r*cos(a),z))
for k in range(len(profile)-1):
    for i in range(N):
        f=[];c=[]
        for j,l in [(k,i),(k,i+1),(k+1,i+1),(k+1,i)]:
            idx=rings[j][l]
            if idx not in f:f.append(idx);c.append((l/N if profile[j][0] else (i+.5)/N,t[j]/H))
        fs.append(f);uv.append(c)
body=mesh('Enamel_Mug',vs,fs,uv)
# Drawn steel strap flares into the two welded ends.
path=[]
for a,b,c,d,n in [((42.07,75),(61,79),(72.1,77),(71.8,58),15),((71.8,58),(71.1,35),(60.6,22),(41.1,20),18)]:
    for u in np.linspace(0,1,n+1)[int(bool(path)):]:path.append(np.array(a)*(1-u)**3+3*np.array(b)*(1-u)**2*u+3*np.array(c)*(1-u)*u*u+np.array(d)*u**3)
vs=[];fs=[];uv=[];M=16
for i,p in enumerate(path):
    dx,dz=path[min(i+1,len(path)-1)]-path[max(0,i-1)];l=hypot(dx,dz);f=1+.29*max(0,1-min(i,len(path)-1-i)/3)
    for j in range(M):
        a=tau*j/M;u=math.copysign(abs(cos(a))**.52,cos(a))*f*6.7;v=math.copysign(abs(sin(a))**.52,sin(a))*f*1.46
        vs.append((p[0]-dz*v/l,u,p[1]+dx*v/l))
for i in range(len(path)-1):
    for j in range(M):
        ix=[(i,j),(i,j+1),(i+1,j+1),(i+1,j)];fs.append([a*M+b%M for a,b in ix]);uv.append([(.27+.46*a/(len(path)-1),(286+34*b/M)/H) for a,b in ix]);
for i in [0,len(path)-1]:
    fs.append([i*M+j for j in (range(M) if i else reversed(range(M)))]);uv.append([(.2+.01*cos(tau*j/M),.91+.01*sin(tau*j/M)) for j in range(M)])
handle=mesh('Welded_Strap',vs,fs,uv);handle.parent=body
for o in (body,handle):
    print(o.name,list(o.dimensions),len(o.data.loop_triangles));o.select_set(True)
bpy.context.view_layer.objects.active=body
s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.use_denoising=True
s.render.resolution_x=720;s.render.resolution_y=640;s.render.resolution_percentage=100
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
def aim(o):o.rotation_euler=(Vector((.009,0,.046))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(.086,-.232,.146));cam=bpy.context.object;cam.data.lens=62;cam.data.clip_start=.001;aim(cam);s.camera=cam
for loc,w,size in [((-.15,-.17,.23),1.35,.135),((.16,.09,.23),1.8,.10),((.2,-.11,.12),.42,.14)]:
    bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=w;l.data.shape='DISK';l.data.size=size;aim(l)
for o in s.objects:
    o.select_set(o.type=='MESH')
    if o.type!='MESH':o.hide_set(True)
bpy.context.view_layer.objects.active=body
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type!='VIEW_3D':continue
        space=area.spaces.active;space.clip_start=.0008;space.clip_end=50
        space.region_3d.view_location=(.009,0,.046)
        space.region_3d.view_distance=.25
        space.region_3d.view_rotation=cam.rotation_euler.to_quaternion()
        if screen.name=='Layout':
            space.shading.type='SOLID';space.shading.color_type='TEXTURE'
            space.overlay.show_floor=False;space.overlay.show_axis_x=False;space.overlay.show_axis_y=False
            space.overlay.show_cursor=False;space.overlay.show_outline_selected=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'enamel_mug.blend'))
model=P.parents[2]/'models'/'enamel_mug.glb'
bpy.ops.export_scene.gltf(filepath=str(model),export_format='GLB',use_selection=True,export_yup=True,export_cameras=False,export_lights=False)
s.render.filepath=str(P/'studio.png');bpy.ops.render.render(write_still=True)

