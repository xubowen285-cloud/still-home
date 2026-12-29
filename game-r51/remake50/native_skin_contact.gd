extends RefCounted
## Reusable exact native skinned triangle probe. No contact is inferred from
## actor origin, bone proximity, footstep, or a requested hand gesture.
const MAX_GAP:=.012
const MAX_PENETRATION:=.002
const MAX_NORMAL_DOT:=-.25
var source_cache:Dictionary={}
func reject(why:String)->Dictionary:return {"accepted":false,"reason":why}
func verified_source(path:String,expected:String)->bool:
 if expected.length()!=64 or not path.begins_with("res://") or not FileAccess.file_exists(path):return false
 if not source_cache.has(path):source_cache[path]=FileAccess.get_sha256(path)
 return source_cache[path]==expected
func bind_mesh(mesh_node:MeshInstance3D,skeleton:Skeleton3D,spec:Dictionary)->Dictionary:
 # Current native author assets use common Skeleton/mesh space. Fail closed
 # if a future importer changes this; do not silently reinterpret matrices.
 if not is_instance_valid(mesh_node) or not is_instance_valid(skeleton) or not mesh_node.mesh or not mesh_node.skin:return reject("actual native skin absent")
 if mesh_node.get_world_3d()!=skeleton.get_world_3d():return reject("different worlds")
 if not mesh_node.global_transform.is_equal_approx(skeleton.global_transform):return reject("unsupported noncommon mesh/skeleton space")
 if not verified_source(str(spec.get("source_path","")),str(spec.get("source_sha256",""))):return reject("source bytes mismatch")
 var surface:Variant=spec.get("surface")
 if not surface is int or surface<0 or surface>=mesh_node.mesh.get_surface_count():return reject("invalid surface")
 var ar:=mesh_node.mesh.surface_get_arrays(surface)
 var vertices:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=ar[Mesh.ARRAY_NORMAL];var ids:PackedInt32Array=ar[Mesh.ARRAY_INDEX];var bones:PackedInt32Array=ar[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
 if vertices.size()!=int(spec.get("vertices",-1)) or normals.size()!=vertices.size() or ids.size()!=int(spec.get("indices",-1)) or vertices.is_empty() or ids.size()%3!=0:return reject("actual topology closure mismatch")
 if bones.size()!=weights.size() or bones.size()%vertices.size()!=0:return reject("actual skin array mismatch")
 var per:=int(bones.size()/vertices.size())
 if not per in [4,8]:return reject("unsupported influence count")
 var skin:=mesh_node.skin
 var targets:Variant=spec.get("triangles")
 if not targets is Array or targets.is_empty() or targets.size()>48:return reject("bounded triangle set required")
 var bone_names:Variant=spec.get("required_bones")
 # At least one actual specified anatomical bone influences each sample.
 if not bone_names is Array or bone_names.is_empty():return reject("specific finger bones required")
 var prepared:Array=[]
 for i in targets:
  if not i is int or i<0 or i*3+2>=ids.size():return reject("triangle outside source")
  var ids_row:Array=[]
  for j in 3:
   var vi:=ids[3*i+j]
   if vi<0 or vi>=vertices.size():return reject("vertex outside source")
   var v:Vector3=vertices[vi];var influence:Array=[];var sum:=0.;var finger:=false
   for k in per:
    var weight:=float(weights[vi*per+k])
    if not is_finite(weight) or weight<0.:return reject("invalid skin weight")
    if weight<=.000001:continue
    var bind:=bones[vi*per+k]
    if bind<0 or bind>=skin.get_bind_count():return reject("invalid skin bind")
    var bone:=skin.get_bind_bone(bind)
    var name:=String(skin.get_bind_name(bind))
    if bone<0 and not name.is_empty():bone=skeleton.find_bone(name)
    if bone<0 or bone>=skeleton.get_bone_count():return reject("native bone absent")
    name=String(skeleton.get_bone_name(bone))
    var t:=skin.get_bind_pose(bind);var q:Vector3=t*v
    var normal:Vector3=t.basis.inverse().transposed()*normals[vi]
    if not q.is_finite() or not normal.is_finite():return reject("invalid local offset or normal")
    if name in bone_names:finger=true
    influence.append({"bone":bone,"weight":weight,"offset":q,"normal":normal});sum+=weight
   if not finger or absf(sum-1.)>.002:return reject("sample is not a normalized anatomical finger vertex")
   ids_row.append({"index":vi,"influences":influence})
  prepared.append({"triangle":i,"vertices":ids_row})
 return {"accepted":true,"node":mesh_node,"skeleton":skeleton,"samples":prepared,"source_sha256":spec.source_sha256,"surface":surface}
func posed(probe:Dictionary)->Array:
 if not probe.get("accepted",false):return []
 var m:MeshInstance3D=probe.node;var s:Skeleton3D=probe.skeleton
 if not is_instance_valid(m) or not is_instance_valid(s) or not m.is_visible_in_tree() or not m.global_transform.is_equal_approx(s.global_transform):return []
 var all:Array=[]
 for row in probe.samples:
  var p:=PackedVector3Array();var sum_normal:=Vector3.ZERO
  for a in row.vertices:
   var q:=Vector3.ZERO;var norm:=Vector3.ZERO
   for i in a.influences:
    var pose:=s.get_bone_global_pose(i.bone)
    q+=(pose*Vector3(i.offset))*float(i.weight)
    norm+=(pose.basis.inverse().transposed()*Vector3(i.normal))*float(i.weight)
   q=s.global_transform*q
   if not q.is_finite():return []
   p.push_back(q);sum_normal+=s.global_basis.inverse().transposed()*norm
  var n:Vector3=(p[1]-p[0]).cross(p[2]-p[0])
  if n.length_squared()<.0000000000001 or sum_normal.length_squared()<.00000001:return []
  n=n.normalized();var alignment:=n.dot(sum_normal.normalized())
  if absf(alignment)<.15:return []
  if alignment<0.:n=-n # imported front-face winding can differ from source; actual weighted vertex normals choose outward
  var lo:=p[0].min(p[1]).min(p[2]);var hi:=p[0].max(p[1]).max(p[2])
  all.append({"id":row.triangle,"p":p,"n":n.normalized(),"lo":lo,"hi":hi})
 return all
func closest_triangle(p:Vector3,a:Vector3,b:Vector3,c:Vector3)->Vector3:
 # Nearest point on a nondegenerate triangle, including its interior.
 var ab:=b-a;var ac:=c-a;var ap:=p-a
 var d1:=ab.dot(ap);var d2:=ac.dot(ap)
 if d1<=0. and d2<=0.:return a
 var bp:=p-b;var d3:=ab.dot(bp);var d4:=ac.dot(bp)
 if d3>=0. and d4<=d3:return b
 var vc:=d1*d4-d3*d2
 if vc<=0. and d1>=0. and d3<=0.:return a+ab*(d1/(d1-d3))
 var cp:=p-c;var d5:=ab.dot(cp);var d6:=ac.dot(cp)
 if d6>=0. and d5<=d6:return c
 var vb:=d5*d2-d1*d6
 if vb<=0. and d2>=0. and d6<=0.:return a+ac*(d2/(d2-d6))
 var va:=d3*d6-d5*d4
 if va<=0. and d4-d3>=0. and d5-d6>=0.:return b+(c-b)*((d4-d3)/((d4-d3)+(d5-d6)))
 var inv:=1./(va+vb+vc)
 return a+ab*(vb*inv)+ac*(vc*inv)
func pair(a:Dictionary,b:Dictionary)->Dictionary:
 var pa:PackedVector3Array=a.p;var pb:PackedVector3Array=b.p
 var na:Vector3=a.n;var nb:Vector3=b.n
 if na.dot(nb)>MAX_NORMAL_DOT:return {}
 var amin:Vector3=a.lo;var amax:Vector3=a.hi;var bmin:Vector3=b.lo;var bmax:Vector3=b.hi
 var delta:Vector3=(amin-bmax).max(bmin-amax).max(Vector3.ZERO)
 if delta.length_squared()>MAX_GAP*MAX_GAP:return {}
 var best:=INF;var p:=Vector3.ZERO;var q:=Vector3.ZERO
 for v in pa:
  var hit:=closest_triangle(v,pb[0],pb[1],pb[2]);var d:=v.distance_squared_to(hit)
  if d<best:best=d;p=v;q=hit
 for v in pb:
  var hit:=closest_triangle(v,pa[0],pa[1],pa[2]);var d:=v.distance_squared_to(hit)
  if d<best:best=d;p=hit;q=v
 for i in 3:
  for j in 3:
   var ends:=Geometry3D.get_closest_points_between_segments(pa[i],pa[(i+1)%3],pb[j],pb[(j+1)%3])
   var d:=ends[0].distance_squared_to(ends[1])
   if d<best:best=d;p=ends[0];q=ends[1]
 if best>MAX_GAP*MAX_GAP:return {}
 # Signed local separation along both opposing surface normals. Reject
 # crossed patches rather than calling penetration a contact.
 for v in pa:
  if (v-pb[0]).dot(nb)<-MAX_PENETRATION:return {}
 for v in pb:
  if (v-pa[0]).dot(na)<-MAX_PENETRATION:return {}
 if (q-p).dot(na)<-MAX_PENETRATION or (p-q).dot(nb)<-MAX_PENETRATION:return {}
 return {"actual_a":p,"actual_b":q,"gap_m":sqrt(best),"normal_dot":na.dot(nb),"triangle_a":a.id,"triangle_b":b.id}
func verify(a:Dictionary,b:Dictionary)->Dictionary:
 if not a.get("accepted",false) or not b.get("accepted",false) or a.node==b.node:return reject("two different real mesh surfaces required")
 var av:=posed(a);var bv:=posed(b)
 if av.is_empty() or bv.is_empty():return reject("actual current surfaces missing/hidden")
 var best:Dictionary={}
 for x in av:
  for y in bv:
   var test:=pair(x,y)
   if not test.is_empty() and (best.is_empty() or float(test.gap_m)<float(best.gap_m)):best=test
 if best.is_empty():return reject("no opposing, nonpenetrating close skin surface")
 best.merge({"accepted":true,"source_a_sha256":a.source_sha256,"source_b_sha256":b.source_sha256,"actual_mesh_surfaces":true,"physics_frame":Engine.get_physics_frames(),"requires_separate_full_body_sweep_and_actor_route":true})
 return best
