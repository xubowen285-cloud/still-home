"""Revise camera and lamp presets without re-importing or moving any assets."""
from stage import *
bpy.ops.wm.open_mainfile(filepath=str(MODELS/'home.blend'))
s=bpy.context.scene
for name,(phase,pos,aim,lens) in shots.items():
    if name[:2] in ('33','34'):
        cam=bpy.data.objects.get(name) or camera(name,pos,aim,lens)
        cam.location=pos;cam.rotation_euler=(V(aim)-V(pos)).to_track_quat('-Z','Y').to_euler();cam.data.lens=lens
contrast()
if '--save' in sys.argv:
    switch('dusk');s.camera=bpy.data.objects['04_dusk']
    bpy.data.texts.remove(bpy.data.texts['切换镜头与布光.py']);embedded_presets()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS/'home.blend'),compress=True)
else:
    for c in bpy.data.collections:
        if c.name[:2] in ['04','05','07','08','09']:c.hide_render=True
    s.cycles.device='CPU';s.render.threads_mode='FIXED';s.render.threads=6
    s.cycles.max_bounces=3
    for name in ('33_kitchen_eyes','34_grandma_lamp'):
        switch('night');arrange_cast(name)
        render(bpy.data.objects[name],QA/'draft'/(name+'.png'),720,405,5)
