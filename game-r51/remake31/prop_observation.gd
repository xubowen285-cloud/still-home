extends RefCounted
## Native physically grounded observation. Movement is allowed only when the
## entire swept-volume AABB is outside at least one actual camera frustum plane.
## Uncertain occlusion, screen-edge overlap and obstructed mesh samples deny it.
var prop:MeshInstance3D
var probes:Array[Vector3]=[]
func prepare(mesh_object:MeshInstance3D)->bool:
 if not is_instance_valid(mesh_object) or not mesh_object.mesh:return false
 prop=mesh_object;probes.clear()
 var a:=prop.get_aabb();var major:Array[int]=[0,1,2]
 major.sort_custom(func(x,y):return a.size[x]>a.size[y])
 if a.size[major[1]]<=.001:return false
 var targets:Array[Vector3]=[]
 for l in [-.42,0.,.42]:
  for k in [-.42,0.,.42]:
   var p:=a.get_center();p[major[0]]+=a.size[major[0]]*l;p[major[1]]+=a.size[major[1]]*k;targets.append(p)
 var vertices:=PackedVector3Array()
 for m in prop.mesh.get_surface_count():
  var arrays:=prop.mesh.surface_get_arrays(m)
  if arrays.size()>Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
 if vertices.is_empty():return false
 # Nearest true vertex to each spatially spread target, cached once. No empty
 # AABB centre is credited as having witnessed the prop.
 for target in targets:
  var distance:=INF;var best:=Vector3.ZERO
  for vertex in vertices:
   var d:=vertex.distance_squared_to(target)
   if d<distance:distance=d;best=vertex
  if not probes.has(best):probes.append(best)
 return probes.size()>=4
func swept_hidden(cam:Camera3D,bounds:AABB)->bool:
 if not is_instance_valid(cam) or not cam.is_inside_tree() or bounds.size.length_squared()<.0001:return false
 if bounds.has_point(cam.global_position):return false
 var d:=clampf(1.0,cam.near+.02,cam.far-.02)
 var inside:=cam.global_position-cam.global_basis.z.normalized()*d
 # A conservative full-box plane test (not merely eight corner frustum tests).
 for p in cam.get_frustum():
  var plane:Plane=p;var inside_sign:=signf(plane.distance_to(inside))
  if absf(inside_sign)<.5:continue
  var outside:=true
  for i in 8:
   if inside_sign*plane.distance_to(bounds.get_endpoint(i))>=-.005:
    outside=false;break
  if outside:return true
 return false
func is_observed(cam:Camera3D,body:CharacterBody3D)->bool:
 if not is_instance_valid(prop) or not prop.is_visible_in_tree() or not is_instance_valid(cam) or not is_instance_valid(body):return false
 var dims:=cam.get_viewport().get_visible_rect().size
 if dims.x<2. or dims.y<2.:return false
 var extent_min:=Vector2(INF,INF);var extent_max:=Vector2(-INF,-INF)
 var allowed:=0;var excludes:Array[RID]=[body.get_rid()]
 for local in probes:
  var pt:=prop.to_global(local)
  if cam.global_position.distance_to(pt)>3.2 or not cam.is_position_in_frustum(pt):continue
  var uv:=cam.unproject_position(pt)/dims
  if uv.x<.03 or uv.x>.97 or uv.y<.05 or uv.y>.95:continue
  var query:=PhysicsRayQueryParameters3D.create(cam.global_position,pt,1,excludes)
  var hit:=body.get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty() and (hit["position"] as Vector3).distance_to(pt)>.025:continue
  extent_min=extent_min.min(uv);extent_max=extent_max.max(uv);allowed+=1
 var span:=extent_max-extent_min
 return allowed>=3 and maxf(span.x,span.y)>=.035 and minf(span.x,span.y)>=.012
