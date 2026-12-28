"""Original facade atlas. Packed PBR material for an entire village, no external downloads."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from scipy.ndimage import gaussian_filter,zoom
import random,math,sys
root=Path(__file__).resolve().parent
rng=np.random.default_rng(93245); r=random.Random(1704)
W,H=4096,2048
atlas=[np.zeros((H,W,3),dtype='uint8') for _ in range(2)]
def start(w,h):
    global x,y,N,M
    N=w;M=h;y,x=np.mgrid[:h,:w].astype('f');x/=w;y/=h

def cloud(a,b=None):
    b=b or a
    return zoom(rng.standard_normal((b,a),dtype='f'),(M/b,N/a),order=1)
def sat(a):return np.clip(a,0,1)
def rgb(k,v):return np.array(k,dtype='f')*v[...,None]
def mix(a,b,m):return a+(b-a)*sat(m)[...,None]
def put(px,py,a,h,strength=1):
    gy,gx=np.gradient(gaussian_filter(h,.60)*strength)
    n=np.stack([-gx,gy,np.ones_like(gy)],axis=-1);n/=np.linalg.norm(n,axis=-1)[...,None]
    for dst,src in zip(atlas,[a,127.5+127.5*n]):dst[py:py+M,px:px+N]=np.clip(src,0,255).astype('uint8')
def cracks():
    im=Image.new('L',(N,M));d=ImageDraw.Draw(im)
    def line(u,v,ang,k,width):
        a=ang
        for j in range(k):
            a=.53*a+.47*ang+r.gauss(0,.48);l=r.uniform(3.,13.);b=u+l*math.cos(a);c=v+l*math.sin(a)
            d.line((u,v,b,c),fill=r.randint(105,225),width=max(1,round(width*(1-j/k))))
            if width>1.5 and r.random()<.09:line(b,c,a+r.choice([-1,1]),r.randrange(6,16),1)
            u,v=b,c
    for _ in range(10):line(r.random()*N,r.uniform(.16,1.)*M,r.uniform(.38,2.74),r.randint(17,59),2.1)
    return gaussian_filter(np.asarray(im).astype('f')/255.,.51)
def brick(idx):
    start(1536,1024)
    a,b,c,g,f=cloud(12,8),cloud(38,24),cloud(165,91),cloud(473,338),cloud(N,M)
    sand=.34*g+.35*f+.23*c;pat=.41*a+.24*b+.13*c+.095*g+.05*f
    # 240 x 53 mm fired brick, 10-12 mm joints. Per-unit firing, warped bed joints and spalls.
    v=y*78+.034*c+.023*g+.018*f+.044*a;row=np.floor(v);u=x*40+.5*(row%2)+.008*c+.007*g+.004*f
    ix=(row.astype(int)%78,np.floor(u).astype(int)%40); tint=rng.standard_normal((78,40,4),dtype='f')[ix]
    d=np.minimum(np.minimum(u%1,1-u%1)*3.24,np.minimum(v%1,1-v%1))-.061-.012*tint[:,:,2]
    mortar=sat(d*21);face=sat(d*8);line=cracks();soot=cloud(104,4)*.21+cloud(395,13)*.16+.21*b+.061*c
    kiln=[(144,84,58),(92,94,91),(136,83,55),(106,101,83)][idx]
    baked=rgb(kiln,.91+.113*tint[:,:,0]+.075*pat+.075*sand+.07*b);baked[:,:,0]+=tint[:,:,1]*9;baked[:,:,2]+=tint[:,:,2]*6
    lime=rgb((135,130,116),.95+.09*pat+.11*sand)
    col=mix(lime,baked,mortar);height=face*1.1+.12*sand+.055*c+.095*tint[:,:,3]*mortar
    edge=.48*a+.32*b+.21*c+.134*g+.08*f+1.29*sat((y-.83)*6)+.56*sat((.45-y)*4)
    spall=sat((edge-[.91,1.13,.65,.92][idx])*9.)
    if idx>=2:
        old=rgb([(181,175,149),(151,148,134)][idx-2],.93+.064*pat+.043*sand)
        old=mix(old,rgb([105,111,102],.91+.092*pat+.08*sand),sat((y-.867+.00177*c)*220))
        old=mix(old,lime*.84,sat((edge-(.48 if idx==2 else .72))*11))
        col=mix(old,col,spall);height=(.18*sand+.12*pat+1.4)*(1-spall)+height*spall-.47*spall
    else:
        col=mix(col,lime*.91,spall*.75);height+=spall*.25
    drip=sat(soot+.17)*sat((.67-y)*3.4);wet=sat((y-.783-.067*pat-.081*soot)*4.2)
    salt=sat((.9-abs(y-.87)*11+pat*.5+f*.177-.57)*1.4)
    col=mix(col,rgb((191,187,161),.98+.13*sand),salt*.54)
    col=mix(col,rgb((50,61,43),.84+.11*sand+.13*b),wet*.72)
    col*=(1.-.39*drip-.12*wet-.76*line-.10*(1.-face)*mortar)[...,None]
    put(idx%2*1536,idx//2*1024,col,height-line*.59,1.55)
for i in range(4):brick(i)
start(1024,1024)
grain=cloud(1024);storm=cloud(21);pits=cloud(250);moss=cloud(33)+.37*cloud(95)+.21*grain
u=x*16;v=y*16+.009*pits+.012*storm
j=np.floor(v).astype(int)%16;i=np.floor(u).astype(int)%16;firing=rng.uniform(.77,1.18,(16,16)).astype('f')[j,i]
relief=sat((v%1)*14.)*sat((1.-v%1)*31.);shade=.91+.11*storm+.075*pits+.044*grain-.43*(1.-relief)
col=rgb([91,94,91],shade*firing);col=mix(col,rgb([82,88,48],shade),sat((moss-.99)*1.48)*.72)
put(3072,0,col,relief*1.25+.11*pits+.1*grain,1.2)
start(512,512)
for i in range(3):
    fine=cloud(512);g=cloud(129,11);f=cloud(37,6);s=cloud(8);p=cloud(170);pat=.45*s+.27*f+.19*g+.16*p+.09*fine;worn=sat((pat-.27)*5.)
    tone=.94+.117*g+.09*f+.06*fine+.04*s;wood=rgb([124,88,57],tone)
    if i<2:
        col=mix(rgb([94,51,36] if i else [77,82,72],tone),wood*1.24,worn*.88);h=.11*g+.096*f-.28*worn+.058*fine
    else:
        col=mix(rgb([78,81,75],.96+.1*s+.07*p+.048*fine),rgb([136,76,39],.92+.09*p+.07*fine),sat((.45*s+.35*cloud(40)+.25*p+.1*fine-.3)*4));h=.19*p+.111*fine
    put(3072+(i%2)*512,1024+(i//2)*512,col,h,1.46)
start(512,512);fine=cloud(512);pat=cloud(17)*.1+cloud(66)*.048+fine*.06
col=rgb([69,81,83],.84+.3*cloud(7)+pat+.22*cloud(75,3)+.6*(1-y))
# Small in-world period signs painted on enamel, paper, and faded corner stock.
fontfile=next(str(f) for f in [Path('C:/Windows/Fonts/simkai.ttf'),Path('C:/Windows/Fonts/simsun.ttc')] if f.exists())
im=Image.new('RGB',(512,512),(0,0,0));draw=ImageDraw.Draw(im)
for k,number in enumerate([3,7,11,15,19,23,25,28,30,33,37,42]):
    X=k%3*168;Y=k//3*76
    draw.rectangle((X,Y,X+167,Y+75),fill=(33,68,94));draw.rounded_rectangle((X+7,Y+8,X+160,Y+67),6,outline=(211,212,185),width=2)
    draw.text((X+48,Y+38),'老巷',font=ImageFont.truetype(fontfile,32),fill=(225,226,202),anchor='mm');draw.text((X+119,Y+38),str(number),font=ImageFont.truetype(fontfile,49),fill=(224,224,203),anchor='mm')
draw.rectangle((0,304,191,511),fill=(159,48,32));draw.text((94,408),'福',font=ImageFont.truetype(fontfile,162),fill=(54,30,22),anchor='mm')
ink=np.asarray(im);mask=ink[:,:,0]>0;col[mask]=(ink*(.9+pat)[:,:,None])[mask]
put(3584,1536,col,.08*fine,.8)
for suffix,image in zip(('base','n'),atlas):Image.fromarray(image).save(root/(suffix+'.jpg'),quality=94,subsampling=0)
print('Atlas ready 4096 x 2048 RGB + GL normals')
