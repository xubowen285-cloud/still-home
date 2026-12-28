import bpy,sys,json,struct
from pathlib import Path
P=Path(__file__).resolve().parent
p=P.parents[2]/'models'/'enamel_mug.glb';g=p.read_bytes();j=json.loads(g[20:20+struct.unpack_from('<I',g,12)[0]])
assert len(j['images'])==1 and 'bufferView' in j['images'][0]
print('Texture',j['images'][0]);print('Tri count',sum(j['accessors'][q['indices']]['count']//3 for m in j['meshes'] for q in m['primitives']))
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(p))
verts=[]
for ob in bpy.context.scene.objects:
    if ob.type!='MESH': continue
    verts.extend([ob.matrix_world@v.co for v in ob.data.vertices]);print(ob.name,ob.location,ob.parent,ob.data.validate())
print('Extent (mm)',[(round(min(v[k] for v in verts)*1000,3),round(max(v[k] for v in verts)*1000,3)) for k in range(3)])
bpy.ops.wm.open_mainfile(filepath=str(P/'enamel_mug.blend'));print('packed',[(im.name,im.packed_file.size) for im in bpy.data.images if im.packed_file])
