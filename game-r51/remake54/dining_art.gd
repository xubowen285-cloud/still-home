extends RefCounted
## R54 ordinary second place-setting. Existing authorized original spoon geometry,
## original table sole, and existing oil flame. No new gameplay or light clock.
const UTENSIL_AT:=Vector3(2.315,.956742,-1.69)
const PATCH:=Vector3(2.43,.981,-1.385)
const PATCH_Y:=.956742
const A_BOWL:=Vector3(2.,.9956,-1.12)
const B_REST:=Vector3(2.75,.9953,-1.65)
const B_MOVED:=Vector3(2.59,.9953,-1.65)
var game:Node3D
var spoon:MeshInstance3D
var bounce:SpotLight3D
var lamp:OmniLight3D
var attempted:=false
var ready:=false
var receipt:Dictionary={}
func refuse(s:String)->bool:
 receipt={"installed":false,"reason":s};return false
func install(host:Node3D)->bool:
 game=host
 var actual_oil=game.get("oil")
 if not actual_oil or not is_instance_valid(actual_oil.source):return refuse("actual ordinary low table oil source unavailable")
 lamp=actual_oil.source as OmniLight3D
 if not lamp or lamp.global_position.distance_to(Vector3(2.49,1.064742,-1.10))>.008:return refuse("actual source position mismatch")
 return true
func setup()->bool:
 var house:=game.get("house") as Node3D
 var body:=game.get("body") as CharacterBody3D
 if not house or not body:return refuse("actual room/player missing")
 var tbl:=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 var src:=house.find_child("wooden_spoon",true,false) as MeshInstance3D
 if not tbl or not src:return refuse("original true table or original wooden spoon absent")
 var tb:=tbl.global_transform*tbl.get_aabb()
 var sb:=src.global_transform*src.get_aabb()
 if absf(tb.end.y-PATCH_Y)>.005 or sb.size.distance_to(Vector3(.118146,.018,.208462))>.012:return refuse("original table or spoon geometry changed")
 var xform:=src.global_transform
 xform.origin+=UTENSIL_AT-Vector3(sb.get_center().x,sb.position.y,sb.get_center().z)
 var placed:=xform*src.get_aabb()
 if placed.position.x<tb.position.x+.03 or placed.end.x>tb.end.x-.03 or placed.position.z<tb.position.z+.03 or placed.end.z>tb.end.z-.03:return refuse("utensil outside true tabletop")
 # Original entire bowl movement corridor (rest to -.16m) remains untouched.
 var sweep:=AABB(Vector3(2.669442-.16,.956742,-1.732007),Vector3(.161115+.16,.077166,.164014))
 if placed.grow(.03).intersects(sweep):return refuse("candidate utensil in actual bowl sweep")
 var granny:=AABB(Vector3(1.917985,.956742,-1.201497),Vector3(.16403,.077742,.162994))
 if placed.grow(.03).intersects(granny):return refuse("candidate utensil intersects original first bowl")
 var space:=body.get_world_3d().direct_space_state;var ex:Array[RID]=[body.get_rid()]
 var supports:=0
 for uv in [Vector2.ZERO,Vector2(.042,.073),Vector2(-.042,.073),Vector2(.042,-.073),Vector2(-.042,-.073)]:
  var p:Vector3=UTENSIL_AT+Vector3(uv.x,.055,uv.y)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*.115,1,ex))
  if hit.is_empty() or absf(Vector3(hit.position).y-PATCH_Y)>.009 or Vector3(hit.normal).y<.82:return refuse("actual tabletop support failed")
  supports+=1
 var patch_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(PATCH+Vector3.UP*.055,PATCH-Vector3.UP*.06,1,ex))
 if patch_hit.is_empty() or absf(Vector3(patch_hit.position).y-PATCH_Y)>.008:return refuse("actual reflectance patch unsupported")
 # Actual source and both possible bowl centers must be in sight from the
 # table patch; do not light through the table/other solid objects.
 var lighting_rays:=0
 for target in [lamp.global_position,B_REST+Vector3.UP*.018,B_MOVED+Vector3.UP*.018,UTENSIL_AT+Vector3.UP*.012]:
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(PATCH,target,1,ex))
  if not hit.is_empty() and Vector3(hit.position).distance_to(target)>.035:return refuse("actual source or target blocked")
  lighting_rays+=1
 spoon=MeshInstance3D.new();spoon.name="R54_OrdinarySecondPlaceSettingWoodenSpoon";spoon.mesh=src.mesh;spoon.material_override=src.material_override
 game.add_child(spoon);spoon.global_transform=xform
 for i in src.mesh.get_surface_count():spoon.set_surface_override_material(i,src.get_surface_override_material(i))
 bounce=SpotLight3D.new();bounce.name="R54_ActualTableWickDiffuse";game.add_child(bounce);bounce.global_position=PATCH
 bounce.look_at(Vector3(2.62,1.018,-1.65),Vector3.UP);bounce.light_color=Color(1.,.70,.44);bounce.light_energy=0.;bounce.light_specular=0.;bounce.light_size=.11;bounce.spot_range=.66;bounce.spot_angle=56.;bounce.spot_attenuation=1.8;bounce.shadow_enabled=true;bounce.light_cull_mask=1
 receipt={"installed":true,"actual_original_mesh_same":spoon.mesh==src.mesh,"actual_native_spoon_bounds":placed,"actual_five_support_rays":supports,"actual_second_bowl_full_sweep_clear":true,"actual_first_bowl_clear":true,"actual_wick_patch_and_target_rays":lighting_rays,"actual_source":lamp.global_position,"actual_patch":PATCH,"physical_reflection_approximation":true,"source_energy_ratio":.17,"actual_spoon_static_noninteractive":true,"original_spoon_mystery_untouched":true,"camera_module_and_global_grade_untouched":true}
 return true
func tick(host:Node3D,dt:float)->void:
 if game!=host or not is_instance_valid(lamp):return
 if not attempted:
  attempted=true;ready=setup()
 if ready and is_instance_valid(bounce):
  bounce.light_energy=lamp.light_energy*.17 if lamp.is_visible_in_tree() else 0.
  bounce.visible=bounce.light_energy>.00001
  receipt["actual_source_coupled_bounce_energy"]=bounce.light_energy
func proof()->Dictionary:return receipt.duplicate(true)
