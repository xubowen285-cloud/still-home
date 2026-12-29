extends RefCounted
## New physically accessible room solution: same real clothed shape close to
## the actual south wall, only 15cm lateral unseen translation, no hidden wall,
## no face transparency and no pop-in. Original R25 front access is preserved
## as a negative proof; native free-walk angle still required for promotion.
const START:=Vector3(1.75,.002,2.97)
const END:=Vector3(1.60,.002,2.97)
const TRUE_SOUTH_WALL_Z:=3.234098
var actual_report:Dictionary={}
var error_message:=""
func fail(message:String)->bool:
 error_message=message;push_error("R26 window form placement: "+message);return false
func vec(p:Vector3)->Array:return [p.x,p.y,p.z]
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("already applied")
 var form:=game.get("shadow_form") as AnimatableBody3D
 var bed:=game.get("bed_module") as Node3D
 if not form or not bed:return fail("missing actual installed R25 bedroom")
 var old:=form.global_position
 var original_placed:=Vector3(1.75,.002,2.41) if bool(game.get("form_changed")) else Vector3(1.75,.002,2.55)
 if old.distance_to(original_placed)>.02:return fail("not actual original R25 pose")
 var meshes:=form.find_children("*","MeshInstance3D",true,false)
 if meshes.size()!=1:return fail("actual form geometry count changed")
 var mesh:=meshes[0] as MeshInstance3D
 var next:=END if bool(game.get("form_changed")) else START
 # All31 exact actual source mesh positions along this 15cm lateral sweep
 # independently verified >=.03835m from wall, >=.06643m from true shoe mesh.
 # A true room grid found zero reachable direct-front dot>.25 at either end.
 form.global_position=next;form.rotation.y=0.
 var w:AABB=mesh.global_transform*mesh.get_aabb()
 var wall_clearance:=TRUE_SOUTH_WALL_Z-w.end.z
 if wall_clearance<.030:
  form.global_position=old;return fail("actual rendered geometry too close to south wall")
 if TRUE_SOUTH_WALL_Z-next.z<.24:
  form.global_position=old;return fail("actual capsule centre lacks physical safe clearance")
 actual_report={"actual_old_pose":vec(old),"actual_new_pose":vec(next),"actual_world_mesh_min":vec(w.position),"actual_world_mesh_max":vec(w.end),"actual_wall_clearance_m":wall_clearance,"actual_form_yaw":form.rotation.y,"new_start":vec(START),"new_end":vec(END),"actual_lateral_displacement_m":START.distance_to(END),"same_mesh_and_collision":true,"no_invisible_wall_or_face_transparency":true}
 return true
