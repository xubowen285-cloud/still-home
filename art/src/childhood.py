"""Child's view of the same room, twelve autumns earlier. No production edits.

From the repository root in PowerShell
    & "$HOME/.cache/huijia-3d/env/Scripts/python.exe" -X utf8 art/src/childhood.py
    & "$HOME/.cache/huijia-3d/env/Scripts/python.exe" -X utf8 art/src/childhood.py --hd

The first command builds two low-resolution tests under art/qa/hall.
The second reloads art/models/grandma.glb, bakes the seated pose to
art/models/childhood.glb and renders that file after reimport. Outputs are
art/previews/childhood.png, memory_close.png and art/qa/hall/memory.json.
Requires a rigged source with thigh/shin/arm/forearm/hand.L and .R bones,
spine, chest, head and neck. The face mesh may be replaced independently.
"""
from pathlib import Path
import calendar,sys,json,math,random,hashlib,tempfile
import bpy
import numpy as np
from mathutils import Matrix,Vector,Quaternion
from PIL import Image,ImageFont,ImageDraw
import hall,house,stage

root=Path(__file__).resolve().parents[1]
qa=root/'qa'/'hall'
models=root/'models'
photos=root/'previews'
hi='--hd' in sys.argv
sc=stage.init()
sc.name='一九九六 · 北屋'
sc.cycles.device='CPU'
sc.render.threads=10
house.R.seed(518)
house.mainhouse()
house.finish()
hall.build()
V=Vector
photo=root/'textures'/'hall'/'autumn96.png'

def almanac():
    if photo.exists(): return
    w,h=2240,3200
    rng=np.random.default_rng(6706)
    pat=rng.standard_normal((h,w),dtype='f')*3.5
    im=Image.fromarray(np.stack([(b+pat).clip(0,255).astype('uint8') for b in (228,209,161)],axis=2))
    d=ImageDraw.Draw(im)
    ink=(161,48,21)
    def text(x,y,s,k,col=ink,font='simkai.ttf'):
        d.text((x,y),s,col,font=ImageFont.truetype('C:/Windows/Fonts/'+font,k),anchor='mm')
    for m in (45,64): d.rectangle((m,m,w-m,h-m),outline=ink,width=8)
    text(1120,222,'太 平 乡 供 销 社',241,font='SIMLI.TTF')
    d.rectangle((95,433,2145,1259),(179,196,179))
    d.ellipse((1464,491,1789,816),fill=(187,59,30))
    for j,c in enumerate([(125,152,112),(85,121,96),(70,97,84)]):
        pts=[(x,900+j*107+int(97*math.cos(x*.005+j)+38*math.sin(x*.013+j*4))) for x in range(95,2146,10)]
        d.polygon(pts+[(2145,1259),(95,1259)],c)
    for x in (350,520,1030):
        d.rectangle((x,1010,x+151,1132),(218,213,186))
        d.polygon([(x-34,1010),(x+17,943),(x+138,943),(x+184,1010)],(57,60,52))
        d.rectangle((x+39,1061,x+71,1132),(41,54,45))
    text(550,1435,'一九九六年',158)
    text(1604,1435,'11 月',234,font='simhei.ttf')
    d.rectangle((98,1630,2142,1779),ink)
    for i,s in enumerate('日一二三四五六'):text(241+293*i,1703,s,122,(225,214,181))
    for i,week in enumerate(calendar.Calendar(6).monthdayscalendar(1996,11)):
        for j,k in enumerate(week):
            if k:text(241+j*293,1911+i*207,str(k),149,ink if j in (0,6) else (43,45,36),'simhei.ttf')
    d.line((119,2881,2121,2881),ink,width=6)
    text(1120,3003,'五  谷  丰  登       ·       岁  岁  平  安',93)
    im.save(photo)


def to_memory():
    # Remove ritual objects. The everyday table, stool, chair and cup keep their 2008 positions.
    omit=('H_Framed','H_Portrait','H_Candlestick','H_Red_candle','H_Flame','H_Incense',
          'H_Tripod','H_Serving','H_Steamed','H_Tangerines','H_Paper_money','H_Wine',
          'H_Coffin','H_Trestles','H_Mourning','H_Oil_lamp','A07_')
    for obj in list(sc.objects):
        if obj.name.startswith(omit):bpy.data.objects.remove(obj,do_unlink=True)
    almanac()
    hall.M['calendar'].node_tree.nodes['Principled BSDF'].inputs['Base Color'].links[0].from_node.image=bpy.data.images.load(str(photo))
    m=hall.M['screen']
    bs=m.node_tree.nodes['Principled BSDF']
    for c in ('Base Color','Emission Color'):
        for l in list(bs.inputs[c].links):m.node_tree.links.remove(l)
    bs.inputs['Base Color'].default_value=(.018,.031,.04,1)
    bs.inputs['Emission Strength'].default_value=0
    cal=sc.objects['H_November_2008']
    cal.name=cal.data.name='H_November_1996'
    cal.rotation_euler.z=-math.pi/2
    cal.location=(3.562,3.184,2.247)
    # Grandmother's straw hat and the child's smaller one hang together.
    for n,(scale,x,z) in enumerate(((1,2.228,1.864),(.69,1.71,1.721))):
        t=hall.Part('Straw_hat_'+str(n))
        t.vase((0,0,0),[(.298,.018),(.302,.026),(.172,.119),(.061,.18),(.013,.182)],'bamboo',48,'Y')
        for j in range(24):
            a=math.tau*j/24
            t.wire([(r*math.cos(a),-h,r*math.sin(a)) for r,h in [(.299,.025),(.172,.119),(.062,.18)]],.0022,'pine',5)
        for r,h in [(.304,.021),(.293,.033),(.224,.087),(.147,.138),(.066,.181)]:
            t.wire([(r*math.cos(a),-h,r*math.sin(a)) for a in np.linspace(0,math.tau,43)],.0038,'walnut' if r>.298 else 'pine',5)
        t.wire([(-.06,-.012,.261),(.011,-.016,.394),(.1,-.019,.262)],.004,'linen')
        t.rod((.01,0,.394),(.01,-.038,.394),.005,'iron',8,.01)
        hat=t.output((0,0,0))
        hat.location=(x,4.772,z)
        hat.scale=(scale,scale,scale)
    # No metal repair on the chair leg at this time.
    import bmesh
    chair=sc.objects['H_Mended_bamboo_chair']
    bm=bmesh.new();bm.from_mesh(chair.data)
    broken=[f for f in bm.faces if chair.data.materials[f.material_index].name=='H_iron']
    if broken:bmesh.ops.delete(bm,geom=broken,context='FACES')
    bm.to_mesh(chair.data);bm.free()
    chair.name=chair.data.name='H_Bamboo_chair_1996'
    # Make a circular tabletop clock in a dark red enamel case.
    t=hall.Part('Enamel_wall_clock')
    z=2.18
    t.vase((.02,4.78,z),[(.216,0),(.231,.035),(.231,.068),(.219,.082),(.206,.085)],'berry',60,'Y')
    t.vase((.02,4.693,z),[(.204,0),(.203,.002)],'bone',60,'Y')
    for j in range(60):
        a=math.tau*j/60
        r=.15 if j%5==0 else .17
        t.rod((.02+r*math.sin(a),4.686,z+r*math.cos(a)),(.02+.184*math.sin(a),4.686,z+.184*math.cos(a)),.0056 if j%5==0 else .0018,'black',5)
    for j,r,w,m in [(16,.112,.008,'black'),(9,.147,.005,'black'),(39,.135,.002,'berry')]:
        a=j*math.tau/60
        t.rod((.02,4.681,z),(.02+r*math.sin(a),4.681,z+r*math.cos(a)),w,m,8,.002)
    t.vase((.02,4.68,z),[(.014,0),(.01,.01)],'bronze',12,'Y')
    t.output()
    # The family's bowls, chopsticks and chopping board.
    t=hall.Part('Lunch_table')
    rng=random.Random(29)
    for x,y in ((-.516,4.19),(.52,4.19),(.188,4.475)):
        t.vase((x,y,1.081),[(.036,0),(.039,.009),(.065,.029),(.089,.071),(.086,.073),(.071,.055),(.031,.018)],'china')
        t.wire([(x+.088*math.cos(a),y+.088*math.sin(a),1.152) for a in np.linspace(0,math.tau,29)],.0029,'blue')
        for s in (-1,1):
            t.rod((x-.108,y-.11+s*.009,1.084),(x+.108,y-.11+s*.009,1.084),.0035,'bamboo',6,.0025)
    t.box((-.251,4.522,1.096),(.385,.263,.029),'pine',.008,.06)
    t.vase((0,4.241,1.086),[(.09,0),(.136,.018),(.162,.062),(.158,.066),(.128,.026),(.095,.008)],'jade')
    for j in range(10):
        a=math.tau*j/10
        t.ball((.092*math.cos(a),4.241+.091*math.sin(a),1.154+(j%2)*.026),.038,'peel',.85)
    t.output()
    # A shallow bamboo sorting basket and freshly picked green beans.
    t=hall.Part('Bean_tray')
    x,y,z=2.51,2.132,.617
    t.box((x,y,z-.041),(.515,.405,.046),'pine',.009,-.049)
    for s in (-1,1):
        for a in (-1,1):
            t.rod((x+s*.211,y+a*.165,.18),(x+s*.187,y+a*.137,z-.06),.021,'walnut',8)
    t.vase((x,y,z-.018),[(.158,0),(.188,.035),(.198,.071),(.193,.073),(.148,.012)],'bamboo',40)
    for k in (0,1,2):
        r=.188+.005*k
        t.wire([(x+r*math.cos(a),y+r*math.sin(a),z+.028+.012*k) for a in np.linspace(0,math.tau,39)],.0034,'pine')
    for k in range(48):
        a=rng.uniform(0,math.tau);d=rng.uniform(0,.096)
        u,v=x+math.cos(a)*d,y+math.sin(a)*d
        a=rng.uniform(-.98,.98)
        t.wire([(u+j*.026*math.cos(a),v+j*.026*math.sin(a)+.008*math.cos(j),z+.007+.00122*k+.002*j) for j in range(-3,4)],.0043,'jade' if k%3 else 'bamboo')
    t.output()
    # The old staved rice bin, held together with two dark metal hoops.
    t=hall.Part('Rice_bin')
    x,y,z=3.097,4.256,.18
    t.vase((x,y,z),[(.252,0),(.264,.039),(.284,.42),(.283,.557),(.247,.568)],'walnut',28)
    for k in range(28):
        a=k*math.tau/28
        t.wire([(x+r*math.cos(a),y+r*math.sin(a),z+h) for r,h in ((.251,.005),(.264,.041),(.283,.421),(.283,.55))],.0036,'blackwood',5)
    for r,h in ((.269,.08),(.29,.469)):
        t.vase((x,y,z+h),[(r-.002,-.021),(r+.002,-.018),(r+.003,.018),(r-.001,.021)],'iron',28)
    t.vase((x,y,z+.561),[(.263,.001),(.291,.008),(.292,.031),(.28,.038)],'pine',28)
    for k in (-1,1):
        t.box((x,y+k*.061,z+.627),(.301,.025,.055),'walnut',.005)
    t.output((x,y,z))


def grandma():
    before=set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=str(models/'grandma.glb'),bone_heuristic='BLENDER',disable_bone_shape=True)
    for o in set(sc.objects)-before:
        if o.name.startswith('Icosphere'):
            bpy.data.objects.remove(o,do_unlink=True)
    a=next(o for o in sc.objects if o.type=='ARMATURE')
    def tilt(p,axis,deg):
        b=a.pose.bones[p]
        q=b.bone.matrix_local.to_quaternion()
        b.rotation_mode='QUATERNION'
        b.rotation_quaternion=q.inverted() @ Quaternion(axis,math.radians(deg)) @ q
    for s,side in [(1,'.L'),(-1,'.R')]:
        tilt('thigh'+side,(1,0,0),-96.4)
        tilt('shin'+side,(1,0,0),96.4)
        tilt('arm'+side,(1,-.18*s,0),-18 if s==1 else -14)
        tilt('forearm'+side,(1,-.19*s,-.23*s),-57 if s==1 else -79)
        tilt('hand'+side,(1,.035*s,0),20)
        for j in range(2,6):
            for k,angle in enumerate([14,22,8]):tilt(f'finger{j}-{k+1}'+side,(.12*(4-j),s,.15),angle)
    tilt('spine',(1,0,0),9)
    tilt('chest',(1,0,0),7)
    tilt('head',(1,0,0),-16)
    tilt('neck',(0,0,1),15)
    a.rotation_mode='XYZ'
    a.rotation_euler.z=-math.pi/2+.177
    a.location=(3.171,2.246,-.239)
    bpy.context.view_layer.update()
    dep=bpy.context.evaluated_depsgraph_get()
    floor=min((o.matrix_world@v.co).z for o in sc.objects if o.type=='MESH' and o.parent==a for v in o.evaluated_get(dep).data.vertices)
    a.location.z+=.181-floor
    bpy.context.view_layer.update()
    palm=a.matrix_world@a.pose.bones['hand.R'].tail
    index=a.matrix_world@a.pose.bones['finger2-3.R'].tail
    hold=palm.lerp(index,.72)
    pods=hall.Part('Picked_bean_pods')
    for k in (-1,0,1):
        pods.wire([hold+V((.006*k+.009*j,.005*k+.006*j,.019*j-.0013*k*j*j)) for j in range(-5,4)],.0038,'jade' if k else 'pine',6)
    pods.output(hold)
    print('Grandma root',a.location,'floor before correction',floor,flush=True)
    return a


def bake_actor(arm):
    dep=bpy.context.evaluated_depsgraph_get()
    mesh={}
    for o in [q for q in sc.objects if q.type=='MESH' and q.parent==arm]:
        mesh[o]=(o.matrix_world.copy(),bpy.data.meshes.new_from_object(o.evaluated_get(dep),preserve_all_data_layers=True,depsgraph=dep))
    for o,(mw,m) in mesh.items():
        o.modifiers.clear()
        o.parent=None;o.matrix_world=mw
        o.data=m
        o.vertex_groups.clear()
    bpy.data.objects.remove(arm,do_unlink=True)
    bpy.context.view_layer.update()


def setup_lights():
    sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.757,.819,1,1)
    sc.world.node_tree.nodes['Background'].inputs[1].default_value=.61
    l=stage.coll('Autumn sunlight')
    stage.light(l,'Window','AREA',(1.4,.42,1.83),(1,.706,.427),118,1.95,(3,2.26,1.17))
    stage.light(l,'Afternoon','SUN',(-2,-6,1.76),(1,.716,.415),6.48,.057,(0,0,0))
    stage.light(l,'Recess','AREA',(-1.09,.755,1.52),(1,.839,.645),98,1.49,(-.35,4.58,1.23))
    stage.light(l,'Ceiling','AREA',(1.94,2.94,2.673),(.735,.844,1),56,2.34,(2.817,2.25,.886))
    stage.light(l,'Door','AREA',(-1.,2.,1.774),(.61,.73,1),56,1.4,(3.02,2.24,1.12))
    stage.light(l,'Bulb','POINT',(.56,1.65,2.334),(1,.615,.334),19,.12)
    sc.view_settings.exposure=-.93


to_memory()
a=grandma()
bake_actor(a)
stage.log('memory assembled')
if hi:
    file=models/'childhood.glb'
    # Use the production tangent and tint pass, with a private export target.
    # The isolated process never writes the production homestead file.
    with tempfile.TemporaryDirectory(dir=qa,prefix='memory_') as scratch:
        original=stage.MODELS
        try:
            stage.MODELS=Path(scratch)
            stage.export()
            from tangent_frames import repair
            repair(stage.MODELS/'homestead.glb')
            (stage.MODELS/'homestead.glb').replace(file)
        finally:
            stage.MODELS=original
    # Render the actual re-imported model.
    sc=stage.init()
    sc.cycles.device='CPU';sc.render.threads=10
    bpy.ops.import_scene.gltf(filepath=str(file))
    assert not any(o.name.startswith(('H_Coffin','H_Mourning','H_Incense','H_Framed','H_Portrait')) for o in sc.objects)
    assert all(sc.objects.get(k) for k in ('H_Bamboo_chair_1996','H_November_1996','H_Offering_table','H_Bean_tray'))
    assert any(o.type=='MESH' and 'grandma' in o.name.lower() for o in sc.objects)
    (qa/'memory.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_grandma_sha256':hashlib.sha256((models/'grandma.glb').read_bytes()).hexdigest(),'nodes':len(sc.objects),'triangles':sum(len(p.vertices)-2 for o in sc.objects if o.type=='MESH' for p in o.data.polygons),'camera_height_above_floor':1.03,'rendered_from':'GLB reimport','pose':'Static seated, baked once from grandma.glb'},indent=2))
setup_lights()
shots={'childhood':((-.985,.907,1.21),(1.51,3.444,1.144),22),
       'memory_close':((.341,.96,1.21),(2.84,2.382,1.023),34)}
for key,(pos,target,lens) in shots.items():
    cam=stage.camera(key,pos,target,lens)
    stage.render(cam,(photos if hi else qa)/(key+'.png'),*((2256,1504,34) if hi else (864,576,6)))
