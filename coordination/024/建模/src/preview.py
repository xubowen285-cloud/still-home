"""Check imported GLB under cpu lighting and neighbouring buildings to scale."""
from pathlib import Path
import bpy,math,json,sys
from mathutils import Vector
here=Path(__file__).resolve().parent.parent
project=here.parents[2];old=project/'coordination/023/建模/外围立面'
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=5;s.cycles.use_denoising=True;s.cycles.max_bounces=2
s.render.threads_mode='FIXED';s.render.threads=5;s.render.resolution_percentage=100;s.render.resolution_x=1030;s.render.resolution_y=658;s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=94
s.world=bpy.data.worlds.new('Evening');s.world.color=(.47,.545,.681)
def xyz(v):return Vector((v[0],-v[2],v[1]))
def obj(at,size,col):
    bpy.ops.mesh.primitive_cube_add(size=1,location=xyz(at));o=bpy.context.object;o.scale=(size[0],size[2],size[1]);mat=bpy.data.materials.new('sample');mat.diffuse_color=(*col,1);o.data.materials.append(mat)
obj((0,-.1375,28.5),(120,.2,96),(.151,.124,.092))
for z in [30.5,48.5]:obj((0,-.052,z),(84,.067,2.94),(.214,.167,.115))
for x in [-42,42]:obj((x,1,28.5),(.27,2.15,67),(.106,.108,.099))
for x,z,w,h,*_ in json.loads((old/'coordinates.json').read_text(encoding='utf8')):obj((x,h/2,z),(w,h,5.4),(.175,.139,.097))
bpy.ops.import_scene.gltf(filepath=str(old/'houses.glb'))
bpy.ops.import_scene.gltf(filepath=str(here/'src/courts.glb'))
bpy.ops.object.light_add(type='SUN',location=(0,0,20));sun=bpy.context.object;sun.data.energy=2.24;sun.data.color=(1,.852,.691);sun.data.angle=.18
bpy.ops.object.camera_add();cam=bpy.context.object;s.camera=cam;cam.data.clip_start=.021
frames=[('west30',(-35.26,1.62,29.73),(-41.62,1.14,30.23),20),('east30',(35.18,1.61,31.07),(41.46,1.16,30.43),20),('west48',(-35.65,1.62,48.71),(-41.62,1.04,48.53),18),('east48',(35.65,1.61,48.3),(41.62,1.04,48.16),18),('westgarden',(-12.67,1.58,21.74),(-15.76,.95,18.25),28),('eastgarden',(13.42,1.61,50.27),(16.3,1.02,53.59),25),('shed',(-37.92,1.5,28.78),(-41.15,.99,26.94),31),('linen',(-38.28,1.52,46.28),(-41.22,1.15,44.81),33),('tools',(38.91,1.31,26.83),(41.48,.9,27.33),33),('bed',(38.74,1.24,51.02),(40.84,.71,52.38),24)]
for name,pos,target,focal in frames:
    if len(sys.argv)>1 and name not in sys.argv[1:]:continue
    sun.rotation_euler=(.62,.8*(-1 if pos[0]>0 else 1),.24);cam.location=xyz(pos);cam.rotation_euler=(xyz(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=focal;s.render.filepath=str(here/'qa'/f'{name}.jpg');bpy.ops.render.render(write_still=True)
