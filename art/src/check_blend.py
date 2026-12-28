"""Open the actual packed files in a new Blender process and exercise each camera preset."""
import bpy,sys,math,json,hashlib
from pathlib import Path
base=Path(__file__).resolve().parents[1]
qa=base/'qa'
results={}
for name in ['people','home']:
    path=base/'models'/(name+'.blend')
    bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False)
    s=bpy.context.scene
    objs=list(s.objects)
    imgs=[im for im in bpy.data.images if im.source=='FILE' and im.users]
    r=results[name]=dict(sha256=hashlib.file_digest(path.open('rb'),'sha256').hexdigest(),version=bpy.app.version_string,
        unit=s.unit_settings.system,scale=s.unit_settings.scale_length,images=len(imgs),meshes=sum(o.type=='MESH' for o in objs),
        missing=[im.name for im in imgs if not (im.packed_file or Path(bpy.path.abspath(im.filepath)).exists())],
        unpacked=[im.name for im in imgs if not im.packed_file],
        bad_matrices=[o.name for o in objs if not all(math.isfinite(x) for row in o.matrix_world for x in row)],
        rigs={o.name:len(o.data.bones) for o in objs if o.type=='ARMATURE'},
        light_groups={c.name:len(c.objects) for c in bpy.data.collections if c.name.startswith('Light_')})
    if name=='home':
        r['embedded_views']=[]
        code=bpy.data.texts['切换镜头与布光.py'].as_string()
        for j in range(1,35):
            exec(compile(code.replace('number = 4',f'number = {j}'),'embedded','exec'),{})
            assert s.camera.name.startswith('%02d_'%j)
            r['embedded_views'].append([s.camera.name,[c.name for c in bpy.data.collections if c.name.startswith(('Cast_','Light_')) and not c.hide_render]])
        boxes=json.loads((base/'models'/'collision.json').read_text())['boxes']
        r['collision_boxes']=len(boxes)
        assert all(s.objects.get(b['name']) and (not b['follow'] or s.objects.get(b['follow'])) for b in boxes)
        r['links']={}
        for label,slot in [('portrait','H_portrait'),('tv','H_screen')]:
            bs=next(n for n in bpy.data.materials[slot].node_tree.nodes if n.type=='BSDF_PRINCIPLED')
            packed=bs.inputs['Base Color'].links[0].from_node.image.packed_file
            r['links'][label]=hashlib.sha256(packed.data).hexdigest()==hashlib.sha256((base/'textures'/(label+'.png')).read_bytes()).hexdigest()
    print(name,r['rigs'],r['missing'],r.get('links'),flush=True)
(qa/'blend_check.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf8')
assert all(not r['missing'] and not r['bad_matrices'] and sorted(r['rigs'].values())==[49,49] and r['scale']==1 for r in results.values())
assert all(results['home']['links'].values())
