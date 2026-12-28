"""Cycles CPU context views using the game's real homestead (read only)."""
from pathlib import Path
import bpy,math,sys
from mathutils import Vector
here=Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=5;s.cycles.use_denoising=True;s.cycles.max_bounces=3
s.render.threads_mode='FIXED';s.render.threads=6;s.render.resolution_percentage=100;s.render.resolution_x=900;s.render.resolution_y=650;s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=94
s.world=bpy.data.worlds.new('Cloud');s.world.color=(.42,.50,.62)
bpy.ops.import_scene.gltf(filepath=str(here.parents[2]/'game/assets/homestead.glb'))
for o in list(s.objects):
    if o.name.startswith(('E0','D03_','A10_','B04_')):o.hide_render=True
bpy.ops.import_scene.gltf(filepath=str(here/'src/cover_023.glb'))
def xyz(v):return Vector((v[0],-v[2],v[1]))
def point(o,to):o.rotation_euler=(xyz(to)-o.location).to_track_quat('-Z','Y').to_euler()
def light(pos,target,w,size,tint):
    bpy.ops.object.light_add(type='AREA',location=xyz(pos));o=bpy.context.object;o.data.energy=w;o.data.shape='DISK';o.data.size=size;o.data.color=tint;point(o,target)
light((-.7,2.72,-2.18),(1.7,1.04,-.8),91,1.45,(1,.77,.51))
light((3.43,2.1,-.6),(1.72,1.3,-.91),38,1.05,(.61,.75,1))
light((.1,4.1,7.02),(-2.22,.78,6.02),245,2.65,(1,.81,.61))
light((1.16,2.37,-.36),(1.83,.45,-1.29),17,.46,(1,.78,.54))
bpy.ops.object.camera_add();cam=bpy.context.object;s.camera=cam;cam.data.clip_start=.022
frames=[('hall',(0.,1.65,-1.82),(1.63,1.29,-.81),18),('yard',(-.38,1.42,6.8),(-2.61,.66,6.06),26),('inside',(2.2,1.21,-.47),(1.5,1.28,-1.3),18),('crouch',(-3.04,.805,6.84),(-2.35,.75,6.28),15),('patch',(.95,1.01,-1.36),(1.63,.82,-1.03),31),('grain',(-1.25,.69,6.39),(-2.1,.61,6.1),28)]
for name,pos,target,lens in frames:
    if len(sys.argv)>1 and name not in sys.argv[1:]:continue
    cam.location=xyz(pos);point(cam,target);cam.data.lens=lens;s.render.filepath=str(here/'qa'/f'{name}.jpg');bpy.ops.render.render(write_still=True)
