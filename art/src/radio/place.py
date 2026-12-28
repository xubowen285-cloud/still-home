"""Install both close-up props in the current hall without touching disk or deleting the old mesh."""
from pathlib import Path
import bpy
P=Path(__file__).resolve().parent
MODELS=P.parents[1]/'models'

def place():
    scene=bpy.context.scene;old=scene.objects.get('H_Radio');cabinet=scene.objects.get('H_Sideboard')
    if not old or not cabinet: raise RuntimeError('Expected H_Radio and H_Sideboard from hall.cupboard()')
    if scene.objects.get('Radio_CS802') or scene.objects.get('Enamel_Mug'):raise RuntimeError('Radio or mug already present')
    collection=old.users_collection[0];roots=[]
    for name,root,xyz,angle in [('chunsheng_radio','Radio_CS802',(-3.026,4.405,1.0495),0),('enamel_mug','Enamel_Mug',(-2.770,4.298,1.0495),-.23)]:
        before=set(scene.objects);bpy.ops.import_scene.gltf(filepath=str(MODELS/(name+'.glb')));added=set(scene.objects)-before
        for ob in added:
            if collection not in ob.users_collection:collection.objects.link(ob)
            for c in list(ob.users_collection):
                if c!=collection:c.objects.unlink(ob)
        ob=next(o for o in added if o.name==root);ob.location=xyz;ob.rotation_euler.z=angle;roots.append(ob)
    old.hide_render=True;old.hide_viewport=True;old.hide_set(True);bpy.context.view_layer.update()
    return roots
if __name__=='__main__':place()
