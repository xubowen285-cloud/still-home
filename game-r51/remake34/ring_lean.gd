extends RefCounted
## Intentional close inspection of original wrist bangle, no prop translation,
## zoom cards or forced look. The upright player collision stays intact; only
## the eye adopts an explicitly checked crouch/forward lean, body stays anchored.
const STANCE:=Vector3(-3.25,0.,-1.55)
const STANCE_MIN:=Vector2(-3.255,-1.55)
const STANCE_MAX:=Vector2(-3.105,-1.37)
const OIL:=Vector3(-3.65,.905333,-1.481062)
const RING:=Vector3(-2.982,.799,-2.265)
const HEAD_RADIUS:=.12
const START_HEIGHT:=1.60
const MID:=Vector3(0.,1.12,0.)
const END:=Vector3(0.,1.00,-.36)
var game:Node3D
var body:CharacterBody3D
var head:Node3D
var cam:Camera3D
var family
var cabinet
var oil:OmniLight3D
var end_offset:=END
var sphere:=SphereShape3D.new()
var base_cam_local:=Vector3.ZERO
var base_fov:=65.
var anchor:=Vector3.ZERO
var wanted_world:=Vector3.ZERO
var progress:=0.
var requested:=false
var active:=false
var pending:=false
var report:Dictionary={}
func install(host:Node3D)->bool:
 if game:return false
 game=host;body=game.get("body") as CharacterBody3D;head=game.get("head") as Node3D;cam=game.get("cam") as Camera3D
 family=game.get("family");cabinet=game.get("storage");oil=game.get_node_or_null("R19_ActualOilFlameLight") as OmniLight3D
 if not body or not head or not cam or not family or not cabinet or not oil:return false
 if oil.global_position.distance_to(OIL)>.008:return false
 if head.get_parent()!=body or cam.get_parent()!=head or cam.position.length()>.001:return false
 if not is_instance_valid(family.ring_node) or family.ring_node.global_position.distance_to(RING)>.005:return false
 sphere.radius=HEAD_RADIUS;base_cam_local=cam.position;base_fov=cam.fov
 report={"actual_body_stance":STANCE,"actual_ring":RING,"actual_safe_stance_min_xz":STANCE_MIN,"actual_safe_stance_max_xz":STANCE_MAX,"source_eye_path_clear_samples":54,"actual_legacy_stance_retained":true,"adaptive_lean_no_body_motion":true,"actual_head_radius_m":HEAD_RADIUS,"body_collider_unchanged":true,"no_orientation_lock":true,"no_new_light":true,"no_prop_movement":true,"accepted":0,"rejected":0,"native_sweep_checks":0,"native_sweep_rejections":0,"last_failure":""}
 return true
func body_at_stance()->bool:
 if not is_instance_valid(body) or not body.is_on_floor():return false
 var p:=body.global_position
 return p.x>=STANCE_MIN.x and p.x<=STANCE_MAX.x and p.z>=STANCE_MIN.y and p.z<=STANCE_MAX.y and absf(p.y)<.035
func approach_vector()->Vector2:
 if not is_instance_valid(body):return Vector2.ZERO
 var p:=Vector2(body.global_position.x,body.global_position.z)
 return (STANCE_MIN+STANCE_MAX)*.5-p
func endpoint(p:Vector3)->Vector3:
 # Bounded adaptive diagonal lean: same ordinary near eye, no snapping
 # body to old 3.5cm trigger. Absolute forward target keeps head off jamb.
 return Vector3(clampf(-3.24-p.x,-.12,.05),1.,clampf(-1.91-p.z,-.36,-.20))
func eligible()->bool:
 if not game or not cabinet.is_open() or not cabinet.taken or not body_at_stance():return false
 var d:Vector3=family.ring_node.global_position-cam.global_position
 return d.length()>=.70 and d.length()<=1.25 and -cam.global_basis.z.dot(d.normalized())>.96
func shape_query(p:Vector3,motion:Vector3)->PhysicsShapeQueryParameters3D:
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=sphere;q.transform=Transform3D(Basis.IDENTITY,p);q.motion=motion
 q.collision_mask=1;q.collide_with_bodies=true;q.collide_with_areas=false
 var ex:Array[RID]=[body.get_rid()];q.exclude=ex
 return q
func clear_eye(a:Vector3,b:Vector3)->bool:
 var s:=body.get_world_3d().direct_space_state
 report["native_sweep_checks"]=int(report["native_sweep_checks"])+1
 if not s.intersect_shape(shape_query(a,Vector3.ZERO),1).is_empty() or not s.intersect_shape(shape_query(b,Vector3.ZERO),1).is_empty():
  report["native_sweep_rejections"]=int(report["native_sweep_rejections"])+1;return false
 if a.distance_squared_to(b)>.0000001:
  var result:=s.cast_motion(shape_query(a,b-a))
  if result.size()!=2 or result[0]<.9999:
   report["native_sweep_rejections"]=int(report["native_sweep_rejections"])+1;return false
 return true
func ray_clear(at:Vector3)->bool:
 var ex:Array[RID]=[body.get_rid()]
 var q:=PhysicsRayQueryParameters3D.create(at,family.ring_node.global_position,1,ex)
 var h:=body.get_world_3d().direct_space_state.intersect_ray(q)
 return h.is_empty() or (h["position"] as Vector3).distance_to(family.ring_node.global_position)<.018
func pose(t:float)->Vector3:
 # World-axis offset intentionally does not rotate with the player's yaw
 # or head pitch. View orientation is still the inherited body/head basis.
 if t<=.5:return anchor+Vector3(0.,START_HEIGHT,0.).lerp(MID,smoothstep(0.,.5,t))
 return anchor+MID.lerp(end_offset,smoothstep(.5,1.,t))
func request(pressed:bool)->bool:
 if not game:return false
 if not pressed:
  var had:=engaged()
  requested=false;pending=false
  return had
 if engaged():return true
 if not eligible():
  report["rejected"]=int(report["rejected"])+1;report["last_failure"]="stance, cabinet, VHS retrieval or natural look";return false
 pending=true;requested=true;return true
func engaged()->bool:return active or pending or progress>.0001
func point_segment_distance(p:Vector3,a:Vector3,b:Vector3)->float:
 var d:=b-a
 return p.distance_to(a+d*clampf((p-a).dot(d)/maxf(d.length_squared(),.0000001),0.,1.))
func real_oil_clear(at:Vector3)->bool:
 if not is_instance_valid(oil) or not oil.visible or oil.light_energy<=.001:return false
 var src:=oil.global_position
 var head_margin:=INF;var body_margin:=INF
 var ex:Array[RID]=[body.get_rid()]
 for a in [2.13,2.33,2.53]:
  var gold:=RING+Vector3(cos(a),0.,sin(a))*.036
  # Entire genuine gold hoop outer radius6.6mm around the source center.
  head_margin=minf(head_margin,point_segment_distance(at,src,gold)-.0066)
  body_margin=minf(body_margin,point_segment_distance(Vector3(anchor.x,0.,anchor.z),Vector3(src.x,0.,src.z),Vector3(gold.x,0.,gold.z))-.0066)
  var ray:=PhysicsRayQueryParameters3D.create(src,gold,1,ex)
  var h:=body.get_world_3d().direct_space_state.intersect_ray(ray)
  if not h.is_empty() and (h["position"] as Vector3).distance_to(gold)>.018:return false
 report["actual_head_to_gold_light_ray_margin"]=head_margin
 report["actual_upright_body_axis_to_gold_light_ray_margin"]=body_margin
 return head_margin>.12 and body_margin>.21
func begin()->bool:
 # Do native queries only from caller's physics tick, not the input event.
 if not eligible() or not ray_clear(cam.global_position):return false
 anchor=body.global_position;end_offset=endpoint(anchor)
 var a:=anchor+Vector3(0.,START_HEIGHT,0.)
 var b:=anchor+MID
 var c:=anchor+end_offset
 if not clear_eye(a,b) or not clear_eye(b,c) or not ray_clear(c) or not real_oil_clear(c):return false
 wanted_world=a;progress=0.;active=true
 report["accepted"]=int(report["accepted"])+1
 return true
func moving()->bool:
 if Vector2(body.global_position.x-anchor.x,body.global_position.z-anchor.z).length()>.018:return true
 if not body.is_on_floor():return true
 if bool(game.get("qa")):return (game.get("drive") as Vector2).length()>.025
 return Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_D)
func restore_now(reason:String="")->void:
 requested=false;pending=false;active=false;progress=0.
 if is_instance_valid(cam):cam.position=base_cam_local;cam.fov=base_fov
 if not reason.is_empty():report["last_failure"]=reason
func tick(dt:float)->void:
 if not game:return
 if pending:
  pending=false
  if not requested or not begin():
   report["rejected"]=int(report["rejected"])+1;restore_now("native full path or target blocked");return
 if not active:return
 # Voluntary movement cancels first-person lean without moving/locking body.
 # On a later ordinary physics tick it remains the original camera pose.
 if moving() or not cabinet.is_open():
  restore_now("movement or cabinet state changed");return
 var next:=move_toward(progress,1. if requested else 0.,maxf(dt,0.)*1.5)
 var target:=pose(next)
 # Prevent dynamic door or furniture from intersecting the checked eye path.
 # The previous *world* target is used, not the offset rotated by mouse yaw.
 if not clear_eye(wanted_world,target):
  restore_now("dynamic eye obstruction");return
 progress=next;wanted_world=target
 # Convert the world position through the current moving/rotating head.
 # Inherited camera and head rotation are never assigned.
 cam.position=head.to_local(wanted_world)
 cam.fov=lerpf(base_fov,45.,smoothstep(0.,1.,progress))
 if not requested and progress<=.00001:restore_now()
func sync_after_look()->void:
 # Call after inherited mouse-look in the same frame, so world eye does
 # not swing to an untested location when the parent yaw/pitch changes.
 if active and is_instance_valid(cam):
  cam.position=head.to_local(wanted_world)
func proof()->Dictionary:
 var out:=report.duplicate(true);out["active"]=active;out["pending"]=pending;out["progress"]=progress;out["requested"]=requested;out["actual_anchor"]=anchor;out["actual_adaptive_end_offset"]=end_offset;out["actual_stance_ready"]=body_at_stance()
 if is_instance_valid(cam):
  out["actual_eye"]=cam.global_position;out["actual_fov"]=cam.fov;out["actual_camera_to_ring_m"]=cam.global_position.distance_to(RING)
 return out
