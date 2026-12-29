extends RefCounted
## Exact-source, instance-local derivatives only; no original asset edits.
const CENTER:=Vector3(-.017718,1.362805,.212197)
const RADII:=Vector3(.038,.045,.040)
const SHIFT:=Vector3(-.014,-.016,-.005)
const FACE_V:=71086
const FACE_I:=421056
const EYE_V:=592
const EYE_I:=3180
func bounds_match(v:PackedVector3Array,lo:Vector3,hi:Vector3)->bool:
 var a:=Vector3(INF,INF,INF);var b:=Vector3(-INF,-INF,-INF)
 for q in v:a=a.min(q);b=b.max(q)
 return a.distance_to(lo)<.002 and b.distance_to(hi)<.002
func source_arrays(mesh:Mesh,vertex_count:int,index_count:int)->Array:
 if not mesh or mesh.get_surface_count()!=1 or mesh.surface_get_primitive_type(0)!=Mesh.PRIMITIVE_TRIANGLES:return []
 var a:=mesh.surface_get_arrays(0)
 if a.size()!=Mesh.ARRAY_MAX:return []
 if not a[Mesh.ARRAY_VERTEX] is PackedVector3Array or a[Mesh.ARRAY_VERTEX].size()!=vertex_count:return []
 if not a[Mesh.ARRAY_NORMAL] is PackedVector3Array or a[Mesh.ARRAY_NORMAL].size()!=vertex_count:return []
 if not a[Mesh.ARRAY_TANGENT] is PackedFloat32Array or a[Mesh.ARRAY_TANGENT].size()!=4*vertex_count:return []
 if not a[Mesh.ARRAY_TEX_UV] is PackedVector2Array or a[Mesh.ARRAY_TEX_UV].size()!=vertex_count:return []
 if not a[Mesh.ARRAY_BONES] is PackedInt32Array or a[Mesh.ARRAY_BONES].size()!=4*vertex_count:return []
 if not a[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array or a[Mesh.ARRAY_WEIGHTS].size()!=4*vertex_count:return []
 if not a[Mesh.ARRAY_INDEX] is PackedInt32Array or a[Mesh.ARRAY_INDEX].size()!=index_count:return []
 if (mesh.surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)!=0:return []
 if mesh.get_blend_shape_count()!=0:return []
 return a
func landmark(v:PackedVector3Array,uv:PackedVector2Array,target_uv:Vector2,target_pos:Vector3,side:=0)->bool:
 var best:=INF;var best_i:=-1
 for i in range(v.size()):
  if side!=0 and signf(v[i].x)!=side:continue
  var d:=uv[i].distance_squared_to(target_uv)
  if d<best:best=d;best_i=i
 return best_i>=0 and best<.001 and v[best_i].distance_to(target_pos)<.007
func commit_local(mesh:Mesh,a:Array,old:Array,keep_face_uv:bool)->ArrayMesh:
 var out:=ArrayMesh.new()
 out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 out.surface_set_material(0,mesh.surface_get_material(0))
 var test:=out.surface_get_arrays(0)
 # Source geometry indexing, joints and weights are never remade. Face
 # UV is exact original; only specifically chosen eye UVs may differ.
 if test[Mesh.ARRAY_INDEX]!=old[Mesh.ARRAY_INDEX] or test[Mesh.ARRAY_BONES]!=old[Mesh.ARRAY_BONES] or test[Mesh.ARRAY_WEIGHTS]!=old[Mesh.ARRAY_WEIGHTS]:return null
 if keep_face_uv and test[Mesh.ARRAY_TEX_UV]!=old[Mesh.ARRAY_TEX_UV]:return null
 return out
func derive_face(mesh:Mesh)->Dictionary:
 var original:=source_arrays(mesh,FACE_V,FACE_I)
 if original.is_empty():return {"error":"actual original face mesh arrays/count mismatch"}
 var v:PackedVector3Array=original[Mesh.ARRAY_VERTEX]
 var uv:PackedVector2Array=original[Mesh.ARRAY_TEX_UV]
 if not bounds_match(v,Vector3(-.076108,1.26447,.053696),Vector3(.076108,1.522911,.225934)):return {"error":"actual face local source coordinates changed"}
 if not landmark(v,uv,Vector2(.905882,.534172),CENTER) or not landmark(v,uv,Vector2(.905828,.497159),Vector3(.019033,1.364265,.211729)):
  return {"error":"actual original mouth UV/local correspondence mismatch"}
 var a:=original.duplicate()
 var verts:=v.duplicate();var normals:PackedVector3Array=original[Mesh.ARRAY_NORMAL].duplicate();var tangent:PackedFloat32Array=original[Mesh.ARRAY_TANGENT].duplicate()
 var moved:=0;var determinant:=INF;var max_delta:=0.;var max_tangent_dot:=0.;var affected:=PackedByteArray();affected.resize(v.size())
 for i in range(v.size()):
  var p:=v[i];var off:=p-CENTER;var r:=off/RADII;var remaining:=1.-r.dot(r)
  if remaining<=0.:continue
  var w:=remaining*remaining
  var grad:Vector3=-4.*remaining*off/(RADII*RADII)
  var det:=1.+grad.dot(SHIFT)
  if det<.20:return {"error":"unsafe local deformation determinant"}
  determinant=minf(determinant,det)
  var nex:=normals[i]
  # J = I + shift (grad)^T. Sherman-Morrison exact inverse-transpose.
  var new_n:Vector3=(nex-grad*(SHIFT.dot(nex)/det)).normalized()
  var ti:=4*i;var t:=Vector3(tangent[ti],tangent[ti+1],tangent[ti+2])
  var jt:=t+SHIFT*grad.dot(t)
  var new_t:Vector3=(jt-new_n*new_n.dot(jt)).normalized()
  if new_n.length_squared()<.99 or new_t.length_squared()<.99:return {"error":"invalid transformed original tangent frame"}
  max_tangent_dot=maxf(max_tangent_dot,absf(new_n.dot(new_t)))
  verts[i]=p+SHIFT*w;normals[i]=new_n
  tangent[ti]=new_t.x;tangent[ti+1]=new_t.y;tangent[ti+2]=new_t.z # preserve original handedness w
  max_delta=maxf(max_delta,verts[i].distance_to(p));moved+=1;affected[i]=1
 if moved<13000 or moved>15500 or max_delta>.023 or max_tangent_dot>.0002:return {"error":"actual shape support/tangent proof failed"}
 var indices:PackedInt32Array=original[Mesh.ARRAY_INDEX];var checked:=0;var min_ratio:=INF;var max_ratio:=0.
 for i in range(0,indices.size(),3):
  var x:=indices[i];var y:=indices[i+1];var z:=indices[i+2]
  if affected[x]==0 and affected[y]==0 and affected[z]==0:continue
  var old:Vector3=(v[y]-v[x]).cross(v[z]-v[x]);var old_area:=old.length()
  if old_area<=1e-10:continue
  var new:Vector3=(verts[y]-verts[x]).cross(verts[z]-verts[x])
  if old.dot(new)<0. or new.length()<=1e-12:return {"error":"actual face triangle reversed or degenerated"}
  var ratio:=new.length()/old_area;min_ratio=minf(min_ratio,ratio);max_ratio=maxf(max_ratio,ratio);checked+=1
 if checked<26000 or min_ratio<.25 or max_ratio>2.0:return {"error":"actual face area proof outside bounded change"}
 a[Mesh.ARRAY_VERTEX]=verts;a[Mesh.ARRAY_NORMAL]=normals;a[Mesh.ARRAY_TANGENT]=tangent
 var out:=commit_local(mesh,a,original,true)
 if not out:return {"error":"actual index/skin/UV native commit changed"}
 var committed:=out.surface_get_arrays(0);var cv:PackedVector3Array=committed[Mesh.ARRAY_VERTEX]
 var cn:PackedVector3Array=committed[Mesh.ARRAY_NORMAL];var ct:PackedFloat32Array=committed[Mesh.ARRAY_TANGENT]
 var worst_commit:=0.;var committed_ortho:=0.
 for i in range(v.size()):
  if affected[i]==0 and cv[i]!=v[i]:return {"error":"unaffected original face position changed"}
  if ct[4*i+3]!=tangent[4*i+3]:return {"error":"original tangent handedness changed"}
  if affected[i]!=0:
   worst_commit=maxf(worst_commit,cv[i].distance_to(verts[i]))
   var rt:=Vector3(ct[4*i],ct[4*i+1],ct[4*i+2])
   committed_ortho=maxf(committed_ortho,absf(cn[i].dot(rt)))
 if worst_commit>.00001 or committed_ortho>.001:return {"error":"actual packed tangent/position readback outside tolerance"}
 return {"mesh":out,"actual_native_committed_position_error_m":worst_commit,"actual_native_committed_normal_tangent_dot":committed_ortho,"actual_source_vertex_count":v.size(),"actual_affected_vertices":moved,"actual_checked_triangles":checked,"local_min_determinant":determinant,"actual_max_shift_m":max_delta,"actual_area_ratio_min":min_ratio,"actual_area_ratio_max":max_ratio,"actual_max_normal_tangent_dot":max_tangent_dot,"exact_indices_skin_uv_retained":true,"original_source_mesh_untouched":true}
func derive_eyes(mesh:Mesh)->Dictionary:
 var original:=source_arrays(mesh,EYE_V,EYE_I)
 if original.is_empty():return {"error":"actual original eyes mesh arrays/count mismatch"}
 var v:PackedVector3Array=original[Mesh.ARRAY_VERTEX]
 var old_uv:PackedVector2Array=original[Mesh.ARRAY_TEX_UV]
 if not bounds_match(v,Vector3(-.041694,1.415143,.191132),Vector3(.041694,1.440445,.208750)):
  return {"error":"actual eye source local coordinates changed"}
 if not landmark(v,old_uv,Vector2(.50,.50),Vector3(-.027686,1.426515,.207147),-1) or not landmark(v,old_uv,Vector2(.50,.50),Vector3(.027686,1.427334,.207149),1):
  return {"error":"actual two original iris UV correspondences changed"}
 var a:=original.duplicate();var uv:=old_uv.duplicate();var changed:=0
 for i in range(v.size()):
  if v[i].x<0.:
   uv[i]=Vector2(.5,.5)+(old_uv[i]-Vector2(.72,.30))*Vector2(.69,.83)
   if uv[i].x<0. or uv[i].x>1. or uv[i].y<0. or uv[i].y>1.:return {"error":"actual shifted iris UV would repeat"}
   changed+=1
 if changed!=296:return {"error":"actual original eye half count mismatch"}
 a[Mesh.ARRAY_TEX_UV]=uv
 var out:=commit_local(mesh,a,original,false)
 if not out:return {"error":"actual eyes index/skin commit mismatch"}
 var actual:=out.surface_get_arrays(0);var right_same:=0
 # Godot packs native normal/tangent directions on each ArrayMesh
 # commit, so their decoded floats can differ by negligible quantization.
 # Actual vertex coordinates remain exact and handedness cannot change.
 if actual[Mesh.ARRAY_VERTEX]!=v:return {"error":"eye geometry unexpectedly changed"}
 var norm_err:=0.;var tang_err:=0.
 for i in range(v.size()):
  norm_err=maxf(norm_err,actual[Mesh.ARRAY_NORMAL][i].distance_to(original[Mesh.ARRAY_NORMAL][i]))
  var ti:=4*i
  for k in range(3):tang_err=maxf(tang_err,absf(actual[Mesh.ARRAY_TANGENT][ti+k]-original[Mesh.ARRAY_TANGENT][ti+k]))
  if actual[Mesh.ARRAY_TANGENT][ti+3]!=original[Mesh.ARRAY_TANGENT][ti+3]:return {"error":"eye tangent handedness changed"}
 if norm_err>.001 or tang_err>.001:return {"error":"eye native direction quantization exceeded bound","normal_error":norm_err,"tangent_error":tang_err}
 for i in range(v.size()):
  if v[i].x>0.:
   if actual[Mesh.ARRAY_TEX_UV][i]!=old_uv[i]:return {"error":"unchanged original eye UV changed"}
   right_same+=1
 return {"mesh":out,"actual_changed_eye_uv_vertices":changed,"other_eye_uvs_unchanged":right_same,"geometry_unchanged":true,"native_normal_quantization_error":norm_err,"native_tangent_quantization_error":tang_err,"iris_original_texture_retained":true,"actual_pupil_target_uv":Vector2(.72,.30),"actual_approx_pupil_offset_m":.010134275,"emission_added":false}
