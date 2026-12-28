from pathlib import Path
import bpy,sys,os,math
from mathutils import Vector as V
P=Path(__file__).resolve().parent;sys.path[:0]=[str(P),str(P.parent)]
if '--prepare' in sys.argv:
    import hall
    bpy.ops.wm.read_factory_settings(use_empty=True);hall.palette();hall.collection=bpy.data.collections.new('H_Hall');bpy.context.scene.collection.children.link(hall.collection);hall.cupboard()
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(os.environ['TEMP'])/'cs802_cabinet.blend'));sys.exit(0)
from place import place
bpy.ops.wm.open_mainfile(filepath=str(Path(os.environ['TEMP'])/'cs802_cabinet.blend'))
s=bpy.context.scene;roots=place();target=V((-2.951,4.383,1.153))
for root in roots:
    vs=[o.matrix_world@v.co for o in [root]+list(root.children_recursive) if o.type=='MESH' for v in o.data.vertices]
    print(root.name,[(round(min(v[k] for v in vs),6),round(max(v[k] for v in vs),6)) for k in range(3)])
# Weathered plaster in the background. Preview scenery only.
bpy.ops.mesh.primitive_cube_add(size=1,location=(-2.75,4.849,1.65));wall=bpy.context.object;wall.dimensions=(2.7,.070,3.3);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
m=bpy.data.materials.new('Plaster');m.use_nodes=True;wall.data.materials.append(m);n=m.node_tree.nodes;links=m.node_tree.links;bs=n.get('Principled BSDF');noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=15;noise.inputs['Detail'].default_value=7;ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=(.018,.028,.021,1);ramp.color_ramp.elements[1].color=(.22,.242,.192,1);links.new(noise.outputs['Fac'],ramp.inputs[0]);links.new(ramp.outputs[0],bs.inputs[0]);bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.55;bump.inputs['Distance'].default_value=.012;links.new(noise.outputs['Fac'],bump.inputs['Height']);links.new(bump.outputs['Normal'],bs.inputs['Normal'])
s.world=bpy.data.worlds.new('Night');s.world.color=(.075,.084,.096)
def aim(o,pt=target):o.rotation_euler=(pt-o.location).to_track_quat('-Z','Y').to_euler()
def light(at,power,w,color):
    bpy.ops.object.light_add(type='AREA',location=target+V(at));l=bpy.context.object;l.data.shape='DISK';l.data.size=w;l.data.energy=power;l.data.color=color;aim(l)
light((-.37,-.26,.39),5.3,.23,(1,.65,.36));light((.25,-.48,.24),1.7,.4,(.57,.78,1));light((.08,.26,.41),6,.22,(.53,.79,1))
bpy.ops.object.camera_add(location=target+V((.244,-.811,.247)));cam=bpy.context.object;aim(cam);s.camera=cam;cam.data.clip_start=.002;cam.data.lens=51;cam.data.dof.use_dof=True;cam.data.dof.focus_distance=(cam.location-target).length-.05;cam.data.dof.aperture_fstop=10
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.max_bounces=4;s.cycles.use_denoising=True;s.render.resolution_x=1600;s.render.resolution_y=1000;s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG';s.render.filepath=str(P.parents[1]/'previews'/'radio.png');s.view_settings.look='AgX - Medium High Contrast'
try:
    prefs=bpy.context.preferences.addons['cycles'].preferences;prefs.compute_device_type='OPTIX';prefs.refresh_devices();gpu=[d for d in prefs.devices if d.type=='OPTIX']
    if gpu:
        for d in prefs.devices:d.use=d.type=='OPTIX'
        s.cycles.device='GPU'
except Exception as e:print(e)
# A silent mechanical test in the presentation file only.
s.render.fps=24;s.frame_start=1;s.frame_end=120
key=s.objects['Key_Play'];z=key.location.z
for f,delta in [(1,0),(8,0),(12,-.004),(108,-.004),(112,0),(120,0)]:
    key.location.z=z+delta;key.keyframe_insert('location',index=2,frame=f)
for name,turns in [('Reel_L',2),('Reel_R',3)]:
    reel=s.objects[name]
    for f in range(12,109,2):
        reel.rotation_euler.y=math.tau*turns*(f-12)/96;reel.keyframe_insert('rotation_euler',index=1,frame=f)
s.frame_set(1)
for ob in s.objects:ob.select_set(False)
bpy.context.view_layer.objects.active=roots[0]
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type=='VIEW_3D':
            sp=a.spaces.active;sp.clip_start=.0005;sp.region_3d.view_distance=.73;sp.region_3d.view_location=target;sp.region_3d.view_rotation=cam.rotation_euler.to_quaternion();sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=10;sp.shading.color_type='TEXTURE';sp.overlay.show_overlays=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all();s.render.filepath='//render/cabinet_';bpy.ops.wm.save_as_mainfile(filepath=str(P.parents[1]/'previews'/'radio_table.blend'),compress=True)
s.render.filepath=str(P.parents[1]/'previews'/'radio.png');bpy.ops.render.render(write_still=True)
