extends RefCounted
## Exact original source-triangle mapping to Godot's native indexed skin.
## Importer may reorder vertices or reverse winding. A nearby unweighted
## vertex is NOT equivalent; compare every actual named influence and bind
## local offset then require all three vertices belong to one native face.
const POS_EPS:=.00005
const WEIGHT_EPS:=.0002
func v(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func map_samples(node:MeshInstance3D,sk:Skeleton3D,surface:int,signed:Array)->Dictionary:
 if not is_instance_valid(node) or not is_instance_valid(sk) or not node.mesh or not node.skin or signed.is_empty() or signed.size()>128:return {}
 var ar:=node.mesh.surface_get_arrays(surface);var vertices:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=ar[Mesh.ARRAY_INDEX];var bone_idx:PackedInt32Array=ar[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
 if vertices.is_empty() or bone_idx.size()!=weights.size() or bone_idx.size()%vertices.size()!=0:return {}
 var per:=int(bone_idx.size()/vertices.size())
 var want:Array=[]
 for row in signed:
  if not row.has("rest_position") or not row.has("influence"):return {}
  want.append(v(row.rest_position))
 var actual_candidates:Array=[];var bound:Array=[]
 for j in signed.size():actual_candidates.append([]);bound.append([])
 var skin:=node.skin
 for i in vertices.size():
  for j in signed.size():
   if vertices[i].distance_to(want[j])>POS_EPS:continue
   var mapped:Dictionary={}
   for k in per:
    var w:=float(weights[per*i+k])
    if w<=.000001:continue
    var bind:=bone_idx[per*i+k]
    if bind<0 or bind>=skin.get_bind_count():return {}
    var bone:=skin.get_bind_bone(bind)
    if bone<0:bone=sk.find_bone(skin.get_bind_name(bind))
    if bone<0 or bone>=sk.get_bone_count():return {}
    var name:=String(sk.get_bone_name(bone))
    mapped[name]={"bone":bone,"weight":w,"offset":skin.get_bind_pose(bind)*vertices[i]}
   var ok:bool=mapped.size()==signed[j].influence.size()
   for entry in signed[j].influence:
    if not mapped.has(entry.bone):ok=false;break
    var m:Dictionary=mapped[entry.bone]
    if absf(float(m.weight)-float(entry.weight))>WEIGHT_EPS or Vector3(m.offset).distance_to(v(entry.inverse_bind_local_offset))>POS_EPS:ok=false;break
   if ok:
    actual_candidates[j].append(i)
    if bound[j].is_empty():bound[j]=mapped.values()
 for row in actual_candidates:
  if row.is_empty():return {}
 return {"native_vertex_candidates":actual_candidates,"bound":bound,"vertices":vertices.size(),"indices":ids.size(),"source_original_indices":signed.map(func(x):return x.source_index),"all_named_weights_and_bind_offsets_verified":true}
func map_face(node:MeshInstance3D,sk:Skeleton3D,surface:int,signed:Array)->Dictionary:
 if signed.size()!=3:return {}
 var mapped:=map_samples(node,sk,surface,signed)
 if mapped.is_empty():return {}
 var ids:PackedInt32Array=node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]
 var actual_candidates:Array=mapped.native_vertex_candidates
 var faces:Array=[]
 for t in int(ids.size()/3):
  var tri:Array=[ids[3*t],ids[3*t+1],ids[3*t+2]]
  var possible:=true
  for j in 3:
   var found:=false
   for ix in tri:
    if ix in actual_candidates[j]:found=true
   if not found:possible=false;break
  if possible:faces.append(t)
 if faces.is_empty() or faces.size()>12:return {}
 mapped["triangles"]=faces;return mapped
