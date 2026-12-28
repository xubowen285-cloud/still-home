"""Build the dawn driver from the local CC0 character kit. Never touch the hero outputs."""
import sys
from pathlib import Path
import numpy as np

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'art/src/people'))
import build as b
import bpy

OUT = ROOT / 'qa/父亲专项'
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(1971)

def points(o):
    return np.array([v.co for v in o.data.vertices]) * 1000

def write(dst, arr):
    dst.foreach_set('co', np.ascontiguousarray(arr / 1000, dtype='f').ravel())

def sculpt(o, a):
    write(o.data.vertices, a)
    o.data.update()

def colors(o, rgb):
    layer = o.data.color_attributes.new(name='Patina', type='FLOAT_COLOR', domain='POINT')
    layer.data.foreach_set('color', np.column_stack((rgb, np.ones(len(rgb)))).astype('f').ravel())
    t = o.active_material.node_tree
    tint = t.nodes.new('ShaderNodeVertexColor')
    tint.layer_name = 'Patina'
    bs = t.nodes['Principled BSDF'].inputs['Base Color']
    if bs.is_linked:
        node = t.nodes.new('ShaderNodeMixRGB')
        node.blend_type='MULTIPLY'
        node.inputs[0].default_value=1
        t.links.new(bs.links[0].from_socket, node.inputs[1])
        t.links.new(tint.outputs[0], node.inputs[2])
        t.links.new(node.outputs[0], bs)
    else:
        t.links.new(tint.outputs[0],bs)

def g(x, width):
    return np.exp(-(x/width)**2)

def sat(x):
    return np.clip(x,0,1)

def morph(o, name, a):
    if o.data.shape_keys is None:
        o.shape_key_add(name='Basis')
    write(o.shape_key_add(name=name).data,a)

def face(o):
    v = points(o)
    x,y,z = v.T.copy()
    a = abs(x)
    front = sat((-y-60)/55)
    # Fuller jowls, a flatter projecting chin, elongated lobes, thinning upper cheeks.
    jaw = g(a-48,29)*g(z-1526,41)*sat((-y-7)/70)
    cheek = g(a-48,20)*g(z-1562,21)*front
    chin = g(a,32)*g(z-1498,15)*front
    ear = sat((a-70)/8)*g(y+32,37)*g(z-1550,28)
    v[:,0] += np.sign(x)*(6.7*jaw + 1.4*cheek + 1.6*ear)
    v[:,2] -= 6.6*jaw + 2.9*chin + 7.0*ear
    v[:,1] += 5.2*cheek - 4.7*chin - 2.5*jaw
    # Hooded brows, wider nose bridge and tip, asymmetrical nasolabial folds.
    brow = g(a-24,22)*g(z-1610,9)*front
    nose = g(a,14)*g(z-1558,21)*front
    alar = g(a-14,6)*g(z-1550,7)*front
    sulcus = a-19-(1549-z)*.355 + .85*np.sin(z*.17+x*.1)
    fold = g(sulcus,2.4)*g(z-1534,18)*front
    eye = g(a-31,14)*g(z-1584-(a-31)**2*.013,4)*front
    bag = g(a-31,16)*g(z-1579-(a-31)**2*.014,1.7)*front
    v[:,0] += np.sign(x)*2.7*alar + .11*x*nose
    v[:,1] += -3.6*brow - 6.7*nose - 2*alar + 3.1*fold - 2.2*eye + 1.5*bag
    v[:,2] -= 3.3*nose + 2.5*g(a-26,12)*g(z-1524,11)*front
    # Rim and forehead creases, uneven bearded skin and sun exposure baked into COLOR_0.
    wrinkle = np.zeros(len(x))
    for level in (1626,1633,1640,1647):
        w = z-level + 1.2*np.sin(x*.14+level) + .42*np.sin(x*.5) - .0012*x*x
        wrinkle += g(w,1.8)*g(a,43)*front
    frown = g(a-4-.18*(z-1610),1.6)*g(z-1613,12)*front
    v[:,1] += 1.2*wrinkle + 1.25*frown
    beard = (g(a,25)*g(z-1538,6)+g(z-1499,15)*g(a,54)+g(a-61,13)*g(z-1534,36))*front
    patina = np.tile([.88,.795,.72],(len(x),1))
    patina *= (1-.29*fold-.23*bag-.15*eye-.40*wrinkle-.16*frown)[:,None]
    patina -= beard[:,None]*np.array([.31,.21,.135])*rng.uniform(.6,1.2,(len(x),1))
    patina *= rng.uniform(.94,1.0,(len(x),1))
    # Dark mouth interior even when the lips separate.
    inside = sat((y+147)/4)*sat((27-a)/9)*g(z-1522,9)
    patina *= (1-.95*inside)[:,None]
    sculpt(o,v)
    colors(o,np.clip(patina,.01,1))
    opening = sat((1521.6-z)/1.2)*sat((42-a)/21)*sat((-y-87)/43)*sat((z-1460)/33)
    talk = v.copy()
    talk[:,2] -= 7.6*opening
    talk[:,1] += 2.5*opening
    morph(o,'Speak',talk)
    blink(o)

def blink(o):
    v=points(o)
    x,y,z=v.T.copy()
    a=abs(x)
    w=sat((17-abs(a-30.5))/7)*sat((-y-128)/6)*sat((14-abs(z-1594))/7)
    v[:,2] += (1592.9+.08*(a-30)-z)*w
    v[:,1] -= 2.1*w
    morph(o,'Blink',v)

def scalp(o):
    # Derive the cap from the new head. Clip at a receded M-shaped hairline,
    # taper towards sideburns and lay short salt-and-pepper fibres along the skull.
    v=points(o)
    n=np.array([p.normal for p in o.data.vertices])
    x,y,z=v.T
    a=abs(x)
    threshold=np.interp(y,[-140,-120,-105,-93,-82,-68,-58,-40,-21,-5,12,31],
                         [1710,1696,1682,1651,1618,1586,1605,1616,1609,1594,1544,1527])
    threshold += (23*g(a-46,16) - 8*g(a,18))*sat((-y-68)/30)
    d=z-threshold
    length=sat(d/27)*4.7+1.35
    cap=v+length[:,None]*n
    verts=[]; tris=[]; indices={}
    for p in o.data.polygons:
        ids=list(p.vertices)
        if max(d[ids])<=0:continue
        poly=[]
        for i,j in zip(ids, ids[1:]+ids[:1]):
            if d[i]>0:
                if i not in indices:
                    indices[i]=len(verts); verts.append(cap[i])
                poly.append(indices[i])
            if (d[i]>0)!=(d[j]>0):
                key=tuple(sorted((i,j)))
                if key not in indices:
                    indices[key]=len(verts); verts.append(cap[i]+(cap[j]-cap[i])*d[i]/(d[i]-d[j]))
                poly.append(indices[key])
        for j in range(1,len(poly)-1):tris.append([poly[0],poly[j],poly[j+1]])
    cap=np.array(verts)
    ob=b.bind('father_crop',cap/1000,tris,b.mat('Grey at temples',rough=.81),'head')
    def greying(p):
        return sat((abs(p[:,0])-54)/18)*sat((1665-p[:,2])/55)
    colors(ob,(rng.uniform(.019,.041,len(cap))+.121*greying(cap))[:,None]*[1,.94,.90])
    tv=cap[np.array(tris)]
    normals=np.cross(tv[:,1]-tv[:,0],tv[:,2]-tv[:,0]); size=np.linalg.norm(normals,axis=1)
    k=10800
    idx=rng.choice(len(tv),k,p=size/size.sum())
    N=normals[idx]/size[idx,None]
    O=(tv[idx]*rng.dirichlet([1,1,1],k)[:,:,None]).sum(1)
    D=rng.normal([.38,1,-.69],[.28,.26,.15],(k,3))
    D-=N*(N*D).sum(1)[:,None]; D/=np.linalg.norm(D,axis=1)[:,None]
    D*=rng.uniform(3.5,10,(k,1)); high=rng.uniform(.5,2.3,(k,1))*N
    W=np.cross(D,N)*rng.uniform(.018,.037,(k,1))
    F=np.arange(k)[:,None]*5+np.array([[0,1,3,2]])
    fs=F.tolist()+(np.arange(k)[:,None]*5+np.array([[2,3,4]])).tolist()
    p=np.stack((O-W-N*.23,O+W-N*.23,O+.46*D+high-W*.55,O+.46*D+high+W*.55,O+D+.44*high),axis=1)
    hair=b.bind('father_salt_pepper',p.reshape(-1,3)/1000,fs,b.mat('Combed bristles',rough=.68),'head')
    shades=np.where(rng.random(k)<.25+.53*greying(O),rng.uniform(.10,.34,k),rng.uniform(.009,.031,k))
    colors(hair,np.repeat(shades[:,None]*[1,.96,.94],5,axis=0))

def spectacles():
    frame=b.mat('Burnished bronze',(94,79,59),rough=.37)
    frame.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=.71
    parts=[]
    def wire(curve,r):
        parts.append(b.strand('Brass',np.array(curve)/1000,r/1000,frame,'head',7))
    for s in [-1,1]:
        t=np.linspace(0,2*np.pi,53)
        f=lambda x:np.sign(x)*np.abs(x)**.67
        X=33+25.8*f(np.cos(t)); Z=1592+17.4*f(np.sin(t)); Y=-157+.13*X-.062*(Z-1592)
        wire(np.column_stack((s*X,Y,Z)),1.2)
        wire([[s*58,-149,1599],[s*64,-147,1599],[s*70,-134,1598],[s*75,-72,1597],[s*76,-43,1598],[s*77,-26,1592],[s*74,-20,1579]],1.55)
        wire([[s*10,-155,1593],[s*10,-148,1590],[s*10,-145,1585]],.8)
    wire([[-8,-156,1598],[-5,-158,1600],[0,-159,1601],[5,-158,1600],[8,-156,1598]],1.32)
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts:p.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    parts[0].name='father_reading_frames'
    parts[0].data.name=parts[0].name

def jacket():
    # Broad cotton chore coat, wind flap, inset chest pocket and ribbed high collar.
    # Keep the character kit's sleeve weights and shoulder seams for the driving IK.
    o=b.coll.objects['Wadded jacket']
    o.name='father_chore_coat'
    v=points(o); x,y,z=v.T.copy()
    core=sat((206-abs(x))/52)
    v[:,0] *= 1+.084*g(z-1130,160)*core
    v[:,1] -= 16*g(z-1110,160)*core*sat(-y/89)
    v[:,2] += 32*core*sat((1100-z)/180)
    v[:,1] += sat((abs(x)-190)/50)*3.1*np.sin(z*.105+x*.03+y*.02)
    sculpt(o,v)
    o.active_material.name='Waxed canvas'
    colors(o,np.tile([.21,.159,.099],(len(v),1))*rng.uniform(.85,1.1,(len(v),1)))
    liner=b.coll.objects['Undershirt']
    liner.name='father_lining'
    liner.active_material=b.mat('Old twill shirt',(59,53,41))
    for name,col in [('Muddy running shoes',(43,36,27)),('hero_trousers',(46,50,54))]:
        m=b.coll.objects[name]
        m.name='father_boots' if 'shoes' in name else 'father_trousers'
        m.active_material=b.mat(m.name,col)
    for obj in list(b.coll.objects):
        if obj.name.startswith('Loose thread'):
            bpy.data.objects.remove(obj,do_unlink=True)
    rib=b.mat('Rib knit',(62,57,46),rough=.93)
    t=np.linspace(0,2*np.pi,120,endpoint=False)
    def ring(r,z):
        return np.column_stack(((r+.65*np.sin(60*t+.7))*np.cos(t),-13+.93*(r+.65*np.sin(60*t+.7))*np.sin(t),z-12*np.maximum(-np.sin(t),0)**3))/1000
    b.ringmesh('father_stand_collar',[ring(r,z) for r,z in [(89,1395),(86,1439),(83,1461),(78,1464),(73,1461),(74,1415)]],rib,'chest')
    flap=b.mat('Worn canvas edge',(66,57,41))
    thread=b.mat('Piping',(85,76,53))
    brass=b.mat('Oxidized stud',(82,69,48),rough=.44)
    # Sample the front of the jacket and lining to keep the flap snug to the panel.
    from mathutils.bvhtree import BVHTree
    layers=[BVHTree.FromPolygons(points(m),[p.vertices[:] for p in m.data.polygons]) for m in [o,liner]]
    def front(x,z):
        hits=[layer.ray_cast((x,-245,z),(0,1,0))[0] for layer in layers]
        return min([h.y for h in hits if h is not None]+[-96])
    def panel(label,xs,zs,d):
        width=len(xs)
        pts=[];fs=[]
        for j,z in enumerate(zs):
            for i,x in enumerate(xs):
                y=front(x,z)-d
                if abs(x)<30:y=min(y,-np.interp(z,[1000,1100,1190,1250,1300,1360,1420],[183,188,183,165,149,127,94])-d)
                pts.append([x,y,z])
                k=j*width+i
                if i*j:fs.append([k-width-1,k-width,k,k-1])
        pts=np.array(pts)/1000
        b.bind(label,pts,fs,flap,'chest')
        return pts.reshape(-1,width,3)
    p=panel('father_wind_flap',[-20,-12,0,12,20],np.arange(1120,1341,10),4)
    b.strand('father_binding',p[:,0],.00175,thread,'chest')
    q=panel('father_breast_pocket',np.linspace(-144,-54,10),np.arange(1210,1246,7),5)
    b.strand('father_welt',q[0],.0016,thread,'chest')
    for pos in [p[j,2] for j in (2,11,20)]+[q[2,5]]:
        b.globe('father_snap',pos-[0,.002,0],(.007,.0035,.007),brass,'chest',12,8)

def fix_vertex_colors(path):
    # Blender emits a white placeholder as COLOR_0 for texture × color nodes.
    # Keep the actual patina channel on the semantic Godot reads.
    import struct, json
    blob=path.read_bytes()
    header=struct.unpack_from('<I',blob,12)[0]
    doc=json.loads(blob[20:20+header])
    for mesh in doc['meshes']:
        for primitive in mesh['primitives']:
            attr=primitive['attributes']
            if 'COLOR_1' in attr:
                assert doc['accessors'][attr['COLOR_1']]['componentType']==5123
                attr['COLOR_0']=attr.pop('COLOR_1')
    raw=json.dumps(doc,ensure_ascii=False,separators=(',',':')).encode('utf8')
    raw+=b' '*(-len(raw)%4)
    body=struct.pack('<I4s',len(raw),b'JSON')+raw+blob[20+header:]
    path.write_bytes(blob[:8]+struct.pack('<I',len(body)+12)+body)


def main():
    sys.argv.append('--cpu')
    b.setup(); b.sc.render.threads=6
    b.make_rig(False); b.body(); b.clothes(); b.finish()
    objs=b.coll.objects
    for name in ['hero_hair','hero_hairline']:
        bpy.data.objects.remove(objs[name],do_unlink=True)
    f=objs['hero_face_neck']
    hands=objs['hero_hands']
    hands.active_material=hands.active_material.copy()
    colors(hands,np.tile([.82,.72,.65],(len(hands.data.vertices),1))*rng.uniform(.83,1.03,(len(hands.data.vertices),1)))
    lashes=objs['hero_eyelashes01']
    face(f); blink(lashes); scalp(f); spectacles(); jacket()
    b.h.name=b.coll.name='father'
    for o in objs:
        o.name=o.name.replace('hero_','father_')
        o.data.name=o.name
        if o.type=='MESH':
            o.active_material.name=o.active_material.name.replace('hero_','father_')
    b.Out=OUT
    b.export()
    fix_vertex_colors(OUT/'father.glb')
    b.studio(1.53); b.sc.view_settings.exposure=-.3; b.sc.cycles.samples=5
    b.render(OUT/'driver.png',(-1.44,-3,1.54),(0,-.05,1.486),.515,590,680)
    f.data.shape_keys.key_blocks['Speak'].value=.8
    f.data.shape_keys.key_blocks['Blink'].value=1
    lashes.data.shape_keys.key_blocks['Blink'].value=1
    b.render(OUT/'facial.png',(-2.3,-1.84,1.52),(0,-.047,1.594),.305,500,500)

if __name__=='__main__':
    main()

