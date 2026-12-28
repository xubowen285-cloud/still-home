"""Bake albedo, tangent normals and roughness on sculpted head UVs. Units mm."""
from surfaces import T,QA,put,np,Image,gaussian_filter
from base import root
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import map_coordinates

def ramp(v):
    v=np.clip(v,0,1)
    return v*v*(3.-2*v)

def bake(hero=False):
    uv=np.load(QA/('hero_uv.npz' if hero else 'head_uv.npz')); w=uv['world']*1000; n=uv['normal']; mask=w[...,1]<(-38 if hero else -72)
    x,y,z=w[mask].T
    source='hero_skin' if hero else 'grandma_skin'
    dest='hero_detail' if hero else 'elder'
    tex=np.array(Image.open(root/('hero_reference.png' if hero else 'elder_reference.png')).convert('RGB'),np.float32)
    # Sculpt landmarks at the vermilion border, eyelid loops, ala, tear duct and zygoma.
    marks=[(0,1510,638,31),(0,1460,636,341),(0,1427,638,570),(0,1392,642,749),(0,1382,643,838),(0,1369,638,932),(0,1364,638,966),(0,1356,638,1004),(0,1329,635,1170)]
    for s in (-1,1):
        for i,j,u,v in [(42,1490,264,215),(60,1450,334,437),(59,1410,347,680),(54,1383,344,811),(43,1354,307,989),(24,1334,171,1127),(17,1443,92,458),(35,1446,212,440),(15,1426,119,585),(27,1430,174,557),(28,1424,175,588),(37,1425,233,577),(45,1424,279,598),(29,1415,185,652),(13,1384,83,807),(18,1385,120,796),(11,1364,66,964),(18,1362,123,966),(25,1361,160,987),(30,1377,168,866)]:
            marks.append((s*i,j+s*(.8 if j>1410 else 1),638+s*u,v))
    if hero:
        marks=[(0,1675,635,133),(0,1620,635,423),(0,1595,635,550),(0,1557,635,731),(0,1545,635,804),(0,1530,635,875),(0,1520,635,930),(0,1510,635,984),(0,1479,635,1185)]
        for s in (-1,1):
            for i,j,u,v in [(44,1650,236,275),(60,1610,323,473),(61,1580,336,650),(57,1545,327,805),(52,1510,304,986),(24,1487,156,1138),(14,1611,74,460),(34,1614,182,446),(49,1609,285,467),(19,1592,96,561),(31,1599,161,529),(31,1590,163,576),(42,1595,238,554),(15,1551,91,762),(9,1548,58,785),(20,1520,121,938),(11,1521,70,929)]:
                marks.append((s*i,j,635+s*u,v))
    points=np.array(marks); spline=RBFInterpolator(points[:,:2],points[:,2:],smoothing=3)
    u,v=spline(np.c_[x,z]).T
    # Eyes are separate moving geometry. Guard the inner lids from projection spill.
    side=np.sign(u-638);dist=np.abs(u-638)-175
    edge=np.sqrt(np.maximum(0,1-(dist/67)**2));d=v-571-.0025*dist**2
    v+=np.sign(d)*np.maximum(0,24*edge-np.abs(d))*ramp((69-np.abs(dist))/11)
    if hero:
        u,v=spline(np.c_[x,z]).T
        dist=np.abs(u-635)-162
        edge=np.sqrt(np.maximum(0,1-(dist/75)**2));d=v-550+.055*dist
        v+=np.sign(d)*np.maximum(0,27*edge-np.abs(d))*ramp((78-np.abs(dist))/10)
    albedo=np.column_stack([map_coordinates(c,[v,u],order=1,mode='nearest') for c in tex.transpose(2,0,1)])
    albedo*=np.array([.94,.915,.918]); albedo+=np.array([0,1,3])
    ink=np.abs(u-638)
    a=ramp((-y-82)/24)*ramp((z-1316)/23)*ramp((1493-z)/16)*ramp((380-ink-.003*np.maximum(420-v,0)**2-.29*np.maximum(v-761,0))/73)
    a*=ramp((1125-v+65*ramp((214-ink)/125))/88)
    if hero:
        a=ramp((-y-55)/26)*ramp((z-1468)/22)*ramp((1665-z)/14)*ramp((371-ink-.0018*np.maximum(440-v,0)**2-.18*np.maximum(v-860,0))/79)
        a*=ramp((1170-v+52*ramp((210-ink)/121))/82)
    # Local normal contribution along the facial UV chart, decreasing into the scalp.
    base=np.array(Image.open(T/(source+'.png')),np.float32);base*=np.array([1.,1.033,1.066]);base[mask]+=((albedo-base[mask])*a[:,None]).astype('f')
    zone=np.zeros(base.shape[:2],np.float32);zone[mask]=a
    val=base.mean(2); contrast=val-gaussian_filter(val,3.5)
    h=gaussian_filter(np.clip(contrast,-27,26)*.016,.58);dy,dx=np.gradient(h)
    original=np.array(Image.open(T/(source+'_normal.png')),np.float32)/127.5-1
    tangent=np.stack((-dx,dy,np.ones_like(dx)),axis=-1);tangent/=np.linalg.norm(tangent,axis=2)[:,:,None]
    normal=original+(tangent-original)*zone[:,:,None];orm=np.array(Image.open(T/(source+'_orm.png')),np.float32)
    orm[...,1]+=(np.clip(164-contrast*.65,135,197)-orm[...,1])*zone
    put(dest+'_normal',127.5+127.5*normal);put(dest+'_orm',orm);put(dest,base)
if __name__=='__main__':
    import sys
    bake('--hero' in sys.argv)
