"""Build the CS-802 portable tape player in Blender. Dimensions here are mm."""
from pathlib import Path
import math,random
from math import pi,sin,cos
import bpy,bmesh
from mathutils import Vector,Matrix
P=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.unit_settings.system='METRIC';s.unit_settings.length_unit='CENTIMETERS'
img=bpy.data.images.load(str(P/'chunsheng.jpg'));img.pack()
materials=[]
for name,met,rough in [('Paint and print',.06,.48),('Brushed alloy',.72,.33),('Smoked plastic',.09,.28)]:
    m=bpy.data.materials.new(name);m.use_nodes=True;ns=m.node_tree.nodes;n=ns.new('ShaderNodeTexImage');n.image=img;n.location=(-410,320)
    bs=ns.get('Principled BSDF');bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=met;m.node_tree.links.new(n.outputs['Color'],bs.inputs['Base Color']);materials.append(m)
random.seed(82);groups={};parts={}
def part(name,at=(0,0,0),parent='Radio_CS802'):
    global group
    group=name;groups[name]=(Vector(at),parent);parts[name]=[[],[],[],[]]
part('Radio_CS802',parent=None);part('Housing')
RED,ABS,BLACK,ALU,IVORY,BRONZE,GREY,RUST,BRASS=range(9)
def shape(vs,fs,center,finish,bevel=0,rot=None,material=None,axis=None,segments=2):
    if material is None: material=1 if finish in (ALU,BRONZE,BRASS) else 0
    verts,faces,uv,ids=parts[group]
    if bevel:
        bm=bmesh.new();bv=[bm.verts.new(v) for v in vs]
        for f in fs:bm.faces.new([bv[k] for k in f])
        bm.normal_update();bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=segments,profile=.5,affect='EDGES',clamp_overlap=True)
        bm.verts.index_update();vs=[v.co.copy() for v in bm.verts];fs=[tuple(v.index for v in f.verts) for f in bm.faces];bm.free()
    origin=groups[group][0];base=len(verts);mx=rot if rot is not None else Matrix.Identity(3)
    verts.extend([tuple((mx@Vector(v)+Vector(center)-origin)*.001) for v in vs]);mins=[min(v[k] for v in vs) for k in range(3)];span=[max(v[k] for v in vs)-mins[k] for k in range(3)]
    if isinstance(finish,int):
        x=1042+(finish%3)*338;y=(finish//3)*338;u0=x+random.randrange(2,43);v0=y+random.randrange(2,43);u1=x+314;v1=y+314
    else:u0,v0,u1,v1=finish
    for f in fs:
        faces.append(tuple(base+k for k in f));ids.append(material)
        if axis:a,b=axis
        else:
            v=Vector(vs[f[0]]);normal=(Vector(vs[f[1]])-v).cross(Vector(vs[f[2]])-v);a,b=[(1,2),(0,2),(0,1)][max(range(3),key=lambda j:abs(normal[j]))]
        for k in f:
            u=(vs[k][a]-mins[a])/max(span[a],1e-6);v=(vs[k][b]-mins[b])/max(span[b],1e-6);uv.append(((u0+u*(u1-u0))/2048,1-(v1-v*(v1-v0))/2048))
def box(x,y,z,w,d,h,c,r=0,**kw):
    vs=[(i*w/2,j*d/2,k*h/2) for k in [-1,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    shape(vs,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],(x,y,z),c,r,**kw)
def cyl(x,y,z,r,h,c,ax='Y',n=24,bevel=0,**kw):
    profile=[(r,-h/2),(r,h/2)] if not bevel else [(r-bevel,-h/2),(r,-h/2+bevel),(r,h/2-bevel),(r-bevel,h/2)]
    vs=[(rr*cos(2*pi*i/n),rr*sin(2*pi*i/n),z0) for rr,z0 in profile for i in range(n)]
    fs=[list(reversed(range(n))),list(range(len(vs)-n,len(vs)))]+[(j+i,j+(i+1)%n,j+(i+1)%n+n,j+i+n) for j in range(0,len(vs)-n,n) for i in range(n)]
    mx={'X':Matrix.Rotation(pi/2,3,'Y'),'Y':Matrix.Rotation(pi/2,3,'X'),'Z':Matrix.Identity(3)}[ax]
    shape(vs,fs,(x,y,z),c,0,mx,**kw)
def band(x,y,z,outer,inner,depth,c,n=64):
    vs=[(r*cos(i*2*pi/n),j*depth/2,r*sin(i*2*pi/n)) for r,j in [(outer,-1),(outer,1),(inner,1),(inner,-1)] for i in range(n)];fs=[]
    for j in range(4):
        for i in range(n):
            a=j*n;b=(j+1)%4*n;k=(i+1)%n;fs.append((a+i,b+i,b+k,a+k))
    shape(vs,fs,(x,y,z),c)
def print_face(x,y,z,w,h,uv,ax='front',mat=0):
    vs=[(-w/2,0,-h/2),(w/2,0,-h/2),(w/2,0,h/2),(-w/2,0,h/2)]
    mx={'front':Matrix.Identity(3),'rear':Matrix.Rotation(pi,3,'Z'),'top':Matrix.Rotation(-pi/2,3,'X')}[ax]
    shape(vs,[(0,1,2,3)],(x,y,z),uv,rot=mx,axis=(0,2),material=mat)
def screw(x,y,z,r=2):
    cyl(x,y,z,r,.86,BRONZE,n=12);rot=Matrix.Rotation(random.uniform(-1.5,1.5),3,'Y');box(x,y-.45,z,r*1.52,.13,r*.29,BLACK,rot=rot)
# Shell, a recessed central seam, rubber feet and handle hinges.
box(0,20,93,313,49,174,ABS,6,segments=4);box(0,-5,93,314,5,174.2,BLACK,2)
box(0,-26,93,316,40,176,RED,6,segments=4);box(0,-46,93,301,3,162,BRONZE,1.4);box(0,-47.3,93,298,3,159,ABS,1.3)
for i in [-1,1]:
    for j in [-1,1]:box(123*i,27*j,3,32,20,6,BLACK,1.8)
    cyl(i*157,1,148,14,6,BLACK,'X',32,1);cyl(i*165,1,148,9,5,ALU,'X',32,.7);cyl(i*168,1,148,4,1,BRONZE,'X',16)
    for j in [22,164]:screw(144*i,-49.1,j,2.6)
part('Carry_Handle',(0,1,148))
for i in [-1,1]:
    box(161*i,1,186,6,21,92,ABS,2.5);box(164*i,1,193,1,12,68,ALU,.46)
box(0,1,230,328,23,10,ABS,4,segments=3);box(0,-10.45,230,317,.72,3,BRONZE,.24)
box(0,1,229,151,25,16,BLACK,4,segments=3)
for i in range(-8,9):box(i*8,1,221.4,2.4,18,2,ABS,.8,segments=1)
# Left speaker and applied metal badge.
part('Loudspeaker')
cyl(-76,-49.6,94,72,3,BLACK,n=80,bevel=.9);cyl(-76,-51.8,94,70,2,ALU,n=80,bevel=.75);cyl(-76,-53.1,94,68.6,2.9,ABS,n=80,bevel=1)
cyl(-76,-54.5,94,66,1,(2,2,1022,1022),n=96,axis=(0,1));band(-76,-55,94,67.5,65.5,1.4,BLACK,96)
band(-76,-55.2,94,64.8,64.15,.67,GREY,96)
box(-76,-56.3,44,65,3.2,18,BRASS,1.2);print_face(-76,-58,44,63,16.2,(1056,1356,1596,1508))
# Upper frequency dial, meter, moving needle and trim.
part('Receiver')
box(70,-49.9,144,144,4,45,BLACK,1.9);box(70,-52.2,144,141,2,42,ALU,.8);box(70,-53.4,144,138,2,39,BLACK,.7)
print_face(54,-54.48,149,103,25,(13,1036,1334,1333),mat=2);print_face(122,-54.48,149,30,25,(1367,1037,1774,1334),mat=2)
print_face(70,-54.5,130.4,110,9.8,(1054,1637,2025,1723));box(70,-54.66,135.5,133,.6,.8,BRONZE)
part('Tuning_Needle',(41,-54.9,149));box(41,-54.9,149,.94,.7,25,RUST);box(41,-55,161,3,.8,1.75,RUST)
# Recessed cassette transport and replaceable tape with independent reel axes.
part('Tape_Deck');box(70,-50.3,70,144,4,97,RED,1.5);box(70,-52.6,70,138,3.2,91,BLACK,1.45);box(70,-54.5,70,134,3.6,87,ALU,1.55)
box(70,-56.4,70,131,3.2,84,ABS,1.3);box(70,-58,74,115,2.4,70,BLACK,1.1)
print_face(70,-58.09,33.4,105,8.6,(1053,1529,2026,1608));box(70,-59.1,109,32,1.2,2.1,BRONZE,.53)
for x in [8,132]:
    for z in [45,100]:screw(x,-58.3,z,1.45)
part('Tape',(70,-60.5,74),'Tape_Deck');box(70,-60.7,74,102,4.2,64,ABS,1.4);box(70,-62.95,78.4,97,1,47,BLACK,.44)
print_face(70,-63.52,78.4,96,46,(8,1354,1027,1839));box(70,-63.2,49,74,1.9,11,GREY,.7)
for x in [24,116]:
    for z in [46,102]:screw(x,-63.3,z,1.65)
for x in [43,51,89,97]:cyl(x,-64.25,49,2.45,.5,BLACK,n=14)
for i in range(-3,4):box(70,-64.23,49+i*1.15,24,.31,.46,ABS)
box(70,-63.75,74,25,.4,9.5,BRONZE,.16);box(70,-64.05,74,23,.4,7.7,BLACK,.15);box(70,-64.3,74,11,.27,6.6,ALU)
for k,x in enumerate([48,92]):
    part('Reel_L' if k==0 else 'Reel_R',(x,-64,74),'Tape');cyl(x,-64,74,9.15,.82,GREY,n=32);cyl(x,-64.6,74,8.22,.58,IVORY,n=32);cyl(x,-64.99,74,6.27,.51,BLACK,n=32)
    for i in range(6):
        a=i*pi/3+k*.32;box(x+5.44*cos(a),-65.4,74+5.44*sin(a),2.5,.4,1.9,IVORY,rot=Matrix.Rotation(-a,3,'Y'))
    cyl(x,-65.32,74,2.95,.3,GREY,n=16);cyl(x,-65.56,74,1.68,.29,BLACK,n=12)
# Top controls, record light, switch tracks and telescoping aerial.
part('Controls');box(70,-22,181,137,35,3,BLACK,1.15)
for i,name in enumerate(['Record','Play','Rewind','FastForward','Stop','Pause']):
    x=15+i*22;part('Key_'+name,(x,-22,182));box(x,-22,185,20.5,30,8,RED if not i else ABS,1.45)
    box(x,-37,185,18,1,2,ALU,.37);print_face(x,-21,189.08,16,17,(1052+i*165,1755,1198+i*165,1900),'top')
part('Top_Panel');box(-75,-21,181,133,32,2,BRONZE,.9);box(-75,-21,182,130,29,1.5,ABS,.65)
for x in [-113,-67]:
    box(x,-22,183,36,4,1,BLACK,.4);box(x+4,-22,186,10,13,6,ALU,.7)
    for i in [-1,0,1]:box(x+4+2*i,-22,189,1,11,.44,GREY)
    for i in range(-5,6):box(x+3*i,-30,182.9,.6,.8+(i%5==0)*2,.32,IVORY)
cyl(-28,-22,183.2,6,2,BLACK,'Z');cyl(-28,-22,185,4,2,RUST,'Z',20,.67,material=2)
for x in [-126,125]:box(x,27,181,20,11,9,ABS,1.5)
cyl(-126,27,187,6,15,ALU,'X');cyl(0,27,187,3.5,239,ALU,'X');cyl(127,27,187,3,19,ALU,'X');cyl(137,27,187,5,6,BLACK,'X',24,.7)
for x in [106,111,116]:cyl(x,27,187,3.9,1,BRONZE,'X')
# Volume and tuning dials, ribbed side ventilation, rear battery cover and label.
for name,z,r in [('Volume',62,15),('Tune',108,20)]:
    part(name,(159,-20,z));cyl(159,-20,z,r+1,3,BRONZE,'X',36,.6);cyl(164,-20,z,r,9,ABS,'X',40,.65)
    for i in range(32):
        a=2*pi*i/32;box(164,-20+r*cos(a),z+r*sin(a),7,1.15,1.16,BLACK,rot=Matrix.Rotation(a,3,'X'))
    cyl(169,-20,z,r-3,1.3,ALU,'X',32,.48);cyl(169.75,-20,z,r-5,.8,GREY,'X',32);box(170.2,-20,z+r-6,.35,1.8,7,IVORY)
part('Rear_Panel');box(0,44.8,47,182,2,64,BLACK,.9);box(0,46,47,178,1.5,60,ABS,.66);box(0,46.9,70,27,.6,8,BLACK)
print_face(0,44.65,112,127,24,(14,1865,1016,2034),'rear')
for side in [-1,1]:
    for i in range(15):box(112*side,44.65,93+i*4,51,1.5,1.75,BLACK)
    for i in range(16):box(156.6*side,22,35+i*5,1.5,29,2.1,BLACK)
    for z in [24,159]:cyl(138*side,44.8,z,4,.95,BLACK,n=16);cyl(138*side,45.4,z,2.1,.65,GREY,n=12)
for i in range(32):box(-77+i*5,44.65,146,2,1.6,21,BLACK)
# Preserve moving parts as independent named mesh nodes, using shared image data.
objects={}
for name,(at,parent) in groups.items():
    v,f,uv,ids=parts[name];mesh=None
    if v:
        mesh=bpy.data.meshes.new(name);mesh.from_pydata(v,[],f);mesh.update();layer=mesh.uv_layers.new(name='UVMap');layer.data.foreach_set('uv',[n for pair in uv for n in pair]);used=sorted(set(ids))
        for k in used:mesh.materials.append(materials[k])
        for poly,mid in zip(mesh.polygons,ids):poly.material_index=used.index(mid)
        assert not mesh.validate(),name
    o=bpy.data.objects.new(name,mesh);s.collection.objects.link(o);objects[name]=o
    if parent:o.parent=objects[parent];o.location=(at-groups[parent][0])*.001
    else:o.empty_display_size=.03
    o.select_set(True)
bpy.context.view_layer.objects.active=objects['Housing'];bpy.context.view_layer.update()
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type=='VIEW_3D':
            sp=a.spaces.active;sp.clip_start=.0005;sp.region_3d.view_distance=.53;sp.region_3d.view_location=(0,0,.117);sp.region_3d.view_rotation=Vector((-.37,1,-.32)).to_track_quat('-Z','Y');sp.shading.color_type='TEXTURE';sp.overlay.show_overlays=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'chunsheng.blend'))
bpy.ops.export_scene.gltf(filepath=str(P.parents[1]/'models'/'chunsheng_radio.glb'),export_format='GLB',export_yup=True,export_image_format='AUTO')
print('TOTAL TRIANGLES',sum(len(p.vertices)-2 for o in s.objects if o.type=='MESH' for p in o.data.polygons))
