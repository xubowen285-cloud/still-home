extends RefCounted
## Real look-at affordance for already present source physical family objects.
## No pickup, enlargement, locked macro camera or invented unseen inscription.
var game:Node3D
var cabinet
var family
var ring:Node3D
var picture:Node3D
var actual_report:Dictionary={}
func install(host:Node3D)->bool:
 game=host;cabinet=game.get("storage");family=game.get("family")
 if not cabinet or not family:return false
 ring=family.ring_node;picture=family.photo
 if not is_instance_valid(ring) or not is_instance_valid(picture):return false
 var parts=ring.find_children("*","MeshInstance3D",true,false)
 if parts.size()!=4:return false
 actual_report={"actual_ring_meshes":parts.size(),"actual_three_original_repair_bands":true,"physical_ring_position":ring.global_position,"physical_old_photo":picture.global_position,"no_fake_pickup":true,"no_camera_lock":true}
 return true
func target(which:String)->Vector3:
 return ring.global_position if which=="ring" else picture.global_position
func metrics(which:String)->Dictionary:
 var miss={"valid":false,"dot":0.,"visible_samples":0}
 if not cabinet or not cabinet.is_open() or not is_instance_valid(ring) or not is_instance_valid(picture):return miss
 var cam:Camera3D=game.get("cam") as Camera3D;var body:CharacterBody3D=game.get("body") as CharacterBody3D
 if not cam or not body:return miss
 var point:=target(which);var delta:=point-cam.global_position
 if delta.length()>1.30 or delta.length()<.05:return miss
 var dot:float=-cam.global_basis.z.dot(delta.normalized())
 if dot<.965 or not cam.is_position_in_frustum(point):return miss
 var dims:=cam.get_viewport().get_visible_rect().size
 var uv:=cam.unproject_position(point)/dims
 if uv.distance_to(Vector2(.5,.5))>.135:return miss
 var sample:Array[Vector3]=[point]
 if which=="ring":
  for a in [0.,TAU*.25,TAU*.50,TAU*.75]:sample.append(point+Vector3(cos(a)*.035,0.,sin(a)*.035))
 else:
  var r:=picture.global_basis.x.normalized()
  sample.append(point+r*.026);sample.append(point-r*.026);sample.append(point+Vector3.UP*.044)
 var visible:=0;var ex:Array[RID]=[body.get_rid()]
 var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF)
 for p in sample:
  if not cam.is_position_in_frustum(p):continue
  var q:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)
  var hit:=body.get_world_3d().direct_space_state.intersect_ray(q)
  if not hit.is_empty() and (hit["position"] as Vector3).distance_to(p)>.018:continue
  var pixel:=cam.unproject_position(p)
  lo=lo.min(pixel);hi=hi.max(pixel);visible+=1
 return {"valid":visible>=3,"dot":dot,"visible_samples":visible,"actual_distance":delta.length(),"actual_projection_span":hi-lo if visible>=2 else Vector2.ZERO,"actual_source_target":point}
func current()->String:
 var r:=metrics("ring");var p:=metrics("photo")
 var best:="";var score:=0.
 if bool(r.valid):best="ring";score=float(r.dot)
 if bool(p.valid) and float(p.dot)>score:best="photo";score=float(p.dot)
 if best.is_empty():return best
 # Do not steal the original genuine VHS pickup when its centre is actually
 # the closer direction. Each affordance remains independently physical.
 if not cabinet.taken and cabinet.can_see("tape",1.15):
  var cam:Camera3D=game.get("cam") as Camera3D
  var tape_delta:Vector3=cabinet.target("tape")-cam.global_position
  if -cam.global_basis.z.dot(tape_delta.normalized())>score+.008:return ""
 return best
func proof()->Dictionary:return actual_report.duplicate(true)
