extends RefCounted
## R93: Relocate one existing domestic garment and finish its actual supporting wall.
## Call only from the real owner after R56 has installed apron + plaster, in physics.
## No model/light/story re-creation. Pre-first-draw install or an unobserved moment.
const WALL_X:float=-2.83107662
const MOUNT_Z:float=-2.55
const PIVOT:=Vector3(3.10,2.19,-3.234098)
const DEST:=Vector3(WALL_X,2.19,MOUNT_Z)
const GRAPH:="res://remake22/presence_graph.json"
var group:Node3D
var wall:MeshInstance3D
var body:CharacterBody3D
var cam:Camera3D
var hook:MeshInstance3D
var cloth:MeshInstance3D
var old_wall:Material
var finish:BaseMaterial3D
var original_mesh:Mesh
var old_tf:Transform3D
var new_tf:Transform3D
var old_hb:AABB
var old_cb:AABB
var new_hb:AABB
var new_cb:AABB
var apron_rids:Array[RID]=[]
var actual_shapes:Array[CollisionShape3D]=[]
var active:=false
var ready:=false
var receipt:Dictionary={}
func fail(why:String)->bool:
 receipt["reason"]=why
 return false
func triangles(node:MeshInstance3D)->int:
 var n:=0
 for s in node.mesh.get_surface_count():n+=int(node.mesh.surface_get_array_index_len(s)/3)
 return n
func boxes_clear(h:AABB,c:AABB)->bool:
 var space:=wall.get_world_3d().direct_space_state
 for b in [h,c]:
  # Actual swept collision envelopes, conservatively inset 1mm ONLY to avoid tangent support.
  var shape:=BoxShape3D.new();shape.size=b.size-Vector3(.001,.001,.001)
  var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,b.get_center());q.collision_mask=3;q.exclude=apron_rids;q.collide_with_areas=false
  if not space.intersect_shape(q,1).is_empty():return false
 return true
func support()->bool:
 var s:=wall.get_world_3d().direct_space_state
 var owners:=wall.find_children("*","StaticBody3D",true,false)
 var rows=[]
 for z in [MOUNT_Z-.31,MOUNT_Z,MOUNT_Z+.31]:
  var a:=Vector3(-2.79,2.19,z);var b:=Vector3(-2.88,2.19,z)
  var hit:=s.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,apron_rids))
  if hit.is_empty() or not hit.collider in owners or absf(Vector3(hit.position).x-WALL_X)>.004 or Vector3(hit.normal).x<.8:return false
  rows.append(hit.position)
 receipt["wall_actual_support_rays"]=rows
 return true
func xz(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func graph_clearance()->float:
 var raw=JSON.parse_string(FileAccess.get_file_as_string(GRAPH))
 if not raw is Dictionary or not raw.has("edges"):return -1.
 var b:=new_hb.merge(new_cb);var center:=xz(b.get_center());var radius:=xz(b.size).length()*.5
 var gap:=INF;var n:=0
 for e in raw.edges:
  for mode in e.modes.values():
   var points:Array=mode.waypoints_xz
   for i in range(1,points.size()):
    var a:=Vector2(float(points[i-1][0]),float(points[i-1][1]));var c:=Vector2(float(points[i][0]),float(points[i][1]))
    gap=minf(gap,center.distance_to(Geometry2D.get_closest_point_to_segment(center,a,c))-radius);n+=1
 receipt["actual_existing_graph_segments"]=n
 return gap if n>0 else -1.
func unobserved()->bool:
 # Reject if any changed volume intersects the camera frustum. To certify
 # offscreen, all 8 corners must be strictly exterior to one frustum plane.
 if not is_instance_valid(cam):return false
 var inside:=cam.global_position-cam.global_basis.z*maxf(.25,cam.near+.05)
 for b in [old_hb.merge(old_cb),new_hb.merge(new_cb),wall.global_transform*wall.get_aabb()]:
  var separated:=false
  for plane in cam.get_frustum():
   var orient:=1. if plane.distance_to(inside)>0. else -1.
   var all_out:=true
   for i in range(8):
    if plane.distance_to(b.get_endpoint(i))*orient>=-.001:all_out=false;break
   if all_out:separated=true;break
  if not separated:return false
 return true
func install(host:Node3D,art_owner:RefCounted,pre_first_draw:bool=false)->bool:
 if ready or not host or not art_owner:return fail("duplicate install or missing actual R56 owner")
 apron_rids.clear();actual_shapes.clear();receipt.clear();hook=null;cloth=null
 var house:=host.get("house") as Node3D;body=host.get("body") as CharacterBody3D;cam=host.get("cam") as Camera3D
 if not house or not body or not cam:return fail("actual native host absent")
 var owner=art_owner.get("family_apron")
 var plaster=art_owner.get("lived_plaster")
 if not owner or not owner.get("installed") or not plaster or not plaster.get("ready"):return fail("original R56 actual apron/plaster not ready")
 group=owner.get("group") as Node3D
 if not group or group.get_parent()!=house or group.name!="R56_OrdinaryGrandmotherKitchenApron":return fail("actual unique original household apron ownership differs")
 if house.find_children("R56_OrdinaryGrandmotherKitchenApron","Node3D",true,false).size()!=1:return fail("original apron duplicated")
 old_tf=group.global_transform
 if not old_tf.is_equal_approx(Transform3D.IDENTITY):return fail("original author mounting frame differs")
 wall=house.find_child("wallCloset_M_MainParts_0",true,false) as MeshInstance3D
 if not wall or wall.material_override or wall.mesh.get_surface_count()!=1 or triangles(wall)!=36:return fail("source structural sidewall identity/36 triangles differ")
 var wb:=wall.global_transform*wall.get_aabb()
 if wb.position.distance_to(Vector3(-4.02791,-.06112,-3.28694))>.006 or (wb.position+wb.size).distance_to(Vector3(WALL_X,2.87148,-1.84997))>.006:return fail("source wall bounds mismatch")
 var wm:=wall.get_active_material(0) as BaseMaterial3D
 if not wm or wm.resource_name!="M_MainParts":return fail("original untouched shared atlas sidewall differs")
 original_mesh=wall.mesh;old_wall=wall.get_surface_override_material(0)
 var base:=house.find_child("Base_M_MainParts_0",true,false) as MeshInstance3D
 if not base:return fail("actual native Base plaster unavailable")
 var source:BaseMaterial3D
 for i in base.mesh.get_surface_count():
  var m:=base.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="R56_ActualAgedWarmGreyPlasterLocal":source=m;break
 if not source or not source.albedo_texture or not source.albedo_texture.resource_path.contains("6fd812ed8dd5be1873c29aeef38ce9bf1fb30a22c6d4b3a12db725e98c26a1be") or not source.normal_texture or not source.roughness_texture:return fail("original measured R56 plaster PBR absent")
 var parts:=group.find_children("*","MeshInstance3D",true,false)
 if parts.size()!=2:return fail("original apron assembly differs")
 for p in parts:
  if triangles(p)==204:hook=p
  elif triangles(p)==1806:cloth=p
  else:return fail("original real apron triangle partitions differ")
 if not hook or not cloth:return fail("actual original hook / cloth absent")
 for p in parts:
  var bs:=p.find_children("*","StaticBody3D",true,false)
  if bs.size()!=1:return fail("actual apron collision ownership differs")
  var collider:=bs[0] as StaticBody3D
  var cs:=collider.find_children("*","CollisionShape3D",true,false)
  if collider.collision_layer!=1 or cs.size()!=1 or not cs[0].shape is ConcavePolygonShape3D:return fail("actual apron collision role differs")
  apron_rids.append(collider.get_rid());actual_shapes.append(cs[0])
 old_hb=hook.global_transform*hook.get_aabb();old_cb=cloth.global_transform*cloth.get_aabb()
 if old_hb.position.distance_to(Vector3(2.6225,2.1535,-3.2305))>.008 or old_hb.size.distance_to(Vector3(.955,.0857,.1485))>.009 or old_cb.position.distance_to(Vector3(2.7939,1.0633,-3.1623))>.008 or old_cb.size.distance_to(Vector3(.5897,1.1892,.1556))>.009:return fail("actual original mount exact bounds differ")
 var rot:=Basis(Vector3.UP,PI*.5)
 new_tf=Transform3D(rot,DEST-rot*PIVOT)
 new_hb=new_tf*old_hb;new_cb=new_tf*old_cb
 var clearance:=graph_clearance()
 if clearance<.50:return fail("original presence route conservative gap insufficient")
 if not support() or not boxes_clear(new_hb,new_cb):return fail("actual new wall support/space refused")
 if not pre_first_draw and not unobserved():return fail("wait until both mounting areas unobserved")
 finish=source.duplicate() as BaseMaterial3D
 finish.resource_name="R93_ExactClosetSide_AgedWarmGreyPlaster"
 # The authored atlas UV cannot be reinterpreted as metric plaster. Existing scan is 2m.
 finish.uv1_triplanar=true;finish.uv1_world_triplanar=true;finish.uv1_scale=Vector3(.5,.5,.5)
 receipt["original_apron_triangle_counts"]=[204,1806];receipt["sidewall_triangles"]=36;receipt["actual_graph_surface_gap_m"]=clearance;receipt["actual_original_mount"]=old_tf;receipt["actual_new_mount"]=new_tf;receipt["actual_plaster_path"]=source.albedo_texture.resource_path
 ready=true
 return set_candidate_visible(true)
func set_candidate_visible(value:bool)->bool:
 if not ready or not is_instance_valid(group) or not is_instance_valid(wall) or wall.mesh!=original_mesh:return false
 if active==value:return true
 if group.global_transform.is_equal_approx(new_tf if active else old_tf)==false:return fail("another owner moved original apron")
 if wall.get_surface_override_material(0)!=(finish if active else old_wall):return fail("another owner replaced wall material")
 if not boxes_clear(new_hb if value else old_hb,new_cb if value else old_cb):return fail("destination no longer physically free")
 group.global_transform=new_tf if value else old_tf
 wall.set_surface_override_material(0,finish if value else old_wall)
 if not group.global_transform.is_equal_approx(new_tf if value else old_tf):return fail("actual group transform readback failed")
 active=value
 receipt["installed"]=true;receipt["active"]=active;receipt["same_mesh_and_collision_instances"]=true
 return true
func rollback()->bool:
 return not ready or set_candidate_visible(false)
func proof()->Dictionary:return receipt.duplicate(true)

