"""Build, light, export and photograph the homestead. Run with bpy 4.5."""
import sys,time,os,json,math,argparse,traceback
from pathlib import Path
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
import bpy
from mathutils import Vector as V
import house
ROOT=HERE.parent
MODELS=ROOT/'models'
TEX=ROOT/'textures'
QA=ROOT/'qa'
PRE=ROOT/'previews'
def log(*a):print(*a,flush=True)
def init():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.name='回老家 · 庄院'
    s.unit_settings.system='METRIC'
    s.unit_settings.scale_length=1
    s.render.engine='CYCLES'
    s.render.use_persistent_data=True
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGB'
    s.render.image_settings.compression=25
    s.render.resolution_percentage=100
    s.view_settings.view_transform='AgX'
    s.view_settings.look='AgX - Medium High Contrast'
    s.cycles.use_denoising=True
    s.cycles.max_bounces=5
    s.cycles.diffuse_bounces=3
    s.cycles.glossy_bounces=2
    s.cycles.sample_clamp_indirect=5
    s.cycles.transparent_max_bounces=5
    s.cycles.use_adaptive_sampling=True
    s.cycles.adaptive_threshold=.059
    s.render.threads_mode='FIXED'
    s.render.threads=12
    s.world=bpy.data.worlds.new('Sky')
    s.world.use_nodes=True
    s.render.fps=24
    gpu()
    return s
def gpu():
    if '--cpu' in sys.argv:
        bpy.context.scene.cycles.device='CPU'
        return
    try:
        p=bpy.context.preferences.addons['cycles'].preferences
        p.compute_device_type='OPTIX'
        p.refresh_devices()
        if any(d.type=='OPTIX' for d in p.devices):
            for d in p.devices:d.use=d.type=='OPTIX'
            bpy.context.scene.cycles.device='GPU'
    except Exception as e:log('GPU fallback',e)
def coll(name):
    c=bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(c)
    return c
def into(o,c):
    for src in list(o.users_collection):src.objects.unlink(o)
    c.objects.link(o)
def landscape():
    import hall,farm
    house.build()
    log('Architecture and village ready')
    cats={k:coll(t) for k,t in zip('ABCDE',['01 · 堂屋建筑','02 · 灶房建筑','03 · 围墙院门','04 · 院落草木','05 · 村道田地'])}
    for o in list(bpy.context.scene.objects):
        if o.name[0] in cats:into(o,cats[o.name[0]])
    hall.build()
    log('Interior ready')
    if hasattr(farm,'build'):farm.build()
    else:
        for name in ['stove','kitchen','well','corn','firewood']:
            if hasattr(farm,name):getattr(farm,name)()
    log('Kitchen ready')
    groups={t:coll(t) for t in ['06 · 农具灶具','07 · 起居家具','08 · 守夜陈设']}
    for o in list(bpy.context.scene.objects):
        if o.name.startswith('F_'):into(o,groups['06 · 农具灶具'])
        elif o.name.startswith('H_'):
            into(o,groups['07 · 起居家具'] if any(x in o.name for x in ('CRT','Television','Crochet','Bamboo','bamboo','Stool','Sideboard','Thermos','Tea','November','Radio','Socket')) else groups['08 · 守夜陈设'])
    g=coll('09 · 庭院道具')
    for o in list(bpy.context.scene.objects):
        if o.name.startswith('P0') or o.name.startswith('P1'):into(o,g)
    bpy.context.view_layer.update()
def export():
    bpy.ops.object.select_all(action='DESELECT')
    triangulated=[]
    for o in bpy.context.scene.objects:
        if (o.type=='MESH' or o.name=='Radio_CS802') and not o.name.startswith('COL_') and o.visible_get():
            o.select_set(True)
            if o.type=='MESH':
                mod=o.modifiers.new('Triangulate for MikkTSpace','TRIANGULATE')
                mod.min_vertices=5
                triangulated.append((o,mod))
    bpy.ops.export_scene.gltf(filepath=str(MODELS/'homestead.glb'),export_format='GLB',
        use_selection=True,export_apply=True,export_tangents=True,export_animations=False,export_cameras=False,export_lights=False,export_extras=True)
    for ob,mod in triangulated:ob.modifiers.remove(mod)
    # Multiply-node tints are not reliably carried over by Blender's exporter.
    import struct
    path=MODELS/'homestead.glb'
    raw=path.read_bytes()
    end=20+struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:end])
    count=0
    for m in doc['materials']:
        p=m.get('pbrMetallicRoughness',{})
        if m['name'].startswith('Y_') and 'baseColorTexture' in p:
            k=m['name'][2:]
            if k in house.rgb:
                p['baseColorFactor']=[min(1.,c*3.5) for c in house.linear(house.rgb[k])]+[1.]
                count+=1
    body=json.dumps(doc,ensure_ascii=False,separators=(',',':')).encode()
    body+=b' '*(-len(body)%4)
    with path.open('wb') as f:
        f.write(struct.pack('<4sIII4s',b'glTF',2,len(raw)-end+20+len(body),len(body),b'JSON'))
        f.write(body);f.write(memoryview(raw)[end:])
    import tangent_frames
    tangent_frames.repair(path)
    log('scene exported',count,'tints')
def characters():
    cs=[]
    for name,pos,az in [('grandma',(.082,1.463,.18),-1.73),('hero',(-1.412,2.385,.18),-1.42)]:
        if not (MODELS/(name+'.glb')).exists():continue
        c=coll('Cast_'+name)
        before=set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(MODELS/(name+'.glb')),bone_heuristic='BLENDER',disable_bone_shape=True)
        objects=set(bpy.context.scene.objects)-before
        par=bpy.data.objects.new('Position_'+name,None);c.objects.link(par)
        for ob in objects:
            if ob.name.startswith('Icosphere'):continue
            into(ob,c)
            if not ob.parent:ob.parent=par
        par.location=pos;par.rotation_euler.z=az
        cs.append(c)
    bpy.context.view_layer.update()
    return cs
def light(c,n,t,p,color,E,size=.15,aim=None):
    d=bpy.data.lights.new(n,t)
    d.color=color;d.energy=E
    if t=='AREA':d.shape='DISK';d.size=size
    elif t=='SUN':d.angle=size
    else:d.shadow_soft_size=size
    o=bpy.data.objects.new(n,d);c.objects.link(o);o.location=p
    if aim:o.rotation_euler=(V(aim)-V(p)).to_track_quat('-Z','Y').to_euler()
    return o
worlds={'day':((.78,.87,1),.85),'dusk':((.43,.53,.76),.41),'night':((.14,.28,.54),.21)}
def lighting():
    for phase in worlds:
        c=coll('Light_'+phase)
        night=phase=='night';day=phase=='day'
        def l(n,t,p,col,E,sz=.15,aim=None):return light(c,phase+'_'+n,t,p,col,E,sz,aim)
        if night:
            l('Moon','SUN',(5,-4,7),(.37,.57,1),.53,.12,(0,0,0))
            l('Lane','POINT',(-3.84,-9.57,4.31),(1,.56,.238),109,.22)
        elif day:l('Sun','SUN',(5,-6,8),(1,.89,.756),3.14,.089,(0,0,0))
        else:l('Sunset','SUN',(-7,-6,3.71),(1,.502,.23),3.05,.116,(0,0,0))
        l('Courtyard','AREA',(0,-4.62,4.82),(.57,.71,1),75 if night else 226,4.07,(0,0,1.25))
        l('GateLight','AREA',(-1.3,-5.62,2.604),(.46,.661,1) if night else (1,.73,.47),36 if night else 48,2.6,(0,-8,1.32))
        l('PumpFill','AREA',(2.36,-4.72,2.87),(.43,.63,1) if night else (1,.76,.51),19 if night else 35,2,(3,-2.74,.922))
        l('Lantern','AREA',(-1.33,-10.546,3.71),(1,.611,.267),140 if not day else 78,1.88,(0,-8.2,1.254))
        l('Porch','POINT',(0,-.644,2.41),(1,.53,.183),48 if night else 26,.129)
        l('BareBulb','POINT',(.56,1.65,2.338),(1,.598,.31),10 if night else 68,.14)
        l('WindowFill','AREA',(-.49,.21,1.61),(.53,.73,1),12 if night else 63,1.68,(0,3,1.35))
        l('ColdCRT','AREA',(-2.87,2.2,1.26),(.35,.67,1),22 if night else 4,.48,(0,2.12,1.5))
        for j in [-1,1]:l('Candles'+str(j),'POINT',(.59*j,4.172,1.64),(1,.367,.087),8.6,.065)
        l('OilLamp','POINT',(.32,3.988,1.253),(1,.45,.12),3.7,.044)
        l('Stove','POINT',(-3.46,-2.79,2.131),(1,.548,.249),24 if night else 81,.31)
        l('KitchenDoor','AREA',(-2.179,-3.21,1.431),(.53,.68,1),4 if night else 26,1.11,(-4.2,-3.16,1.06))
        l('StoveFire','POINT',(-3.73,-2.93,.445),(1,.192,.026),5,.084)
def switch(phase):
    s=bpy.context.scene
    for p in worlds:
        c=bpy.data.collections['Light_'+p]
        c.hide_render=c.hide_viewport=p!=phase
    color,strength=worlds[phase]
    bg=next(n for n in s.world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value=(*color,1)
    bg.inputs[1].default_value=strength
    s.view_settings.exposure={'day':.25,'dusk':.28,'night':.30}[phase]
def camera(name,pos,aim,lens):
    c=bpy.data.collections.get('Views') or coll('Views')
    d=bpy.data.cameras.new(name);o=bpy.data.objects.new(name,d);c.objects.link(o)
    o.location=pos;o.rotation_euler=(V(aim)-V(pos)).to_track_quat('-Z','Y').to_euler()
    d.lens=lens;d.clip_start=.025;d.clip_end=190
    return o
shots={
 '01_lane':('day',(-3.91,-12.11,1.73),(.03,-7.5,1.65),26),
 '02_gate':('dusk',(1.964,-12.55,1.61),(-.55,-8,1.63),25),
 '03_home':('day',(.32,-7.625,1.646),(.042,.07,1.735),23),
 '04_dusk':('dusk',(-1.35,-7.316,1.456),(.73,-.08,1.812),22),
 '05_court':('night',(.75,-7.719,1.568),(-.13,.08,1.54),22),
 '06_kitchen':('day',(.59,-4.928,1.571),(-2.91,-3.16,1.347),25),
 '07_well':('dusk',(1.784,-4.655,1.18),(3.12,-2.78,.654),33),
 '08_stove':('day',(-2.425,-4.493,1.51),(-4.16,-2.182,.978),27),
 '09_kettles':('night',(-1.386,-3.225,1.542),(-4.35,-2.65,1.23),29),
 '10_porch':('dusk',(1.976,-3.017,1.544),(-.25,-.03,1.398),26),
 '11_altar':('night',(0,.531,1.571),(0,4.42,1.552),25),
 '12_memorial':('night',(-.721,2.702,1.435),(.07,4.42,1.499),46),
 '13_room':('day',(-1.944,.41,1.625),(.685,3.741,1.371),22),
 '14_coffin':('night',(.32,1.925,1.427),(2.04,4.01,1.014),30),
 '15_tv':('night',(-1.74,1.915,1.415),(-2.945,2.205,1.226),43),
 '16_bamboo':('dusk',(.308,2.532,1.313),(3.196,2.086,.896),32),
 '17_reverse':('night',(.257,3.155,1.577),(.018,-1.62,1.371),22),
 '18_door':('night',(-.249,-4.85,1.455),(.23,-8.08,1.212),36),
 '19_garden':('day',(1.187,-6.167,1.27),(4.675,-4.312,.926),25),
 '20_village':('dusk',(4.8,-11.325,9.631),(-.453,-2.17,1.305),26),
 '21_house':('night',(.16,-1.811,1.629),(-.042,2.432,1.523),26),
 '22_firewood':('day',(-.34,-7.181,1.452),(-3.351,-5.66,.829),32),
 '23_table':('dusk',(-1.55,2.81,1.361),(-2.301,4.37,1.093),43),
 '24_corn':('day',(2.795,-5.035,1.491),(4.8,-3.931,1.419),43),
 '25_bicycle':('day',(-2.47,-5.834,1.325),(-2.811,-7.56,.62),25),
 '26_basin':('night',(1.293,-1.1,1.58),(3.29,-2.99,.831),35),
 '27_detail':('day',(1.273,-2.882,1.374),(2.28,-.615,.517),41),
 '28_garden':('dusk',(-.756,-2.519,1.654),(2.515,-7.29,1.27),22),
 '29_fields':('day',(8.238,-10.409,1.557),(5.816,-5.872,1.338),26),
 '30_grandma':('day',(-1.441,-3.49,1.521),(-3.152,-3.433,1.273),46),
 '31_threshold':('night',(-.484,-3.594,1.405),(-.037,.187,1.235),34),
 '32_return':('night',(-.75,1.387,1.762),(-2.45,2.378,1.389),28),
 '33_kitchen_eyes':('night',(-2.271,-3.223,1.527),(-2.999,-2.253,1.492),76),
 '34_grandma_lamp':('night',(-1.69,-3.575,1.51),(-3.025,-2.27,1.35),45),
}
appearances={
    '30_grandma':{'grandma':((-3.108,-3.312,.08),.88)},
    '31_threshold':{'grandma':((.046,.328,.18),-.08)},
    '32_return':{'hero':((-1.412,2.385,.18),-1.42)},
    '33_kitchen_eyes':{'grandma':((-3.12,-2.135,.081),.78)},
    '34_grandma_lamp':{'grandma':((-3.12,-2.135,.081),.78)}}
def contrast():
    for key,level in [('BareBulb',5.1),('WindowFill',6.2),('Candles-1',7.9),('Candles1',7.9),('ColdCRT',16),('Stove',15),('KitchenDoor',2.1),('Porch',31)]:
        bpy.data.objects['night_'+key].data.energy=level
    lamp=bpy.data.objects['night_Stove']
    lamp.location=(-3.786,-2.549,2.003)
    lamp.data.shadow_soft_size=.19
    lamp.data.color=(1,.432,.147)
    rim=bpy.data.objects['night_KitchenDoor']
    rim.location=(-2.17,-2.453,1.579)
    rim.rotation_euler=(V((-3.1,-2.2,1.37))-rim.location).to_track_quat('-Z','Y').to_euler()
    rim.data.size=.784
    rim.data.color=(.32,.54,.98)
    for name in ['33_kitchen_eyes','34_grandma_lamp']:
        o=bpy.data.objects[name]
        o.data.dof.use_dof=True
        o.data.dof.focus_distance=(o.location-V((-2.972,-2.281,1.508))).length
        o.data.dof.aperture_fstop=6.5
def arrange_cast(name):
    for tag in ('hero','grandma'):
        c=bpy.data.collections.get('Cast_'+tag)
        if not c:continue
        pose=appearances.get(name,{}).get(tag)
        c.hide_viewport=c.hide_render=not pose
        if pose:
            par=bpy.data.objects['Position_'+tag]
            par.location=pose[0];par.rotation_euler.z=pose[1]
def embedded_presets():
    import inspect
    text=bpy.data.texts.new('切换镜头与布光.py')
    text.write('# 修改编号后在文本编辑器按 Alt + P，再按 F12。01 到 34 均可。\nnumber = 4\nimport bpy\n'
        +'worlds='+repr(worlds)+'\nappearances='+repr(appearances)+'\nshots='+repr(shots)+'\n'
        +inspect.getsource(switch)+'\n'+inspect.getsource(arrange_cast)+'\n'
        +'name=list(shots)[number-1]\nswitch(shots[name][0])\narrange_cast(name)\n'
        +'bpy.context.scene.camera=bpy.data.objects[name]\nbpy.context.view_layer.update()\n')
    for area in [a for screen in bpy.data.screens for a in screen.areas if a.type=='TEXT_EDITOR']:
        area.spaces.active.text=text
def catalogue():
    for name,(phase,pos,aim,lens) in shots.items():camera(name,pos,aim,lens)
def render(o,path,w,h,samples):
    s=bpy.context.scene;s.camera=o
    s.render.resolution_x=w;s.render.resolution_y=h;s.cycles.samples=samples
    s.render.filepath=str(path)
    t=time.time()
    bpy.ops.render.render(write_still=True)
    log('SHOT',path.name,'%.1fs'%(time.time()-t))
def shootTV(cast,hd):
    assert len(cast)==2
    for c in cast:c.hide_render=c.hide_viewport=False
    switch('night')
    s=bpy.context.scene
    s.view_settings.exposure=-.28
    o=camera('CRT_LiveFeed',(-2.879,2.197,1.48),(-.021,2.145,1.55),29)
    render(o,TEX/'tv.png' if hd else QA/'tv_test.png',*((2736,2052,28) if hd else (840,630,6)))
    for c in cast:c.hide_render=c.hide_viewport=True
    if hd:
        m=bpy.data.materials['H_screen']
        nt=m.node_tree
        b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
        im=b.inputs['Base Color'].links[0].from_node if b.inputs['Base Color'].is_linked else nt.nodes.new('ShaderNodeTexImage')
        im.image=bpy.data.images.load(str(TEX/'tv.png'),check_existing=True)
        im.image.reload();im.image.name='H_tv.png'
        for ch in ('Base Color','Emission Color'):nt.links.new(im.outputs[0],b.inputs[ch])
        b.inputs['Emission Strength'].default_value=1.03
def coverage(names,preview=False):
    t=QA/'draft' if preview else PRE/'scene'
    t.mkdir(exist_ok=True,parents=True)
    for name in names:
        switch(shots[name][0])
        arrange_cast(name)
        render(bpy.data.objects[name],t/(name+'.png'),*((800,450,5) if preview else (1920,1080,18)))
def run(args):
    if args.load:
        bpy.ops.wm.open_mainfile(filepath=str(MODELS/'home.blend'))
        gpu()
    else:
        s=init()
        landscape()
        cast=characters()
        lighting();catalogue()
        for c in cast:c.hide_render=c.hide_viewport=True
        if args.tv:shootTV(cast,args.hd)
        contrast()
        if args.export:export()
        import collisions
        collisions.build()
        switch('dusk')
        s.camera=bpy.data.objects['04_dusk']
        if args.save:
            embedded_presets()
            bpy.ops.file.pack_all()
            bpy.context.preferences.filepaths.save_version=0
            s.render.resolution_x,s.render.resolution_y,s.cycles.samples=1920,1080,32
            for area in bpy.context.screen.areas:
                if area.type=='VIEW_3D':
                    area.spaces.active.region_3d.view_perspective='CAMERA'
                    area.spaces.active.shading.color_type='TEXTURE'
                    area.spaces.active.overlay.show_overlays=False
            bpy.ops.wm.save_as_mainfile(filepath=str(MODELS/'home.blend'),compress=True)
    if args.views:
        chosen=[k for k in shots if args.views=='all' or k[:2] in args.views.split(',')]
        coverage(chosen,not args.hd)
if __name__=='__main__':
    a=argparse.ArgumentParser()
    for arg in ('export','save','load','hd','tv','cpu'):a.add_argument('--'+arg,action='store_true')
    a.add_argument('--views',default='')
    run(a.parse_args())
