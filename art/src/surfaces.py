"""Generate the tileable colour and tangent-space surfaces for the homestead."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFont, ImageDraw
from scipy.ndimage import map_coordinates, gaussian_filter

root = Path(__file__).resolve().parents[1] / 'textures' / 'house'
root.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(6820)
N = 2048
y,x = np.mgrid[:N,:N].astype('f')/N

def noise(a,b=None):
    b = b or a
    return map_coordinates(rng.standard_normal((b,a),dtype='f'),[y*b,x*a],
                           mode='grid-wrap', order=3)
def clip(a):
    return np.clip(a,0,1)
def rgb(c,m):
    return np.array(c,dtype='f')*m[...,None]
def mix(a,b,m):
    m=clip(m)[...,None]
    return a*(1-m)+b*m
def save(name,c,h=None,k=1):
    Image.fromarray(np.clip(c,0,255).astype('uint8')).save(root/(name+'.jpg'),quality=94,subsampling=0)
    if h is None:return
    dx=(np.roll(h,1,1)-np.roll(h,-1,1))*k
    dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k
    V=np.stack([dx,dy,np.ones_like(dx)],-1)
    V/=np.linalg.norm(V,axis=-1,keepdims=True)
    Image.fromarray(((V+1)*127.5).astype('uint8')).save(root/(name+'_n.jpg'),quality=92,subsampling=0)
    if name in ('redbrick','bluebrick','limewall','stucco','soil','path','rust','wood','door','bark','slate','cement'):
        ao=clip(.975+.4*(h-gaussian_filter(h,3)))
        rough=clip((.65 if name in ('rust','wood','door') else .842)+h*.053+noise(70)*.047)
        metal=clip(.63-(c[:,:,0]-c[:,:,1])/60) if name=='rust' else x*0
        Image.fromarray(np.uint8(np.stack([ao,rough,metal],-1)*255)).save(root/(name+'_orm.jpg'),quality=92,subsampling=0)
def cracks():
    im=Image.new('L',(N,N))
    D=ImageDraw.Draw(im)
    def crack(u,v,ang,steps,w):
        a=ang
        for i in range(steps):
            length=rng.uniform(.001,.012)
            a=ang*.29+a*.71+rng.normal()*.55
            xx=u+length*np.cos(a)
            yy=v+length*np.sin(a)
            D.line((u*N,v*N,xx*N,yy*N),fill=int(rng.uniform(135,255)),width=max(1,round(w*(1-i/steps))))
            if w>=2 and rng.random()<.07:crack(u,v,a+rng.choice([-1,1])*.93,11,1)
            u,v=xx,yy
    for a,b in [(.03,.15),(.34,.68),(.77,.47),(.26,.29),(.62,.77),(.9,.03),(.72,.16)]:
        crack(a,b,rng.uniform(.7,2.3),int(rng.integers(20,60)),3.1)
    return gaussian_filter(np.asarray(im,dtype='f')/255,.64)
def generate():
    grain=rng.standard_normal(x.shape, dtype='f')
    s=noise(4); b=noise(12); m=noise(41); g=noise(180); d=noise(450)
    rough=.5*s+.38*b+.28*m+.16*g+.12*d+.08*grain
    fine=.36*d+.3*g+.24*grain
    u=x*12+.007*m+.006*g+.003*d
    v=y*48+.025*m+.019*g+.014*d
    row=np.floor(v); u+=row%2*.5
    blocks=rng.standard_normal((48,12,3))[row.astype(int)%48,np.floor(u).astype(int)%12]
    edge=np.minimum(np.minimum(u%1,1-u%1)*4,np.minimum(v%1,1-v%1))
    relief=clip((edge-.048)*13)
    frac=clip((edge-.04)*36)
    lime=rgb((117,109,91),1+.1*rough+.08*fine)
    brick=rgb((132,90,68),1+.127*blocks[...,0]+.057*m+.061*g+.057*rough+.081*fine)
    brick[:,:,0]+=blocks[...,1]*10
    brick[:,:,1]+=blocks[...,2]*6
    brick=mix(lime*1.24,brick,frac)
    drip=clip(noise(81,5)*.42+noise(239,3)*.16+noise(20,6)*.25+fine*.13)*clip((.37-y)*4)
    moss=clip((y-.71-rough*.073-.055*g)*3.66)
    brick=mix(brick,rgb((59,65,45),.9+fine*.2),.56*moss+.32*drip)
    line=cracks()
    hb=relief+fine*.14+m*.08
    save('redbrick',brick,hb,.68)
    save('bluebrick',mix(lime*.86,rgb((93,91,84),1+.14*blocks[...,0]+.15*rough+.08*fine),frac),hb,.68)
    erosion=noise(6,3)*.14+rough*.163+g*.041+fine*.024
    bare=clip((.106+erosion*.57-(1-y))*60)
    up=clip(((1-y)-.2-erosion*.36)*4)
    paint=rgb((196,184,154),.93+.087*rough+.052*fine-.09*clip(noise(58,2))*clip((.235-y)*5))
    paint=mix(rgb((86,86,79),.83+rough*.16+fine*.12),paint,clip((.815-y+m*.001)*640))
    damp=clip((y-.69-erosion*.55)*3.5)
    paint=mix(paint,rgb((58,65,34),1+rough*.23),damp*.66)
    paint=mix(paint,lime,clip((erosion-.345)*22))
    cut=clip((erosion-.405)*60)+bare
    save('limewall',mix(paint,brick*.81,cut)*(1-.76*line-.37*drip)[...,None],hb*clip(cut)+.18*fine+rough*.14-1.28*clip(cut)-.42*line,.56)
    save('stucco',rgb((181,167,139),.98+rough*.083+fine*.051-.71*line-.21*drip-.16*moss),rough*.11+fine*.09-.64*line,.6)
    save('slate',rgb((86,88,85),.97+rough*.15+fine*.077),rough*.16+fine*.085,.68)
    seam=np.minimum(np.minimum(x%0.5,.5-x%0.5),np.minimum(y%0.5,.5-y%0.5))
    seam=clip((.0026-seam+.0007*g)*610)
    pits=clip((d+.42*grain-1.8)*1.4)
    save('cement',rgb((135,127,111),1+.128*rough+.09*fine-.23*seam-.22*pits-.67*line),
         rough*.12+fine*.11-seam*.6-pits*.14-.57*line,.68)
    earth=rgb((135,104,72),1+rough*.19+.21*fine)
    earth=mix(earth,rgb((90,88,45),1+.15*rough+.16*fine),clip((s+.5*b+.3*m+.15*g)*1.4))
    save('soil',earth,rough*.45+fine*.28,.55)
    save('path',rgb((154,125,88),.96+rough*.14+fine*.14),rough*.34+fine*.19,.6)
    fibre=noise(220,6)*.72+noise(89,5)*.63+noise(465,40)*.42
    rings=np.cos((x+noise(8,3)*.006+noise(33,9)*.0015)*np.pi*160)
    groove=clip((noise(100,4)+noise(200,18)*.38-1.6)*3)
    hwood=fibre*.112+rings*.07+fine*.07-.35*groove
    wood=rgb((112,74,46),.94+fibre*.1+rings*.086+rough*.15+fine*.066-groove*.31)
    save('wood',wood,hwood,.62)
    save('bark',rgb((65,52,38),.96+.18*fibre+.19*rough+.13*fine-.25*groove),hwood+noise(35,4)*.42,1.1)
    worn=clip((fibre*.2+rough*.64+fine*.31-.44)*6)
    save('door',mix(rgb((89,38,27),.92+.16*rough+.06*fibre),wood*1.22,worn),hwood-worn*.15,.72)
    save('rust',mix(rgb((58,57,51),.96+.1*rough+.06*fine),rgb((133,69,38),.95+.18*rough),clip((rough+fine*.4-.27)*6)),.15*rough+.13*fine,.62)
    save('patina',rgb((143,143,143),1+.12*rough+.079*fine),.12*rough+.113*fine,.49)
    for key,text in [('r','一帆風順年年好'),('l','萬事如意步步高'),('top','四季平安'),('fu','福'),('no','小王莊  17')]:
        horiz=key in ('top','no')
        w,h=(1024,256) if horiz else ((512,512) if key=='fu' else (192,1536))
        arr=Image.fromarray(np.uint8(clip(.83+.1*rough+.055*fine)*255)).resize((w,h))
        a=np.asarray(arr)[:,:,None]/255
        col=(38,80,110) if key=='no' else (176,51,35)
        im=Image.fromarray(np.uint8(a*col))
        draw=ImageDraw.Draw(im)
        draw.rectangle((7,7,w-8,h-8),outline=(202,201,168) if key=='no' else (178,104,51),width=3)
        fontpath=next((str(p) for p in [Path('C:/Windows/Fonts/simkai.ttf'),Path('C:/Windows/Fonts/simsun.ttc')] if p.exists()),'simkai.ttf')
        font=ImageFont.truetype(fontpath, int(min(w if not horiz else .91*w/len(text),h if horiz else h/len(text))*.93))
        for i,c in enumerate(text):
            t=(i+.5)/len(text)
            draw.text((w*(t if horiz else .5),h*(.5 if horiz else t)),c,
                      (237,228,199) if key=='no' else (37,24,16),font=font,anchor='mm')
        im.save(root/('paper_'+key+'.png'))
if __name__=='__main__':generate()
