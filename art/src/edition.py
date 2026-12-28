"""Assemble a self-contained wardrobe edition. Keep the original master intact."""
from pathlib import Path
from shutil import copy2, copytree, ignore_patterns
import sys

base=Path(__file__).resolve().parents[1]
out=base/'交付版'
assert base.name=='art'
def copy(src,dst=None):
    target=out/(dst or src)
    target.parent.mkdir(exist_ok=True,parents=True)
    copy2(base/src,target)
def sync(folder):
    copytree(base/folder,out/folder,dirs_exist_ok=True,
             ignore=ignore_patterns('__pycache__','.godot','*.pyc','*.blend1','edition.py','light_pass.py'))
if '--base' in sys.argv:
    sync('textures')
    for key in ['models/chunsheng_radio.glb','models/enamel_mug.glb','models/hero.glb',
                'previews/hero.png','previews/radio_table.blend','previews/radio.png',
                'qa/farm/items.json','qa/hall/items.json','qa/people/head_uv.npz','qa/people/hero_uv.npz']:
        copy(key)
    for pattern in ('previews/people/hero_*.png','qa/people/hero_*.png','qa/people/hero_verified.json'):
        for p in base.glob(pattern):copy(p.relative_to(base))
if '--work' in sys.argv:
    sync('textures/people')
    copy('models/grandma_work.glb','models/grandma.glb')
    copy('models/grandma_work.blend','models/people.blend')
    copy('textures/portrait_work.png','textures/portrait.png')
    copy('previews/grandma_work.png','previews/grandma.png')
sync('src')
sync('tour')
print(out)
