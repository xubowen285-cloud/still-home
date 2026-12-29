extends RefCounted
## A short opt-in actual collision-body adjustment. No transforms assigned.
## The original signed contact gate remains separate and unchanged.
const MAX_DISTANCE:=.10
const MAX_STEP:=.0075
const SPEED:=.30
const ARRIVED:=.0008
var body:CharacterBody3D
var target:=Vector3.ZERO
var origin:=Vector3.ZERO
var phase:="idle"
var reason:=""
var held:Callable
var safe_candidate:Callable
var traveled:=0.0
var max_step:=0.0
var count:=0
var age:=0.
func cancel(why:String)->bool:
 reason=why;phase="canceled"
 return false
func horizontal(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()
func floor_supported(p:Vector3)->bool:
 if not is_instance_valid(body) or not p.is_finite():return false
 var state:=body.get_world_3d().direct_space_state
 for offset in [Vector3.ZERO,Vector3(.10,0,0),Vector3(-.10,0,0),Vector3(0,0,.10),Vector3(0,0,-.10)]:
  var at:Vector3=p+offset
  var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.045,at-Vector3.UP*.07,1,[body.get_rid()])
  var hit:=state.intersect_ray(q)
  if hit.is_empty() or absf(float(hit.position.y)-p.y)>.02 or float(hit.normal.y)<.8:return false
 return true
func begin(actual_body:CharacterBody3D,signature:Vector3,hold_check:Callable,pose_check:Callable)->bool:
 if phase!="idle" or not is_instance_valid(actual_body) or not signature.is_finite() or not hold_check.is_valid() or not pose_check.is_valid():return cancel("missing actual movement context")
 body=actual_body;target=signature;origin=body.global_position;held=hold_check;safe_candidate=pose_check
 if not body.is_on_floor() or not held.call() or horizontal(origin,target)>MAX_DISTANCE or absf(origin.y-target.y)>.005 or not floor_supported(origin) or not bool(safe_candidate.call(origin)):return cancel("initial actual floor, stance or pose refused")
 phase="align";return true
func step(dt:float)->bool:
 if phase!="align":return phase=="arrived"
 if not is_finite(dt) or dt<=0. or dt>.05 or not is_instance_valid(body):return cancel("invalid actual physics step")
 age+=dt
 if age>.65 or not held.call() or not body.is_on_floor():return cancel("released, user movement, invalid floor or elapsed alignment")
 var before:=body.global_position
 if horizontal(before,origin)>MAX_DISTANCE+.0001 or absf(before.y-target.y)>.005 or not floor_supported(before) or not bool(safe_candidate.call(before)):return cancel("actual current support or pose lost")
 var delta:=target-before;delta.y=0.
 var length:=delta.length()
 if length<=ARRIVED:phase="arrived";return true
 var advance:=delta.limit_length(minf(MAX_STEP-.0001,SPEED*dt))
 var predicted:=before+advance
 if traveled+advance.length()>MAX_DISTANCE+.0001 or not floor_supported(predicted) or not bool(safe_candidate.call(predicted)):return cancel("actual next floor or whole pose refused")
 if body.test_move(body.global_transform,advance,null,.001,false):return cancel("actual body sweep obstruction")
 body.velocity=advance/dt+Vector3(0,-.12,0)
 body.move_and_slide()
 body.velocity=Vector3.ZERO
 var after:=body.global_position
 var moved:=horizontal(after,before)
 traveled+=moved;max_step=maxf(max_step,moved);count+=1
 if moved>MAX_STEP or moved<.00001 or horizontal(after,target)>=length or horizontal(after,predicted)>.001 or not body.is_on_floor() or absf(after.y-target.y)>.005 or not floor_supported(after) or not bool(safe_candidate.call(after)):return cancel("actual collision slide changed safe predicted motion")
 if horizontal(after,target)<=ARRIVED:phase="arrived"
 return true
func proof()->Dictionary:
 return {"phase":phase,"reason":reason,"actual_body_origin":origin,"signed_target":target,"actual_native_body_position":body.global_position if is_instance_valid(body) else Vector3.INF,"actual_travel_m":traveled,"actual_max_tick_m":max_step,"actual_move_and_slide_count":count,"no_body_transform_assignment":true}


func release_runtime_bindings()->void:
 # Native proof was already copied by the owner. No body, input callable or
 # pose callable is retained by this one-shot helper after it ends.
 held=Callable()
 safe_candidate=Callable()
 body=null
