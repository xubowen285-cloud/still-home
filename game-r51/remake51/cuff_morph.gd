extends RefCounted
## Signed original native garment vertices, same material, UV/index/weights.
## Nine immutable instance-local mesh states, no per-frame mesh builds or GPU readback.
const MAP=preload("res://remake50/signed_triangle_map.gd")
const PATH:="res://remake51/cuff_skin.json"
const SHA:="f8f33416442e859b07d830ff035bb30c34d491864ee485d88e411ab8687ff6c0"
var coat:MeshInstance3D
var hand:MeshInstance3D
var sk:Skeleton3D
var original:Mesh
var candidate:Mesh
var states:Array[Mesh]=[]
var face_c:Array=[]
var face_h:Array=[]
var weight:=0.
var why:=""
var mapping_count:=0
func fail(s:String)->bool:why=s;return false
func v(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func face_info(node:MeshInstance3D,signed:Array)->Array:
 var m:=MAP.new().map_face(node,sk,0,signed)
 if m.is_empty():return []
 var out:Array=[]
 var ar:=node.mesh.surface_get_arrays(0);var ids:PackedInt32Array=ar[Mesh.ARRAY_BONES];var w:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS];var verts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
 var per:=int(ids.size()/verts.size())
 for j in signed.size():
  var i:int=m.native_vertex_candidates[j][0]
  var offset:=v(signed[j].get("delta",[0.,0.,0.]));var inf:Array=[]
  for k in per:
   var wk:=float(w[per*i+k])
   if wk<=.000001:continue
   var bind:=ids[per*i+k];var bone:=node.skin.get_bind_bone(bind)
   if bone<0:bone=sk.find_bone(node.skin.get_bind_name(bind))
   var inv:=node.skin.get_bind_pose(bind)
   inf.append({"bone":bone,"weight":wk,"offset":inv*verts[i],"delta":inv.basis*offset})
  out.append(inf)
 return out
func install(c:MeshInstance3D,h:MeshInstance3D,s:Skeleton3D)->bool:
 if not is_instance_valid(c) or not is_instance_valid(h) or not is_instance_valid(s) or not c.mesh or not h.mesh:return fail("actual native objects missing")
 if FileAccess.get_sha256(PATH)!=SHA:return fail("signed original cuff calibration mismatch")
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
 if not d is Dictionary or d.coat_samples.size()!=96:return fail("missing signed data")
 coat=c;hand=h;sk=s;original=c.mesh
 if original.get_surface_count()!=1 or original.get_blend_shape_count()!=0 or original.surface_get_array_len(0)!=1845:return fail("unexpected original mesh")
 var mapper:=MAP.new()
 var m:=mapper.map_samples(coat,sk,0,d.coat_samples)
 if m.is_empty():return fail("failed exact original native skin/offset map")
 face_c=face_info(coat,d.coat_face);face_h=face_info(hand,d.hand_face)
 if face_c.size()!=3 or face_h.size()!=3:return fail("two actual source triangles not mapped")
 var ar:=original.surface_get_arrays(0)
 var base:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var target:=base.duplicate();var changed:Dictionary={}
 for j in d.coat_samples.size():
  var delta:=v(d.coat_samples[j].delta)
  for i in m.native_vertex_candidates[j]:
   if changed.has(i) and Vector3(changed[i]).distance_to(delta)>.00001:return fail("ambiguous source split deltas")
   changed[i]=delta;target[i]=base[i]+delta
 states=[original]
 for step in range(1,9):
  var expected:=base.duplicate()
  for i in changed:expected[i]=base[i]+Vector3(changed[i])*float(step)/8.
  var arr:=ar.duplicate();arr[Mesh.ARRAY_VERTEX]=expected
  var mesh:=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  if mesh.get_surface_count()!=1 or mesh.surface_get_array_len(0)!=base.size():return fail("new native state creation refused")
  mesh.surface_set_material(0,original.surface_get_material(0))
  var read:=mesh.surface_get_arrays(0)
  for idx in [Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
   if read[idx]!=ar[idx]:return fail("native original data changed: "+str(idx))
  var native:PackedVector3Array=read[Mesh.ARRAY_VERTEX]
  var weights:PackedFloat32Array=read[Mesh.ARRAY_WEIGHTS];var oldweights:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
  if weights.size()!=oldweights.size():return fail("weight length changed")
  for i in weights.size():
   if absf(weights[i]-oldweights[i])>.00005:return fail("weight drift")
  for i in native.size():
   if native[i].distance_to(expected[i])>.00002:return fail("native state position drift")
  states.append(mesh)
 candidate=original;mapping_count=changed.size()
 return apply_weight(0.)
func apply_weight(w:float)->bool:
 if not is_instance_valid(coat) or coat.mesh!=candidate or not is_finite(w) or w<0. or w>1. or states.size()!=9:return fail("invalid installed native morph or weight")
 var ix:=roundi(w*8.)
 if candidate!=states[ix]:candidate=states[ix];coat.mesh=candidate
 weight=float(ix)/8.
 return coat.mesh==candidate
func point(inf:Array,w:float)->Vector3:
 var out:=Vector3.ZERO
 for i in inf:
  out+=(sk.get_bone_global_pose(i.bone)*(Vector3(i.offset)+Vector3(i.delta)*w))*float(i.weight)
 return sk.to_global(out)
func points()->Dictionary:
 if not is_instance_valid(coat) or not is_instance_valid(hand) or not is_instance_valid(sk) or coat.mesh!=candidate or not coat.is_visible_in_tree() or not hand.is_visible_in_tree() or not coat.global_transform.is_equal_approx(sk.global_transform) or not hand.global_transform.is_equal_approx(sk.global_transform):return {}
 var c:Array=face_c.map(func(x):return point(x,weight));var h:Array=face_h.map(func(x):return point(x,0.))
 var a:Vector3=.015*c[0]+.970*c[1]+.015*c[2];var b:Vector3=.015*h[0]+.970*h[1]+.015*h[2]
 var cn:Vector3=(c[1]-c[0]).cross(c[2]-c[0]).normalized();var hn:Vector3=(h[1]-h[0]).cross(h[2]-h[0]).normalized()
 return {"cloth_world":a,"hand_world":b,"cloth_vertex_world":c[1],"cloth_vertex_unmorphed_world":point(face_c[1],0.),"gap_m":a.distance_to(b),"normal_dot":cn.dot(hn),"actual_changed_native_vertices":mapping_count,"actual_native_weight":weight}
