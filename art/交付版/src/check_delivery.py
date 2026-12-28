"""Verify completed render, model, performance, video and HTML references."""
from pathlib import Path
from html.parser import HTMLParser
from urllib.parse import unquote
import json, hashlib, subprocess
from PIL import Image

base=Path(__file__).resolve().parents[1]
def load(key):
    return json.loads((base/key).read_text(encoding='utf-8-sig'))
def digest(key):
    with (base/key).open('rb') as stream:
        return hashlib.file_digest(stream,'sha256').hexdigest()
audit=load('qa/audit.json')
assert audit['status']=='passed'
assert audit['props']['unique_verified_types']>=60
checks={}
for key, model in audit['models'].items():
    checks[key]=digest(f'models/{key}.glb')
    assert checks[key]==model['sha256']
    assert model['khronos']['errors']==model['khronos']['warnings']==0
for key, entry in load('qa/blend_check.json').items():
    assert digest(f'models/{key}.blend')==entry['sha256']
    assert not entry['missing'] and not entry['unpacked']
for key in ('grandma','hero'):
    record=load(f'qa/people/{key}_verified.json')
    assert record['sha256']==checks[key] and record['unweighted_vertices']==0
    assert {'rest','turn','bend','lift','fist'}<=record['poses'].keys()
    for name in ('front','side','back','face','hand'):
        assert (base/f'previews/people/{key}_{name}.png').is_file()
for doc in ('poses','sequence'):
    entry=load(f'qa/chapter/{doc}.json')
    assert all(entry[k]==checks[k] for k in ('homestead','grandma'))
perf=load('qa/tour/performance.json')
assert perf['average_fps']>=60
for entry in (perf,load('qa/tour/record.json')):
    assert all(entry[k+'_sha256']==checks[k] for k in ('homestead','grandma'))
assert load('qa/tour/route.json')['collision_sha256']==digest('models/collision.json')
stills=sorted((base/'previews/scene').glob('*.png'))
assert [int(f.name[:2]) for f in stills]==list(range(1,35))
assert len(set(digest(f) for f in stills))==len(stills)
for f in stills:
    with Image.open(f) as im:
        assert im.size==(1920,1080)
        im.verify()
class Links(HTMLParser):
    def __init__(self):
        super().__init__()
        self.items=set()
    def handle_starttag(self, tag, attrs):
        for k,v in attrs:
            if k in ('href','src','poster') and v and not v.startswith('#'):
                self.items.add(unquote(v.split('#')[0]))
links=Links()
links.feed((base/'验收报告.html').read_text(encoding='utf-8-sig'))
for link in sorted(links.items):
    assert (base/link).is_file(),link
videos={}
for name,count in [('grandma',192),('tour',2304)]:
    file=base/'previews'/(name+'.mp4')
    media=json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0',
        '-show_entries','stream=width,height,codec_name,duration,nb_frames,avg_frame_rate','-of','json',str(file)]))['streams'][0]
    assert (media['width'],media['height'],media['avg_frame_rate'],int(media['nb_frames']))==(1920,1080,'24/1',count)
    videos[name]=dict(media,sha256=digest(file))
assert videos['tour']['sha256']==load('qa/tour/verification.json')['sha256']
summary=dict(model_hashes=checks,stills=len(stills),local_links=len(links.items),videos=videos,average_fps=perf['average_fps'])
(base/'qa/delivery.json').write_text(json.dumps(summary,indent=2),encoding='utf-8')
print('OK',len(stills),'stills,',len(links.items),'local references,',len(videos),'movies')
