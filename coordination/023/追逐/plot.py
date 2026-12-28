"""Make a self-contained SVG from one completed, integrated, headless run. Standard library only."""
from pathlib import Path
import csv, sys, xml.etree.ElementTree as ET
from collections import defaultdict
base = Path(__file__).resolve().parent / sys.argv[1]
logs = (base/'events.log').read_text(encoding='utf-8')
assert 'DONE failures=0' in logs and 'PREVIEW' not in logs and 'chase_override=0.0' in logs
cases = defaultdict(list)
with (base/'curve.csv').open(encoding='utf-8',newline='') as src:
    for row in csv.DictReader(src):
        assert None not in row and row['tired'] in ('true','false')
        case = row['case']
        if row['stage']=='reaction' or cases[case]: cases[case].append(row)
assert all(cases[c] for c in ('hold','split','budget','road','west','east'))
svg = ET.Element('svg', xmlns='http://www.w3.org/2000/svg',width='1140',height='940', viewBox='0 0 1140 940')
def add(tag,**attr):return ET.SubElement(svg,tag,{k.replace('_','-'):str(v) for k,v in attr.items()})
def text(x,y,s,size=16,c='#334453',anchor='start',weight=400):
    add('text',x=x,y=y,font_family='Microsoft YaHei, sans-serif',font_size=size,fill=c,text_anchor=anchor,font_weight=weight).text=s
def line(x,y,a,b,c='#d8dfe2',w=1,dashes='none'):
    add('line',x1=x,y1=y,x2=a,y2=b,stroke=c,stroke_width=w,stroke_dasharray=dashes)
add('rect',width=1140,height=940,fill='#fcfbf7')
text(54,55,'第一章  /  秘密通话后的追逐',29,'#182f37',weight=700)
text(54,88,'横轴从被发现时开始计时，单位为秒。曲线止于被抓或解除警戒。沿村路直行时，玩家到 z = 50 后松开方向键。')
series=[('hold','持续跑','#b04428'),('split','跑 3 秒、走 3 秒','#175b98'),('budget','跑 2.5 秒、走 4.5 秒','#008168'),('road','全程走','#6d5e76')]
def pane(y,header,field,maximum,step,items):
    text(54,y,header,19,'#182f37',weight=700)
    x=314
    for name,title,color in items:
        line(x,y-6,x+22,y-6,color,3);text(x+29,y,title,15,color);x+=len(title)*12+64
    x0=98; w=980; y0=y+190; h=159
    def X(t):return x0+w*float(t)/24
    def Y(v):return y0-h*float(v)/maximum
    for i in range(0,maximum+1,step):
        line(x0,Y(i),x0+w,Y(i));text(x0-14,Y(i)+5,str(i),14,anchor='end')
    for i in range(0,25,2):
        line(X(i),y0-h,X(i),y0,'#e3e8eb');text(X(i),y0+23,str(i),14,anchor='middle')
    if field=='gap':
        line(x0,Y(10),x0+w,Y(10),'#a0917b',1.5,'5,4');text(x0+w-6,Y(10)-6,'警戒视距 10 m',13,'#736856','end')
    for name,title,color in items:
        pts=[]
        for r in cases[name]:
            if float(r['t'])>24 or r['stage']=='redial':break
            pts.append((X(r['t']),Y(r[field])))
        add('polyline',points=' '.join(f'{a:.1f},{b:.1f}' for a,b in pts),fill='none',stroke=color,stroke_width=2.6,stroke_linejoin='round')
        add('circle',cx=pts[-1][0],cy=pts[-1][1],r=4,fill=color)
pane(138,'体力  /  100 点','stamina',100,25,series)
pane(402,'沿村路直行的间距  /  m','gap',35,7,series)
pane(666,'关门后两处藏点的间距  /  m','gap',15,3,[('west','西侧水槽后蹲下','#008168'),('east','东侧墙外蹲下','#b04428')])
text(54,918,'间距为两人脚点的直线距离。10 米以内还需通过朝向和遮挡判定。数据取自 '+base.name+'/curve.csv。',15)
ET.ElementTree(svg).write(base/'curves.svg',encoding='utf-8',xml_declaration=True)
ET.parse(base/'curves.svg')
for name,rows in cases.items():
    if not rows:continue
    print(name, 'samples',len(rows),'low',min(float(r['stamina']) for r in rows),'max gap',max(float(r['gap']) for r in rows),' '.join(r['mode']+'@'+r['t'] for i,r in enumerate(rows) if i==0 or r['mode']!=rows[i-1]['mode']))

