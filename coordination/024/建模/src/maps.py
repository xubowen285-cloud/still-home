"""Original facade atlas. Packed PBR material for an entire village, no external downloads."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from scipy.ndimage import gaussian_filter,zoom
import random,math,sys
root=Path(__file__).resolve().parent
rng=np.random.default_rng(20241228); r=random.Random(1704)
W,H=2048,2048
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
    start(1024,512)
    a,b,c,g,f=cloud(12,8),cloud(38,24),cloud(165,91),cloud(473,338),cloud(N,M)
    sand=.34*g+.35*f+.23*c;pat=.41*a+.24*b+.13*c+.095*g+.05*f
    # 240 x 53 mm fired brick, 10-12 mm joints. Per-unit firing, warped bed joints and spalls.
    v=y*34+.034*c+.023*g+.018*f+.044*a;row=np.floor(v);u=x*21+.5*(row%2)+.008*c+.007*g+.004*f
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
    put(idx%2*1024,idx//2*512,col,height-line*.59,1.22)

for idx in range(4):brick(idx)
start(512,512)
for i in range(8):
    a=cloud(13);b=cloud(56);s=cloud(188);g=cloud(512);pat=.31*a+.24*b+.17*s+.12*g
    h=pat*.29
    if i==0:
        p=cloud(71,7);q=cloud(180,14);j=sat((p+.18*q-1.13)*3)
        c=rgb([134,99,67],.94+.07*p+.08*q+.14*pat-.23*j);h+=p*.16+q*.10-.39*j
    if i==1:
        t=sat((pat+.19*cloud(5)-.095)*4);c=mix(rgb([83,89,87],.96+.17*pat+.053*g),rgb([144,79,43],.9+.21*pat+.082*g),t);h+=.14*s+.05*g+.23*t
    if i==2:
        c=rgb([114,114,108],.95+.19*pat+.06*g);h+=.12*g+.17*s
    if i==3:
        d=np.hypot(x-.52,y-.46);theta=np.arctan2(x-.52,y-.46);ring=np.sin((d+.012*a+.003*b)*230.);splits=sat((np.sin(15*theta+.15*a)-.976)*80)*sat(5*(d-.25));c=rgb([183,143,95],.88+.12*pat+.069*ring-.31*splits-.26*(d>.417));h+=.16*ring-.47*splits
    if i==4:
        t=np.cos((x+a*.007)*72*np.pi)*np.cos(y*np.pi*109);stripe=sat((np.sin(x*78)-.87)*10)+.6*sat((np.cos(y*106)-.59)*7)
        c=rgb([95,112,124],.88+.11*pat+.08*t)+rgb([53,43,30],stripe);h+=t*.21
    if i==5:
        u=x*7%1-.5;v=y*9%1-.5;d=np.hypot(u,v);a=np.arctan2(v,u);flower=(d<.18+.057*np.sin(6*a))&(d>.04);twig=(abs(d-.284)<.014)|((abs(v-u)<.011)&(d>.24));c=rgb([124,56,46],.88+.17*pat+.057*g)+rgb([56,64,41],flower*.83+twig*.68);h+=.16*g
    if i==6:
        vein=sat((.015-abs(x-.5))*68)+.52*sat((.019-np.abs((y+.48*abs(x-.5))% .12-.06))*57);c=rgb([133,146,72],.78+.22*pat+.12*s+.16*vein+.21*y);h+=.34*vein
    if i==7:
        c=rgb([111,88,61],.78+.15*a+.12*b+.095*s+.093*g);h+=.24*s+.23*g+.21*b
    put(i%4*512,1024+i//4*512,c,h,1.05)
for suffix,image in zip(('base','n'),atlas):Image.fromarray(image).save(root/(suffix+'.jpg'),quality=94,subsampling=0)
