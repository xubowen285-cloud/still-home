"""Open all deliverables, check dimensions, placement and moving parts in Blender."""
from pathlib import Path
import bpy,json,struct,math
from mathutils.bvhtree import BVHTree
P=Path(__file__).resolve().parent;ART=P.parents[1]
def mesh_nodes(root):return [o for o in [root,*root.children_recursive] if o.type=='MESH']
def points(root):return [o.matrix_world@v.co for o in mesh_nodes(root) for v in o.data.vertices]
def tree(o):return BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[p.vertices[:] for p in o.data.polygons])
def check_mesh(ob):
    assert ob.data.uv_layers.active and not ob.data.validate(),ob.name
    assert all(math.isfinite(x) for v in ob.data.vertices for x in v.co)
    return sum(len(p.vertices)-2 for p in ob.data.polygons)
def open_packed(p):
    bpy.ops.wm.open_mainfile(filepath=str(p));linked=[im for im in bpy.data.images if im.source=='FILE' and im.users>0];assert linked and all(im.packed_file for im in linked),[im.name for im in linked if not im.packed_file];print('Packed',p.name,len(linked))
for path,fn,node in [(P/'chunsheng.blend','chunsheng_radio','Radio_CS802'),(P/'tea'/'enamel_mug.blend','enamel_mug','Enamel_Mug')]:
    open_packed(path);triangles=sum(check_mesh(o) for o in mesh_nodes(bpy.data.objects[node]))
    model=ART/'models'/(fn+'.glb');raw=model.read_bytes();assert raw[:4]==b'glTF' and len(raw)==struct.unpack_from('<I',raw,8)[0];gltf=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    assert all('bufferView' in im for im in gltf['images']) and len(gltf['images'])==1
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(model));root=bpy.data.objects[node];bpy.context.view_layer.update();v=points(root)
    assert abs(min(i.z for i in v))<1e-6
    assert triangles==sum(check_mesh(o) for o in mesh_nodes(root))
    print('Asset',fn,triangles,'triangles', [round((max(i[k] for i in v)-min(i[k] for i in v))*1000,3) for k in range(3)],'mm')
open_packed(ART/'previews'/'radio_table.blend');s=bpy.context.scene
radio=s.objects['Radio_CS802'];cup=s.objects['Enamel_Mug'];cabinet=s.objects['H_Sideboard'];thermos=s.objects['H_Thermos_and_cups'];top=max(v.z for v in points(cabinet));print('Table height',top)
assert s.objects['H_Radio'].hide_render and s.objects['H_Radio'].hide_viewport
for root in [radio,cup]:
    pts=points(root);assert abs(min(v.z for v in pts)-top)<1e-5
    assert all(-3.2465<v.x<-1.7015 and 4.1445<v.y<4.7335 for v in pts)
    for ob in mesh_nodes(root):assert not tree(ob).overlap(tree(thermos)),ob.name
assert max(v.x for v in points(radio))<min(v.x for v in points(cup))
key=s.objects['Key_Play'];s.frame_set(1);z=key.location.z;s.frame_set(16);assert abs(z-key.location.z-.004)<1e-6
for ob in ['Reel_L','Reel_R']:assert abs(s.objects[ob].rotation_euler.y)>.1
s.frame_set(120);assert abs(z-key.location.z)<1e-6
print('PASS: models, embedded textures, tabletop fit, clearances and 5 second motion')
