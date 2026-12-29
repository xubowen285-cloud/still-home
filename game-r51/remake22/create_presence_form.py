"""Original Still Home project-only matte human silhouette.
Uses the actual authored clothed human rest geometry (natural lowered arms), not an external actor likeness.
Static simplified silhouette only: no textures, face render detail, rig, or imported music.
"""
from pathlib import Path
import hashlib,json,struct,sys,math,numpy as np
P=Path(__file__).resolve();repo=P.parents[2]
sys.path.insert(0,str(repo/'tools/remake/asset_modules/sink_glaze'))
from inspect_native_components import access,world_transform
source=repo/'game/assets/grandma.glb';raw=source.read_bytes()
magic,version,total=struct.unpack_from('<4sII',raw,0);assert magic==b'glTF'and version==2 and total==len(raw)
n,t=struct.unpack_from('<II',raw,12);assert t==0x4e4f534a
j=json.loads(raw[20:20+n]);off=20+n;size,t=struct.unpack_from('<II',raw,off);assert t==0x004e4942
buf=raw[off+8:off+8+size];assert len(buf)==size
names=['grandma_face_neck','grandma_hands','Inner hair volume','Inner hair volume.001','Low tucked chignon','Cotton jacket','Quilted sleeve.R','Quilted sleeve.L','Twill trousers.R','Twill trousers.L','Cloth shoe.R','Cloth shoe.L']
V=[];F=[];rows=[];offset=0
for name in names:
 i=next(i for i,n in enumerate(j['nodes'])if n.get('name')==name and 'mesh'in n)
 n=j['nodes'][i];m=world_transform(j,i)
 for p in j['meshes'][n['mesh']]['primitives']:
  xyz=access(j,[buf],p['attributes']['POSITION']);idx=access(j,[buf],p['indices']).reshape(-1,3).astype(np.int64)
  w=xyz@m[:3,:3].T+m[:3,3]
  V.append(w);F.append(idx+offset);offset+=len(w)
  rows.append({'source_node':name,'source_vertices':len(w),'source_triangles':len(idx)})
v=np.concatenate(V);f=np.concatenate(F);assert len(v)>1000 and (f>=0).all()and f.max()<len(v)
original_bounds=np.array([v.min(0),v.max(0)])
# Ground the actual measured source foot plane; retain exact authored pose and size.
v[:,1]-=original_bounds[0,1]
STEP=.004
keys=np.rint(v/STEP).astype(np.int64);u,inv=np.unique(keys,axis=0,return_inverse=True)
count=np.bincount(inv);cluster=np.zeros((len(u),3),dtype=np.float64)
np.add.at(cluster,inv,v);cluster/=count[:,None]
max_shift=float(np.linalg.norm(cluster[inv]-v,axis=1).max())
assert max_shift<.007
f2=inv[f];good=(f2[:,0]!=f2[:,1])&(f2[:,1]!=f2[:,2])&(f2[:,2]!=f2[:,0]);f2=f2[good]
# Drop degenerate-area and duplicate triangles from the merged silhouette.
cross=np.cross(cluster[f2[:,1]]-cluster[f2[:,0]],cluster[f2[:,2]]-cluster[f2[:,0]])
f2=f2[np.linalg.norm(cross,axis=1)>1e-10]
key=np.sort(f2,axis=1);_,ii=np.unique(key,axis=0,return_index=True);f2=f2[np.sort(ii)]
used=np.unique(f2);remap=np.full(len(cluster),-1,dtype=np.int64);remap[used]=np.arange(len(used));cluster=cluster[used];f2=remap[f2]
norm=np.zeros_like(cluster);cross=np.cross(cluster[f2[:,1]]-cluster[f2[:,0]],cluster[f2[:,2]]-cluster[f2[:,0]])
for q in range(3):np.add.at(norm,f2[:,q],cross)
len_n=np.linalg.norm(norm,axis=1);norm[len_n>1e-10]/=len_n[len_n>1e-10,None];norm[len_n<=1e-10]=[0,1,0]
xyz=cluster.astype('<f4');nn=norm.astype('<f4');ids=f2.astype('<u4').ravel()
chunks=[xyz.tobytes(),nn.tobytes(),ids.tobytes()];binary=b''.join(chunks);offsets=[0,len(chunks[0]),len(chunks[0])+len(chunks[1])]
doc={'asset':{'version':'2.0','generator':'Still Home original mesh silhouette, deterministic 4mm bounded clustering'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':'R22_UnknownStandingForm','mesh':0}],'meshes':[{'name':'Original_clothed_rest_pose_silhouette','primitives':[{'attributes':{'POSITION':0,'NORMAL':1},'indices':2,'material':0}]}],'materials':[{'name':'Unidentified_dark_matte_cloth','doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':[.011,.010,.009,1.0],'roughnessFactor':.92,'metallicFactor':0.0}}],'buffers':[{'byteLength':len(binary)}],'bufferViews':[{'buffer':0,'byteOffset':o,'byteLength':len(c),'target':34962 if i<2 else 34963}for i,(o,c)in enumerate(zip(offsets,chunks))],'accessors':[{'bufferView':0,'componentType':5126,'count':len(xyz),'type':'VEC3','min':xyz.min(0).tolist(),'max':xyz.max(0).tolist()},{'bufferView':1,'componentType':5126,'count':len(xyz),'type':'VEC3'},{'bufferView':2,'componentType':5125,'count':len(ids),'type':'SCALAR','min':[int(ids.min())],'max':[int(ids.max())]}]}
a=json.dumps(doc,separators=(',',':')).encode();a+=b' '*((-len(a))%4);binary+=b'\0'*((-len(binary))%4)
out=P.parent/'presence_form.glb';out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(a)+8+len(binary))+struct.pack('<II',len(a),0x4e4f534a)+a+struct.pack('<II',len(binary),0x004e4942)+binary)
report={'scope':'Original Still Home project-only clothed authored source geometry, unidentifiable dark human silhouette. No claim actual grandmother/face. No textures or external source. Approximate static render proxy; actual backlight/occlusion and fright acceptance requires native GPU.','source_sha256':hashlib.sha256(raw).hexdigest(),'source_bytes':len(raw),'source_components':rows,'source_vertices':len(v),'source_triangles':len(f),'silhouette_vertices':len(xyz),'silhouette_triangles':len(f2),'cluster_step_m':STEP,'max_actual_vertex_shift_m':max_shift,'original_world_bounds_m':original_bounds.tolist(),'grounded_silhouette_bounds_m':[xyz.min(0).tolist(),xyz.max(0).tolist()],'glb_bytes':out.stat().st_size,'glb_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'source_pose':'Authored rest: both arms lowered, clothed, foot ground. Source skin is not animated in this silhouette proxy.'}
(P.parent/'presence_form_source.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items()if k!='source_components'},indent=2))
