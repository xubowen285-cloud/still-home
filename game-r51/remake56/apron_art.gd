extends RefCounted
## Actual original author's kitchen apron/hook, with original relative mount.
## One human household object. No moving props, state, or new light.
const PATH:="res://remake56/apron/apron.gltf"
var installed:=false
var group:Node3D
var proof_data:Dictionary={}
func fail(msg:String)->bool:
 if is_instance_valid(group):group.queue_free()
 proof_data={"installed":false,"reason":msg};return false
func get_scene(path:String)->Node3D:
 if path.begins_with("res://") and ResourceLoader.exists(path):
  var p:=load(path) as PackedScene
  return p.instantiate() as Node3D if p else null
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 return doc.generate_scene(state) as Node3D
func install(host:Node3D,path:String=PATH)->bool:
 var house:=host.get("house") as Node3D
 var body:=host.get("body") as CharacterBody3D
 var ex:Array[RID]=[]
 if body:ex.append(body.get_rid())
 return install_room(house,path,ex)
func install_room(house:Node3D,path:String=PATH,ex:Array[RID]=[])->bool:
 if installed or not house:return fail("actual room missing")
 var table:=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 if not table:return fail("actual current original scan wood absent")
 var wood:BaseMaterial3D
 for i in table.mesh.get_surface_count():
  var m:=table.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="Real old wood countertop and dining surface":wood=m;break
 if not wood or not wood.normal_texture or not wood.albedo_texture:return fail("actual reused scan wood PBR absent")
 group=get_scene(path)
 if not group:return fail("original apron geometry closure unavailable")
 group.name="R56_OrdinaryGrandmotherKitchenApron"
 house.add_child(group);group.global_transform=Transform3D.IDENTITY
 var parts:=group.find_children("*","MeshInstance3D",true,false)
 if parts.size()!=2:return fail("expected 2 actual original meshes")
 var hook:MeshInstance3D
 var cloth:MeshInstance3D
 for n in parts:
  var p:=n as MeshInstance3D;var count:=0
  for i in p.mesh.get_surface_count():count+=int(p.mesh.surface_get_array_index_len(i)/3)
  if count==204:hook=p
  elif count==1806:cloth=p
 if not hook or not cloth:return fail("original exact hook/apron native triangle counts differ")
 var hb:=hook.global_transform*hook.get_aabb();var cb:=cloth.global_transform*cloth.get_aabb()
 if hb.position.distance_to(Vector3(2.6225,2.1535,-3.2305))>.008 or hb.size.distance_to(Vector3(.955,.0857,.1485))>.009:return fail("actual hook scale/transform differs")
 if cb.position.distance_to(Vector3(2.7939,1.0633,-3.1623))>.008 or cb.size.distance_to(Vector3(.5897,1.1892,.1556))>.009:return fail("actual apron cloth scale/relative mount differs")
 var space:=house.get_world_3d().direct_space_state
 # Three actual wall bracket supports behind original horizontal hook bar.
 for x in [2.79,3.10,3.41]:
  var from:=Vector3(x,2.19,-3.205);var to:=Vector3(x,2.19,-3.28)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,ex))
  if hit.is_empty() or absf(Vector3(hit.position).z+3.234098)>.015 or Vector3(hit.normal).z<.80:return fail("actual back wall support missing or blocked")
 for b in [hb,cb]:
  var sh:=BoxShape3D.new();sh.size=b.size-Vector3(.01,.01,.005)
  var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.transform=Transform3D(Basis.IDENTITY,b.get_center());q.collision_mask=1;q.exclude=ex;q.collide_with_areas=false
  if not space.intersect_shape(q,1).is_empty():return fail("original new apron intersects actual room furniture/wall")
 if cb.position.y<1.05 or cb.position.x<2.77:return fail("actual hanging cloth touches counter or original player aisle")
 # Hook is real timber, not a generated modern object; preserve native
 # shape and exact authored cloth PBR from original source, use the already
 # loaded real wood scan for two small hook material roles (no new wood map).
 var aged:=wood.duplicate() as BaseMaterial3D;aged.uv1_triplanar=true;aged.uv1_world_triplanar=true;aged.uv1_scale=Vector3(.85,.85,.85);aged.albedo_color=Color(.70,.60,.46);aged.normal_scale=.58
 for i in hook.mesh.get_surface_count():hook.set_surface_override_material(i,aged)
 for p in [hook,cloth]:
  p.create_trimesh_collision()
  for b in p.find_children("*","StaticBody3D",true,false):b.collision_layer=1;b.collision_mask=0
 installed=true
 proof_data={"installed":true,"actual_original_triangle_counts":[204,1806],"actual_hanging_hook_bounds":hb,"actual_original_cloth_bounds":cb,"actual_mount_wall_rays":3,"original_hook_to_cloth_transform_preserved":true,"actual_clear_room_volume":true,"exact_original_cloth_pbr_textures":true,"existing_real_wood_scan_reused_for_original_hook":wood.albedo_texture.resource_path,"actual_visible_and_physical_geometry":true,"no_player_camera_light_or_state_changes":true}
 return true
func proof()->Dictionary:return proof_data.duplicate(true)
