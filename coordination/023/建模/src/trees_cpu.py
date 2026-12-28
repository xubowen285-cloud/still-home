"""Independent CPU view of actual Godot vertex streams and MultiMesh placement inputs."""
from pathlib import Path
import json,numpy as np,bpy,math
from mathutils import Matrix,Vector
qa=Path(__file__).resolve().parents[1]/'qa'
data=json.loads((qa/'tree_data.json').read_text(encoding='utf8'))
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=4;s.cycles.use_denoising=True;s.cycles.max_bounces=2;s.render.threads_mode='FIXED';s.render.threads=5
s.render.resolution_percentage=100;s.render.resolution_x=1060;s.render.resolution_y=710;s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=94
s.world=bpy.data.worlds.new('Sky');s.world.color=(.53,.57,.636)
rot=Matrix.Rotation(math.pi/2,4,'X')
def xyz(v):return Vector((v[0],-v[2],v[1]))
meshes={}
for key,values in data['shapes'].items():
    me=bpy.data.meshes.new(key);meshes[key]=me
    p=np.reshape(values['p'],(-1,3));c=np.reshape(values['c'],(-1,3));uv=np.reshape(values['uv'],(-1,2));faces=np.reshape(values['idx'],(-1,3))[:,::-1]
    me.from_pydata(p.tolist(),[],faces.tolist());me.update()
    col=me.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT');col.data.foreach_set('color',np.column_stack([c,np.ones(len(c))]).astype('f').ravel())
    coords=me.uv_layers.new(name='UV');uv[:,1]=1-uv[:,1];coords.data.foreach_set('uv',uv[faces.ravel()].astype('f').ravel())
    mat=bpy.data.materials.new(key);mat.use_nodes=True;n=mat.node_tree.nodes;l=mat.node_tree.links;bs=n.get('Principled BSDF');bs.inputs['Roughness'].default_value=.96
    tint=n.new('ShaderNodeVertexColor');tint.layer_name='Tint';color=tint.outputs['Color']
    if values['bark']:
        tex=n.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(qa/'preview_bark.png'),check_existing=True)
        mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1.;l.new(color,mix.inputs[1]);l.new(tex.outputs[0],mix.inputs[2]);color=mix.outputs[0]
        normal=n.new('ShaderNodeTexImage');normal.image=bpy.data.images.load(str(qa/'preview_relief.png'),check_existing=True);normal.image.colorspace_settings.name='Non-Color'
        bump=n.new('ShaderNodeNormalMap');bump.inputs[0].default_value=.72;l.new(normal.outputs[0],bump.inputs[1]);l.new(bump.outputs[0],bs.inputs['Normal'])
    l.new(color,bs.inputs['Base Color']);me.materials.append(mat)
for k,pose,tint in data['placements']:
    o=bpy.data.objects.new(k,meshes[k]);s.collection.objects.link(o);m=Matrix(np.reshape(pose[:9],(3,3)).T).to_4x4();m.translation=pose[9:];o.matrix_world=rot@m
# Grey contact board for visual scale checks only. Nothing is exported into the game.
bpy.ops.mesh.primitive_plane_add(size=185,location=(0,-29,-.0375));plane=bpy.context.object
mat=bpy.data.materials.new('Contact');mat.diffuse_color=(.19,.165,.127,1);plane.data.materials.append(mat)
bpy.ops.object.light_add(type='SUN',location=(0,0,20));sun=bpy.context.object;sun.rotation_euler=(.75,.48,.08);sun.data.energy=3.08;sun.data.color=(1,.84,.59);sun.data.angle=.12
bpy.ops.object.camera_add();cam=bpy.context.object;s.camera=cam
for name,pos,target,lens in [('locust',(.45,1.61,26),(-3.5,3.59,34),24),('trunk',(-1.58,1.61,31.8),(-3,1.83,34),26),('grove',(15,1.61,28.27),(26,2.6,20),29),('reeds',(22,.81,17),(25,.49,19),25)]:
    cam.location=xyz(pos);cam.rotation_euler=(xyz(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=lens;s.render.filepath=str(qa/f'{name}.jpg');bpy.ops.render.render(write_still=True)
