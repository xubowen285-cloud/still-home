"""Bake the child's sleeping pose from the project's MakeHuman CC0 source.
Run with the same numpy/scipy environment as art/src/people. No downloads.
"""
import json
import sys
from pathlib import Path
from tempfile import gettempdir
import numpy as np
from scipy.spatial.transform import Rotation

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'art' / 'src' / 'people'))
from base import Human, Rig, obj

h = Human(False)
r = Rig(h)
parts = {}

def save(name, p, q, uv=None, morph=None):
    q = np.asarray(q)
    f = np.concatenate((q[:, [0,1,2]], q[:, [2,3,0]]))
    def data(v):
        n = np.zeros_like(v)
        a,b,c = v[f].transpose(1,0,2)
        normals = np.cross(b-a, c-a)
        for j in range(3):
            np.add.at(n, f[:,j], normals)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-10)
        return [v.round(6).ravel().tolist(), n.round(5).ravel().tolist()]
    parts[name] = dict(v=data(p), indices=f[:, ::-1].ravel().tolist())
    if uv is not None:
        parts[name]['uv'] = (uv*[1,-1]+[0,1]).round(6).ravel().tolist()
    if morph is not None:
        parts[name]['morph'] = data(morph)
    print(name, len(p), 'verts', len(f), 'tris', 'span mm', np.round(np.ptp(p,axis=0)*1000,1))

def trim(source, mask):
    _, uv, fs, ids = obj(source)
    fs = np.asarray(fs)
    keep = mask[fs].all(axis=1)
    pairs = np.stack((fs[keep], np.asarray(ids)[keep]), axis=-1).reshape(-1,2)
    ix, q = np.unique(pairs, axis=0, return_inverse=True)
    return ix[:,0], q.reshape(-1,4), uv[ix[:,1]]

def child_head(v):
    # Keep cranial depth while shortening lower face and narrowing the neck.
    x,y,z = v.T
    jaw = np.clip((1.596-z)/.094,0,1)
    neck = np.clip((1.517-z)/.047,0,1)
    x = x*(.921-.092*jaw-.225*neck)
    y = (y+.033)*(.90-.143*jaw-.135*neck)-.010*neck
    z = (z-1.594)*.89+.020*jaw
    # Turn slightly toward the far side of the pillow, away from the lens.
    v = Rotation.from_euler('x', 25, degrees=True).apply(np.c_[z,y,-x])
    v += [.528,.67,.044]
    # Bend the nape down into the neckline. The original clavicle topology
    # is for a standing figure and must remain hidden during the turn.
    m = np.clip((.495-v[:,0])/.07,0,1)
    v[:,1] -= m*.037
    v[:,1] = np.minimum(v[:,1], .650 + np.maximum(0,v[:,0]-.418)*1.52)
    v[:,2] = v[:,2]*(1-.29*m)+.044*.29*m
    return v

x,y,z = r.v.T
ix,q,uv = trim('base', (z>1.391)&((abs(x)<.068)|(z>1.49)))
save('face',child_head(r.v[ix]),q,uv)
hair = h.fit('short01')
ix,q,uv = trim('short01', np.ones(len(hair),bool))
# Short, sleep-flattened nape with tufts above the ear.
locks = child_head(hair[ix]); locks[:,1] = np.maximum(.603,locks[:,1])
save('hair',locks,q,uv)

wrist = r.b['hand.L'][0]
ix,q,uv = trim('base', (x>.198)&(z<wrist[2]+.053)&(z>.5))

def fingers(amount):
    pts = r.v[ix]
    out = pts.copy()
    # Existing vertex groups give a separate weighted 3-joint chain for every digit.
    for d in range(1,6):
        m = np.eye(4)
        for joint, angle in enumerate([.16,.31,.135],1):
            bone = f'finger{d}-{joint}.L'
            anchor = r.b[bone][0]
            turn = Rotation.from_euler('y', angle*amount*(.43 if d==1 else .7+.12*d)).as_matrix()
            delta = np.eye(4)
            delta[:3,:3] = turn
            delta[:3,3] = anchor-turn@anchor
            m = m@delta
            warped = pts@m[:3,:3].T + m[:3,3]
            w = r.w[ix, r.bone_names.index(bone)]
            out += (warped-pts)*w[:,None]
    a,b,c = ((out-wrist)*[.70,.64,.613]).T
    b = b*(1-.18*np.clip(-c/.104,0,1))
    return np.c_[a,c,-b]

idle, curl = fingers(.12), fingers(1.)
near = np.linalg.norm(idle-[.016,-.014,.005],axis=1) < .025
assert np.linalg.norm((idle-curl)[near],axis=1).max() < .00025
save('hand',idle,q,uv,curl)

def grid(name, points, loop=True):
    rows, cols, _ = points.shape
    i,j = np.indices((rows-1, cols if loop else cols-1))
    n, k = i*cols+j, i*cols+(j+1)%cols
    q = np.stack([n,k,k+cols,n+cols],axis=-1).reshape(-1,4)
    save(name,points.reshape(-1,3),q)

# Dressed torso with a soft standing collar. The lower part is beneath the quilt.
a = np.linspace(0,2*np.pi,48,endpoint=False)[None,:]
def tunic(name, profile):
    x,ry,rz,y,z = np.asarray(profile).T[:,:,None]
    ripple = .0028*np.sin(13*a+36*x)+.002*np.sin(48*x+6*a)
    grid(name,np.stack([x+.003*np.sin(3*a), y+(ry+ripple)*np.cos(a), z+(rz+ripple)*np.sin(a)],axis=-1))
tunic('shirt',[
    (-.05,.062,.1,.588,.045),(.09,.064,.091,.593,.047),(.245,.070,.116,.595,.049),
    (.27,.077,.117,.597,.049),(.296,.069,.12,.596,.047),(.313,.078,.12,.595,.048),
    (.325,.075,.128,.598,.05),(.345,.078,.13,.602,.048),(.365,.077,.136,.604,.045),
    (.38,.072,.133,.608,.045),(.404,.069,.12,.613,.044),(.425,.063,.099,.619,.044),
    (.444,.057,.072,.623,.045),(.451,.047,.056,.629,.044)])
tunic('binding',[(.421,.061,.096,.62,.043),(.425,.066,.098,.623,.043),(.436,.064,.092,.626,.043),
    (.446,.063,.081,.628,.043),(.449,.057,.072,.63,.043),(.443,.044,.046,.631,.043)])
# A sewn cushion with a compressed hollow that actually follows the head.
u,a = np.mgrid[-1.:1.:55j,0.:2*np.pi:64j]; a*=64/65
p = np.clip(1-u**6,0,1)**.56
x = .59+.278*u
z = .304*p*np.sin(a)
y = .528+.096*p*np.cos(a)
y -= .03*np.exp(-((x-.52)/.112)**2-((z-.035)/.12)**2)
y += .005*np.sin(z*74+u*9)*np.sin(x*60+z*22)*p
grid('pillow',np.stack([x,y,z],axis=-1))
# Thin summer quilt including a folded facing, stitched edge and a soft overhang.
u,v = np.mgrid[0:1:107j,-1:1:83j]
x = -.835+u*(1.111+.023*np.sin(4*v)+.012*np.cos(7*v))
z = v*.424
roll = np.clip((abs(v)-.885)/.115,0,1)
z -= np.sign(v)*.034*roll**2
thighs = .082*np.exp(-((x+.205)/.32)**4-((z-.015)/.156)**2)
body = .139*np.exp(-((x-.18)/.365)**4-((z-.051)/.174)**2)
feet = .058*np.exp(-((x+.478)/.139)**2-((z-.006)/.131)**2)
y = .557+np.maximum(thighs+feet,body) + .021*np.exp(-((u-.984)/.026)**2)
y += .007*np.cos(v*15+x*35)*np.sin(v*5+x*12)+.004*np.sin(v*37-x*24)+.003*np.sin(v*16+x*63)
y -= (.062+.009*np.cos(x*32))*roll**2
q = np.stack([x,y,z],axis=-1)
grid('quilt',q[:-7],False)
fold = q[-8:].copy()
fold[:,:,1] += np.array([0,.009,.01,.009,.009,.008,.002,-.005])[:,None]
hem = fold[-1:].copy()
hem[:,:,1] -= .024
hem[:,:,0] -= .022
grid('hem',np.concatenate([fold,hem]),False)
# Piped canvas ticking around the mattress, including the rolled bottom edge.
x,a=np.mgrid[-.90:.90:119j,0:2*np.pi:64j]
a*=64/65
z=.383*np.sign(np.sin(a))*np.abs(np.sin(a))**.3
y=.469+.056*np.sign(np.cos(a))*np.abs(np.cos(a))**.3
z+=(.002*np.sin(36*x+5*a)+.001*np.sin(72*x-4*a))*np.sin(a)
y+=.003*np.sin(22*x+3*a)*np.sin(16*x)
grid('cot',np.stack([x,y,z],axis=-1))
Path(gettempdir(),'huijia_child_mesh.json').write_text(json.dumps(parts),encoding='utf8')


