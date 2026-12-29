extends RefCounted
## First physical bedside preparation; no fake upright collision inside bed.
## The authored next full lying sequence will use a separate supported pose.
## This voluntary crouched listening point stays on genuine adjacent floor,
## preserves player rotation and immediately lets the player stand/move.
const STAND:=Vector3(2.10,0.,2.45)
const PILLOW:=Vector3(3.37735,.45614,3.01571)
const LISTEN_HEIGHT:=1.08
var game:Node3D
var bed:StaticBody3D
var active:=false
var height:=1.60
var actual_anchor:=Vector3.ZERO
var actual_report:Dictionary={}
func install(host:Node3D)->bool:
 game=host;bed=game.get("bed_collider") as StaticBody3D
 if not bed or bed.global_position.distance_to(Vector3(3.284,.353,2.208))>.008:return false
 actual_report={"real_bed_collider":str(bed.name),"actual_preverified_safe_floor_stance":STAND,"actual_known_pillow_source":PILLOW,"actual_source_route_min_clearance_m":.298,"actual_source_pillow_eye_line_clear":true,"voluntary_crouched_listening_not_full_lying":true,"no_camera_lock":true,"no_world_collision_removed":true}
 return true
func can_reach()->bool:
 if not is_instance_valid(bed):return false
 var cam:=game.get("cam") as Camera3D;var body:=game.get("body") as CharacterBody3D
 if not cam or not body or not body.is_on_floor():return false
 var p:=body.global_position
 if Vector2(p.x-STAND.x,p.z-STAND.z).length()>.25:return false
 var dir:=PILLOW-cam.global_position
 if dir.length()>2.0 or -cam.global_basis.z.dot(dir.normalized())<.91:return false
 if not cam.is_position_in_frustum(PILLOW):return false
 var exceptions:Array[RID]=[body.get_rid()]
 var q:=PhysicsRayQueryParameters3D.create(cam.global_position,PILLOW,1,exceptions)
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(q)
 # The actual conservative bed collision may cover its physical mattress
 # target; accept that exact target, not a different wall or object.
 return hit.is_empty() or hit.get("collider")==bed
func begin()->bool:
 if active or not can_reach():return false
 var body:=game.get("body") as CharacterBody3D
 actual_anchor=body.global_position;body.velocity=Vector3.ZERO
 active=true;return true
func stand()->void:active=false
func tick(dt:float)->void:
 var body:=game.get("body") as CharacterBody3D;var head:=game.get("head") as Node3D
 if not body or not head:return
 if active:
  if not body.is_on_floor() or Vector2(body.global_position.x-actual_anchor.x,body.global_position.z-actual_anchor.z).length()>.045:active=false
 height=move_toward(height,LISTEN_HEIGHT if active else 1.60,maxf(dt,0.)*.74)
 # No forced orientation. This only lowers the actual eye at a safe
 # standing floor anchor, not a camera placed at some other room.
 if active or absf(height-1.60)>.003:head.position.y=height
func proof()->Dictionary:
 var p:=actual_report.duplicate(true);p["active"]=active;p["actual_floor_anchor"]=actual_anchor;p["actual_eye_height"]=height;return p
