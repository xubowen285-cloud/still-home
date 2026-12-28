"""Download the unaltered CC0 material sets used in the hall. Run only to recover missing maps."""
from pathlib import Path
import json,time,hashlib
import requests
from concurrent.futures import ThreadPoolExecutor

folder=Path(__file__).resolve().parents[1]/'textures/hall/scans'
folder.mkdir(exist_ok=True,parents=True)
assets=['wood_table_worn','lacquered_cherry_wood','bamboo_veneer','rough_linen','rusty_metal_02','fine_grained_wood']
headers={'User-Agent':'HuaibeiVillageHall/1.0 (rural architecture material study)'}
def get(url):
    for j in range(3):
        try:
            response=requests.get(url,headers=headers,timeout=35)
            response.raise_for_status()
            return response
        except requests.exceptions.RequestException:
            if j==2:raise
            time.sleep(2+j)
def download(k):
    meta=folder/(k+'.json')
    if meta.exists():
        manifest=json.loads(meta.read_text())
    else:
        data=get('https://api.polyhaven.com/files/'+k).json()
        manifest={'source':'https://polyhaven.com/a/'+k,'license':'CC0 1.0','terms':'https://polyhaven.com/license',
                  'files':{f:data[f]['2k']['jpg'] for f in ('Diffuse','nor_gl','arm') if 'jpg' in data.get(f,{}).get('2k',{})}}
        meta.write_text(json.dumps(manifest,indent=2))
    for item in manifest['files'].values():
        f=folder/item['url'].split('/')[-1]
        if not f.exists():
            b=get(item['url']).content
            if hashlib.md5(b).hexdigest()!=item['md5']:raise ValueError('File signature mismatch '+f.name)
            f.write_bytes(b)
        print(f.name, f.stat().st_size,flush=True)
def additional_maps():
    """Procedural colours and packed ORM maps for aged enamel, wax, cotton, hard plastic."""
    import numpy as np
    from PIL import Image, ImageDraw
    dest=folder.parent/'pbr'
    dest.mkdir(exist_ok=True)
    if (dest/'done.txt').exists():return
    rng=np.random.default_rng(9243)
    size=2048
    def noise(x,y=None):
        b=rng.standard_normal((y or x,x),dtype='f')
        return np.asarray(Image.fromarray(b).resize((size,size),Image.Resampling.BICUBIC))
    def write(k,*planes):
        a=np.empty((size,size,3),dtype='uint8')
        for j,p in enumerate(planes):a[:,:,j]=np.clip(p,0,255)
        Image.fromarray(a).save(dest/(k+'.jpg'),quality=92,subsampling=0)
    x=np.arange(size,dtype='f')[None,:];y=x.T
    salt=noise(size)
    uneven=noise(12)+noise(19)*.61+noise(80)*.47+noise(270)*.41+noise(710)*.35
    oxid=np.clip(1.66*(uneven-1.08)+salt*.21,0,1)
    weave=2.2*noise(31,990)+2.3*noise(933,49)+3*np.cos(2.61*y)+3*np.cos(2.63*x)+2*uneven+3*salt
    wood=8*np.sin(.19*y+3*noise(6,18)+noise(4,90))+6*noise(8,105)+5*noise(5,311)+6*noise(150,1450)+5*salt
    scratches=Image.new('L',(size,size))
    draw=ImageDraw.Draw(scratches)
    for i in range(1900):
        a,b=rng.integers(0,size,2)
        L=max(2,rng.exponential(13))
        draw.line((a,b,a+L,b+rng.normal(0,6)),int(rng.integers(22,239)),width=1+(i%18==0))
    scratches=np.asarray(scratches).astype('f')/255
    relief=uneven*.015+salt*.007-.17*scratches
    u,v=np.gradient(relief)
    write('fine_normal',127-127*v,127+127*u,255-63*(u*u+v*v))
    write('scuffed_orm',250+uneven*2-scratches*23,115+uneven*14+salt*4+scratches*57,0)
    write('metal_orm',242-oxid*41+salt*2,96+oxid*81+salt*3+uneven*7,213-oxid*159)
    write('glaze_orm',249+uneven*4,59+uneven*7+salt*3+scratches*54,0)
    write('wax_orm',246+uneven*4,156+uneven*13+salt*5,0)
    for k,col,s in [
        ('linen',(212,201,176),weave),('satin',(29,28,32),weave*.52),
        ('pine',(129,78,46),wood+scratches*37),
        ('case',(46,45,43),3*uneven+2.4*salt+scratches*57),
        ('black',(22,20,19),1.9*uneven+2*salt+scratches*29),
        ('iron',(65,62,60),4*uneven+salt*3+scratches*74),
        ('copper',(179,126,62),9*uneven+4*salt+scratches*54),
        ('jade',(51,94,89),3*uneven+salt*2+scratches*22),
        ('china',(181,191,170),3*uneven+salt*2+scratches*22),
        ('bone',(228,221,197),2*uneven+salt*1.5),('paper',(201,164,108),5*uneven+4*salt),
        ('berry',(132,33,18),5*uneven+1.7*salt+scratches*35),
        ('cinnabar',(191,25,15),5*uneven+1.7*salt),
        ('peel',(221,112,21),6*uneven+7*salt),('ash',(125,118,106),9*uneven+18*salt)]:
        rust=oxid if k in ('iron','copper') else 0
        oxide=(123,57,31) if k=='iron' else (51,107,90)
        write(k,*[(c+s*a)*(1-rust)+o*rust for c,a,o in zip(col,(1,.87,.72),oxide)])
    (dest/'done.txt').write_text('2048 x 2048. hall_maps.py / seed 9243\\n')

if __name__=='__main__':
    with ThreadPoolExecutor(max_workers=3) as pool:
        list(pool.map(download,assets))
    additional_maps()
