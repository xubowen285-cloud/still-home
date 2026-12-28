"""Generate the original printed parts, painted plastics and perforated grille."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np
import math,random
D=Path(__file__).resolve().parent
rnd=random.Random(79);rng=np.random.default_rng(168)
W=2048
im=Image.new('RGB',(W,W),'#221f1b');draw=ImageDraw.Draw(im)
cream='#f2deb0';dark='#231f1c';red='#cf4325';gold='#d49b50'
def font(f,n):return ImageFont.truetype('C:/Windows/Fonts/'+f,n)
def txt(x,y,t,n,c=cream,f='ARIALNB.TTF',anchor='mm'):
    draw.text((x,y),t,font=font(f,n),fill=c,anchor=anchor)
def line(a,b,c=cream,w=2):draw.line((a,b),fill=c,width=w)
def box(a,c,r=0):draw.rounded_rectangle(a,r,fill=c)
def noise(w,h,grid):return np.asarray(Image.fromarray(rng.normal(0,1,(grid,grid)).astype('f')).resize((w,h),Image.Resampling.BICUBIC))
# Perforations, cone, fabric backing and pressed edges of the speaker grille.
y,x=np.mgrid[:1024,:1024].astype('f');x-=512;y-=512;r=np.hypot(x,y)
u=(x+np.floor((y+6)/12)%2*7+7)%14-7;v=(y+6)%12-6;d=np.hypot(u,v)
a=49-12*y/512+6*noise(1024,1024,12)+3*noise(1024,1024,85)
b=13+16*np.exp(-((r-397)/27)**2)+11*np.exp(-((r-167)/19)**2)+5*np.exp(-((r-279)/65)**2)+6*(r>452)
a=np.where(d<5,b,a)+np.exp(-((d-5)/.8)**2)*v*5
a*=np.clip((510-r)/32,.3,1)
im.paste(Image.fromarray(np.clip(a[:,:,None]*[1.02,1,.95],0,255).astype('uint8')),(0,0))
# Radio dial, wavelength bands and meter.
box((6,1030,1340,1338),'#191c1a');box((26,1044,1319,1326),'#272821')
for i,(band,unit,nums,col) in enumerate([('FM','MHz','88 90 92 94 96 98 100 102 104 106 108',cream),('MW','kHz','530 600 700 800 1000 1200 1400 1600',gold),('SW','MHz','6 7 8 9 10 11 12 13 14 15 16 18','#b3c4ae')]):
    yy=1106+86*i;txt(87,yy-10,band,40,col);txt(1253,yy-8,unit,33,col)
    line((148,yy+10),(1193,yy+10),col,2);nums=nums.split()
    for j in range((len(nums)-1)*10+1):
        xx=165+j*1008/(len(nums)-1)/10;line((xx,yy+10),(xx,yy-(14 if j%10==0 else 6 if j%5==0 else 0)),col,2)
        if j%10==0:txt(xx,yy-32,nums[j//10],31,col)
box((1362,1030,1778,1338),'#d6bd87');box((1376,1045,1763,1320),'#ebd5a1',8)
for i in range(41):
    t=(i-20)*.03;xx=1570+290*math.sin(t);yy=1410-290*math.cos(t);h=26 if i%5==0 else 13
    line((xx,yy),(xx-h*math.sin(t),yy+h*math.cos(t)),dark if i<30 else red,4)
    if i%5==0:txt(xx+15*math.sin(t),yy-20*math.cos(t),['20','10','7','5','3','1','0','2','3'][i//5],26,dark)
txt(1570,1216,'VU',45,dark);txt(1570,1266,'BATTERY   /   LEVEL',21,dark)
line((1570,1316),(1464,1136),'#912710',6);box((1515,1301,1625,1334),dark,15)
# Paper label on a compact cassette, uneven pen lettering.
box((6,1350,1030,1842),'#282321');box((18,1362,1018,1830),'#c0a472',52);box((26,1370,1010,1822),'#e7d5ae',45)
for i,col in enumerate(['#e89f33','#d3552c','#8e2719']):box((26,1488+i*22,1010,1509+i*22),col)
box((62,1390,146,1475),dark,6);txt(104,1430,'A',69,cream,'arialbd.ttf');line((176,1466),(952,1466),'#948061',2)
for i,ch in enumerate('回 家  '):txt(247+i*55,1421+rnd.randint(-4,4),ch,84,'#243246','STXINGKA.TTF')
txt(746,1428,'98.  7.  15',62,'#233043','STXINGKA.TTF');box((117,1541,919,1748),dark,101)
txt(144,1782,'NORMAL',37,dark);txt(519,1781,'TYPE I      •      LOW NOISE',32,dark);txt(909,1782,'C–60',50,dark,'arialbi.ttf')
# Insignia, badge and the fine legends below the lid.
box((1050,1352,1600,1512),'#211d19');txt(1180,1429,'春声',106,cream,'STXINGKA.TTF');txt(1452,1430,'CS-802',64,cream,'arialbi.ttf')
box((1050,1526,2030,1612),'#22201d');txt(1540,1569,'A U T O   S T O P      /      C A S S E T T E    R E C O R D E R',31,cream)
box((1050,1632,2030,1730),'#221e19');txt(1540,1680,'三 波 段 收 录 机    /    FM   MW   SW',40,cream,'simhei.ttf')
# Transport key caps and back sticker.
for i in range(6):
    xx=1048+i*165;box((xx,1750,xx+154,1904),('#9d2c1b' if i==0 else '#2c2925'));cx=xx+77
    if i==0:draw.ellipse((cx-26,1800,cx+26,1852),fill=cream)
    if i in [1,2,3]:
        s=-1 if i==2 else 1
        for k in ([0] if i==1 else [-21,21]):
            a=cx+k;draw.polygon([(a-19*s,1799),(a+21*s,1826),(a-19*s,1853)],fill=cream)
    if i==4:box((cx-25,1801,cx+25,1851),cream)
    if i==5:
        for dx in [-16,16]:box((cx+dx-9,1800,cx+dx+9,1852),cream)
box((10,1860,1020,2038),'#b7a57f');txt(515,1905,'春 声   CS-802 型     便 携 式 收 录 机',46,dark,'simhei.ttf');txt(515,1984,'AC  220 V   ~   50 Hz      /      DC  6 V       NO.  94110568',39,dark)
# Swatches with fine, directional scuffs. More ageing on exposed edges.
colors=['#922e20','#2a2926','#111010','#b6a78c','#dfcc9f','#6f5840','#57554e','#a54421','#d7b16b']
for i,c in enumerate(colors):
    x=1032+(i%3)*338;y=(i//3)*338;box((x,y,x+335,y+335),c)
    for j in range(150):
        xx=x+rnd.randrange(12,320);yy=y+rnd.randrange(12,320);v=rnd.choice([-18,17,9,11,12,-12]);rgb=tuple(max(0,min(255,k+v)) for k in im.getpixel((xx,yy)))
        line((xx,yy),(xx+rnd.randrange(-9,10),yy+rnd.randrange(-4,5)),rgb,1)
for i in range(5800):
    x=rnd.randrange(W);y=rnd.randrange(W); a=rnd.uniform(-.48,.81);col=tuple(max(0,min(255,int(k*(1+a)+10*a))) for k in im.getpixel((x,y)))
    line((x,y),(x+rnd.randrange(1,9),y+rnd.randrange(-3,4)),col,1)
arr=np.array(im).astype('f');arr*=1+(.048*noise(W,W,27)+.025*noise(W,W,114)+.02*noise(W,W,377))[:,:,None];arr+=rng.normal(0,4,(W,W,1));Image.fromarray(np.clip(arr,0,255).astype('uint8')).save(D/'chunsheng.jpg',quality=94,subsampling=0)
