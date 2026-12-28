// node map.cjs — CPU-only rendering with the local copy of sharp.
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict')
const sharp = require(path.join(require('node:os').homedir(),'.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/sharp'))
const read = name => fs.readFileSync(path.join(__dirname,name),'utf8')
const data=JSON.parse(read('route.json')), esc=JSON.parse(read('escape.json'))
const logs=['../../map3-loop.log','route.log','escape.log'].map(read)
for(const source of logs) for(const marker of ['PASS MAP shop in/out','PASS MAP workshop in/out','PASS MAP first east loop, breaker off/on, floor=true','PASS route=memorial']) assert(source.includes(marker))
assert(logs[2].includes('escapes=1 retries=0'))
assert.deepEqual(data.geometry,esc.geometry)
for(const {path:points} of [data,esc]){
  let length=0,maxStep=0
  for(let i=1;i<points.length;i++){
    const [x,z]=points[i], [a,b]=points[i-1]
    const ds=Math.hypot(x-a,z-b)
    maxStep=Math.max(maxStep,ds);length+=ds
    assert(Math.abs(x)<42&&z>-5&&z<62)
  }
  assert(maxStep<.08,'Unexpected discontinuity in the recorded walk')
  console.log(`${points.length} samples, ${length.toFixed(2)} m, largest step ${maxStep.toFixed(4)} m`)
}
const collisions=['../../村路碰撞/routes.log','collision.log'].map(read)
for(const source of collisions) assert(source.includes('Cover routes: 51 checks, 0 failures'))
const cross=collisions[1].split('\n').find(row=>row.startsWith('OK cross village '))
const nav=[[-35,2], ...Array.from(cross.slice(cross.indexOf('path')).matchAll(/\(([-.\d]+), [^,]+, ([-.\d]+)\)/g),m=>[+m[1],+m[2]])]
assert.deepEqual(nav.at(-1),[33,55])
const segment=esc.path.filter(([x,z,t])=>t>esc.path.find(([x,z])=>x<-2.3&&z>3&&z<4)[2]&&z>9.1)
const village=read('../../../game/village.gd')
// Headless dummy renderer does not retain MultiMesh transforms. Read the four
// pieces of road surfacing separately from the running physics geometry.
const roads=[]
for(const m of village.matchAll(/(?:for z in \[([.,\d]+)\]:)?_piece\(Vector3\(([\d.]+),-[\d.]+,([\d.z]+)\),Vector3\(([\d.]+),[\d.]+,([\d.]+)\),'(path|cement)'\)/g)){
  for(const z of (m[1]||m[3]).split(',')) roads.push([+m[2],+z,+m[4],+m[5]])
}
assert.equal(roads.length,4)
const trough=data.geometry.find(([group,kind,x,z,w])=>group==='Village'&&Math.abs(w-2.9)<.001)
assert(trough)
const ink='#162f36', muted='#4e666c', paper='#fffdf5', frame='#e5e9df', land='#f0efe4', line='#cfd3c7'
const green='#006c59', orange='#c34214', purple='#73569e', blue='#17589a', un='#765824', wall='#364c4f'
const svg=[`<svg xmlns="http://www.w3.org/2000/svg" width="2360" height="1570" viewBox="0 0 2360 1570"><title>第一章《回家》村路实测图</title><g font-family="Microsoft YaHei,SimHei,Noto Sans CJK SC,sans-serif">`]
const put=s=>svg.push(s)
const box=(x,y,w,h,fill,stroke='none',width=1)=>put(`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${width}"/>`)
const dot=(x,y,r,fill,stroke='none',sw=1)=>put(`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>`)
const text=(x,y,t,s=22,c=ink,a='start',b=400)=>put(`<text x="${x}" y="${y}" text-anchor="${a}" font-size="${s}" font-weight="${b}" fill="${c}">${t}</text>`)
const curve=(pts,c,sw=2,dash='')=>put(`<polyline points="${pts.map(([x,y])=>`${x.toFixed(2)},${y.toFixed(2)}`).join(' ')}" stroke="${c}" stroke-width="${sw}" ${dash?`stroke-dasharray="${dash}"`:''} stroke-linecap="round" stroke-linejoin="round" fill="none"/>`)
const rule=(x,y,u,v,c=ink,w=1)=>curve([[x,y],[u,v]],c,w)
function tag(x,y,t,col=ink,size=23){
 const w=Array.from(t).reduce((acc,k)=>acc+(k.charCodeAt(0)<128?.58:1),0)*size+22
 box(x-w/2,y-size*.82,w,size*1.65,paper)
 text(x,y+size*.34,t,size,col,'middle',650)
}
function scale(x,y,m,px){
 for(let i=0;i<2;i++) box(x+i*px/2,y,px/2,10,i===0?ink:paper,ink,1.5)
 text(x,y+37,'0',18);text(x+px,y+37,`${m} 米`,18,ink,'end')
}
const map={x:100,y:222,s:17,l:-42,t:-5,r:42,b:62}, inset={x:1630,y:222,s:40,l:-8,t:-5,r:8,b:13}
function model(cfg,id){
 const {x,y,s,l,t,r,b}=cfg, detail=cfg===inset, w=(r-l)*s,h=(b-t)*s
 const at=([u,v])=>[x+(u-l)*s,y+(v-t)*s]
 const area=(cx,cz,w,h,c)=>box(...at([cx-w/2,cz-h/2]),w*s,h*s,c)
 const trail=(list,c,sw,dash='')=>curve(list.map(at),c,sw,dash)
 const call=(point,u,v,msg,color=ink,sz=22)=>{
    const p=at(point),p2=at([u,v]);curve([p,[p2[0],p[1]],p2],color,1.8)
    dot(...p,4.6,color,paper,1.4);tag(...p2,msg,color,sz)
 }
 put(`<defs><clipPath id="${id}"><rect x="${x}" y="${y}" width="${w}" height="${h}"/></clipPath></defs><g clip-path="url(#${id})">`)
 box(x,y,w,h,land)
 for(const road of roads)area(...road,'#dfd4bd')
 for(let u=detail?-8:-40;u<r;u+=detail?2:10)trail([[u,t],[u,b]],line,1)
 for(let v=detail?-4:0;v<b;v+=detail?2:10)trail([[l,v],[r,v]],line,1)
 for(const [cx,cz,w,h,open] of data.buildings)area(cx,cz,w,h,open?'#c4dfd5':'#b5bcb5')
 area(-3.42,53,2.4,5.12,'#ccd4c6')
 area(0,-1.94,8.06,6.02,'#d6ddd7')
 area(-3.5,3.25,3.19,4.72,'#d6ddd7')
 for(const [group,kind,cx,cz,dx,dz,top] of data.geometry){
   if(group==='GateClosed'||top<.22)continue
   if(kind==='round')dot(...at([cx,cz]),Math.max(dx*s*.5,2),group==='Village'&&top<3?'#54765b':wall)
   else area(cx,cz,dx,dz,top>1.7?wall:'#718580')
 }
 if(!detail)trail(nav,purple,3.7,'10 9')
 if(detail){
   trail([[0,3.86],[4.2,3.86],[4.23885,1.25834],[6.0788,1.25]],blue,3.4,'6 6')
   trail([[-6.48,9.75],[6.48,9.75]],blue,3.4,'6 6')
 }
 for(const [points,col] of [[data.path,green],[segment,orange]]){
   trail(points,paper,detail?10:8);trail(points,col,detail?6:4.8)
 }
 if(!detail){
   for(const p of [[0,55],[7.5,36.68],[-9,17.54],[0,-1.84],[-2.42,3.24],[1.88,9.63]] )dot(...at(p),6,green,paper,2)
   trail([[-8,-5],[8,-5],[8,13],[-8,13],[-8,-5]],green,2.2,'8 7')
   call([-.3,-2],-12,-2.9,'旧宅与东巷回环  ↗',green)
   call([6.04,4.51],14,6.4,'东巷 · 已走',green)
   call([-9,17.54],-20,15.2,'修车铺 · 进出',green)
   call([7.5,36.68],17.7,33.5,'便民商店 · 进出',green)
   call([-3,34],-18,33.6,'老槐树')
   call(data.notice,-15.6,55,'公交站 · 站牌未读',un)
   call(data.entrance,9.5,58.6,'村口起点  (0, 55)',green)
   call([0,61.644],-14,60.3,'南挡墙 · 阻挡实测',blue)
   call([33,55],32.3,58.6,'寻路终点',purple)
   call([-35,2],-34,5.3,'寻路起点',purple)
   tag(...at([26,30.5]),'北横街 · 东西两端未走',un,21)
   tag(...at([-26,48.5]),'南横街 · 东西两端未走',un,21)
   tag(...at([-30,36]),'西侧林地未走',muted,20)
   tag(...at([28,17]),'东侧林地未走',muted,20)
   tag(...at([29,-2.2]),'北挡墙 · 未撞测',un,21)
   dot(...at([0,61.644]),5,blue)
 }else{
   call([0,-1.8],-5.7,-2.6,'堂屋',green,20)
   call([-2.4,3.24],-5.9,2.1,'灶台',green,20)
   call([5.13,1.24],5.4,-1.7,'东墙入口',green,20)
   call([0,8.1],-2.8,7.1,'正门',green,20)
   call(data.breaker,3.51,7.2,'灯闸 · 已拉合',green,19)
   call(trough.slice(2,4),-5.9,10.8,'砖水槽',ink,20)
   call([-3.28,11.58],-5.25,12.35,'关门后躲藏',orange,20)
   call(data.lane,2.74,2.65,'巷牌未读',un,18)
   dot(...at(data.breaker),6,green,paper,2)
   tag(...at([3.3,5.44]),'菜畦',ink,18)
 }
 put('</g>')
 box(x,y,w,h,'none',ink,2)
 for(const u of detail?[-8,-4,0,4,8]:[-42,-30,-20,-10,0,10,20,30,42])text(at([u,t])[0],y-15,String(u),19,muted,'middle')
 for(const v of detail?[-5,0,5,10,13]:[-5,0,10,20,30,40,50,62])text(x-14,at([l,v])[1]+6,String(v),19,muted,'end')
}
box(0,0,2360,1570,'#fbfaf4')
box(0,0,2360,116,ink)
text(92,75,'第一章《回家》   村路实测图',45,paper,'start',700)
text(2268,72,'0.2.3    /    Godot 4.5.1    /    无头物理测试',25,frame,'end')
text(100,166,'全村  ·  84 × 67 米',27,ink,'start',700)
text(1528,166,'世界坐标（米）    X 向右增大    Z 向下增大',22,muted,'end')
text(1630,166,'旧宅放大  ·  东巷与水槽',27,ink,'start',700)
model(map,'all');model(inset,'detail')
scale(2100,972,4,160)
text(1630,1004,'怎样读这张图',27,ink,'start',700)
const legend=[
 [green,'普通路线，含商店、修车铺和东巷回环',''],
 [orange,'追逐时另走的水槽支路，成功脱身',''],
 [blue,'独立碰撞测试，未作剧情实走判定','6 6'],
 [purple,`仅寻路计算，跨村 ${cross.split(' ')[3]} 米`,'10 9']
]
legend.forEach(([color,msg,dash],i)=>{const y=1050+i*52;curve([[1630,y],[1714,y]],color,5,dash);text(1740,y+8,msg,23)})
box(1630,1242,36,25,wall);text(1680,1263,'碰撞体',22)
box(1810,1242,36,25,'#b5bcb5');text(1860,1263,'闭门房屋',22)
box(2035,1242,36,25,'#dfd4bd');text(2085,1263,'铺装道路',22)
text(1630,1317,'实线来自游戏角色的脚点采样，含往返重叠。',22,muted)
text(1630,1356,'空白地面、巷牌和站牌互动均未逐点验收。',22,muted)
scale(100,1400,20,340)
text(1528,1424,'主图 1 米 = 17 单位     /     详图 1 米 = 40 单位',21,muted,'end')
rule(96,1470,2270,1470,'#b4beb7',2)
text(100,1525,'围墙中心线   X = ±42 米     Z = −5 至 62 米       |       东墙入口净宽 1.30 米       |       西、东、北外墙未逐段撞测',23,ink)
text(2268,1525,'关卡复核     01 / 01',22,muted,'end')
put('</g></svg>')
const doc=svg.join('\n')
fs.writeFileSync(path.join(__dirname,'第一章村路.svg'),doc)
sharp(Buffer.from(doc)).png().toFile(path.join(__dirname,'第一章村路.png')).then(info=>console.log(info.width,info.height))
