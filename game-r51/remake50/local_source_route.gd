extends RefCounted
## A fixed physically checked spur from a genuinely reached original graph
## point. Never rebase to the current player, never modify the graph cursor.
const ORIGIN:=Vector3(.80361855,0.,1.47567594)
const CONTACT:=Vector3(1.30,0.,1.98)
const PLAYER_SITE:=Vector3(2.10,0.,2.43)
const SOURCE_OFFSET:=Vector3(0,.085,0)
const SPEED:=.72
const RADIUS:=.35
const HEIGHT:=1.55
var phase:="idle"
var reason:=""
var epoch:=0
var body_lock:=Vector3.ZERO
var original:=Vector3.ZERO
var old_graph:Dictionary={}
var traversed:Array[Vector3]=[]
var distance:=0.
var returned_distance:=0.
var peak_step:=0.
var near_sequence:=0
var step_start:=0
var last_own_step:=0
var route_valid:=false
var shape:=CapsuleShape3D.new()
func _init()->void:
 shape.radius=RADIUS;shape.height=HEIGHT
func same_edge(d)->bool:
 return d.current==old_graph.current and d.target==old_graph.target and d.path==old_graph.path and d.cursor==old_graph.cursor and d.mode_required==old_graph.mode_required
func grounded_clear(g:Node3D,p:Vector3)->bool:
 var b:=g.get("body") as CharacterBody3D
 if not is_instance_valid(b) or not p.is_finite():return false
 if Vector2(p.x-b.global_position.x,p.z-b.global_position.z).length()<.85:return false
 var world:=b.get_world_3d().direct_space_state
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.795)
 q.collision_mask=1;q.exclude=[b.get_rid()];q.collide_with_areas=false
 if not world.intersect_shape(q,1).is_empty():return false
 for off in [Vector3.ZERO,Vector3(.22,0,0),Vector3(-.22,0,0),Vector3(0,0,.22),Vector3(0,0,-.22)]:
  var at:=p+Vector3(off)
  var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.06,at-Vector3.UP*.10,1,[b.get_rid()]))
  if hit.is_empty() or absf(Vector3(hit.position).y-at.y)>.025 or Vector3(hit.normal).y<.8:return false
 return true
func valid_site(g:Node3D)->bool:
 var b:=g.get("body") as CharacterBody3D
 return is_instance_valid(b) and b.is_on_floor() and b.global_position.distance_to(body_lock)<=.025
func position_on_segment(p:Vector3,a:Vector3,b:Vector3)->bool:
 return Geometry3D.get_closest_point_to_segment(p,a,b).distance_to(p)<.004
func live_context(g:Node3D,d)->bool:
 var mode:String=d.stable_mode(g)
 if not is_instance_valid(d.source) or not same_edge(d) or d.source.global_position.distance_to(d.at+SOURCE_OFFSET)>=.003 or mode=="moving":return false
 # The old edge is actually certified in all three modes; do not leave the
 # source permanently stranded if the player closes the remote door.
 for edge in d.edges:
  if edge.from!="center_aisle" or edge.to!="bed_passage" or not edge.modes.has(mode):continue
  var points:Array=edge.modes[mode].waypoints_xz
  if points.size()!=2:return false
  return d.v(points[1]).distance_to(d.path[0])<.001 and d.v(points[0]).distance_to(d.path[1])<.001
 return false
func edge_signature(d)->bool:
 if d.current!="bed_passage" or d.target!="center_aisle" or d.path.size()!=2 or d.cursor!=1 or not d.mode_required.is_empty():return false
 return d.path[0].distance_to(Vector3(1.05,0,1.90))<.001 and d.path[1].distance_to(Vector3(.15,0,.35))<.001 and position_on_segment(d.at,d.path[0],d.path[1])
func begin(g:Node3D,d,seq:int)->bool:
 if phase!="idle" or seq<=0 or seq!=d.actual_step_count or not edge_signature(d) or d.at.distance_to(ORIGIN)>.025:return false
 var b:=g.get("body") as CharacterBody3D
 if not is_instance_valid(b) or not b.is_on_floor() or b.global_position.distance_to(PLAYER_SITE)>.060:return false
 if d.stable_mode(g)!="open" or not is_instance_valid(d.source) or d.source.global_position.distance_to(d.at+SOURCE_OFFSET)>.003:return false
 if d.is_observed(g,d.at):return false
 var from:Vector3=d.at
 var n:=ceili(from.distance_to(CONTACT)/.035)
 for k in range(n+1):
  var p:=from.lerp(CONTACT,float(k)/n)
  if not grounded_clear(g,p) or d.is_observed(g,p):return false
 old_graph={"current":d.current,"target":d.target,"path":d.path.duplicate(),"cursor":d.cursor,"mode_required":d.mode_required}
 original=from;body_lock=b.global_position;near_sequence=seq;step_start=d.actual_step_count
 last_own_step=step_start;traversed=[from];phase="outbound";route_valid=true;epoch+=1
 return true
func owns()->bool:return phase in ["outbound","arrived","returning"]
func cancel(why:String)->void:
 if phase in ["outbound","arrived"]:
  phase="returning";reason=why
func step(g:Node3D,d,dt:float)->void:
 if not owns():return
 if not is_finite(dt) or dt<=0. or dt>.05:return
 if phase in ["outbound","arrived"] and not valid_site(g):cancel("player left fixed contact stance")
 if not live_context(g,d):
  cancel("source or original graph/door changed")
  return # safe freeze, never force old route through a moving door
 if phase=="arrived":return
 var goal:=CONTACT if phase=="outbound" else original
 if phase=="returning" and traversed.size()>1:goal=traversed[-2]
 if d.at.distance_to(goal)<.00001:
  if phase=="outbound":phase="arrived";return
  if traversed.size()>1:traversed.pop_back()
  if d.at.distance_to(original)<.00001 and traversed.size()==1:phase="returned"
  return
 if d.is_observed(g,d.at):return
 var next:Vector3=d.at.move_toward(goal,SPEED*dt)
 if d.is_observed(g,next) or not grounded_clear(g,d.at) or not grounded_clear(g,next):
  if phase=="outbound":cancel("actual route obstruction or observation")
  return
 var delta:float=d.at.distance_to(next)
 if delta<=0.:return
 d.at=next;d.source.global_position=next+SOURCE_OFFSET
 d.actual_move_count+=1;d.total_distance+=delta;d.step_dist+=delta;d.holding=false
 peak_step=maxf(peak_step,delta)
 if phase=="outbound":
  distance+=delta;traversed.append(next)
 else:
  returned_distance+=delta
  if next.distance_to(goal)<.00001 and traversed.size()>1:traversed.pop_back()
 if d.step_dist>=.48:
  d.step_dist-=.48
  var old:int=d.actual_step_count
  d.footstep(g)
  if d.actual_step_count>old:
   last_own_step=d.actual_step_count
   d.audible_last["actual_local_source_spur"]=true
   g.call("record","r50_actual_local_spur_footstep",{"actual_source_step":last_own_step,"actual_source":str(d.source.global_position),"source_footstep":d.audible_last.duplicate(true),"actual_spur_phase":phase,"old_graph_edge_not_reassigned":true})
 if phase=="outbound" and next.distance_to(CONTACT)<.00001:phase="arrived"
 elif phase=="returning" and next.distance_to(original)<.00001 and traversed.size()==1:phase="returned"
func arrived(g:Node3D,d)->bool:
 return phase=="arrived" and route_valid and valid_site(g) and live_context(g,d) and grounded_clear(g,d.at) and d.at.distance_to(CONTACT)<.001 and distance>=.65 and last_own_step>step_start
func proof()->Dictionary:
 return {"phase":phase,"reason":reason,"epoch":epoch,"original":str(original),"fixed_target":str(CONTACT),"player_lock":str(body_lock),"actual_outbound_m":distance,"actual_return_m":returned_distance,"max_native_step_m":peak_step,"actual_original_near_sequence":near_sequence,"actual_latest_spur_step":last_own_step,"signed_route_points":traversed.size(),"no_graph_anchor_reassignment":true}
