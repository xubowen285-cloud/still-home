extends RefCounted
## Selects a physically reachable existing graph anchor using ONLY the last
## confirmed audible position. Never moves or spawns the director.
## Caller must supply actual playback, occlusion/audibility and listener evidence;
## this pure selector cannot itself prove audio was emitted or heard.
const MAX_RANGE:=3.8
const MAX_TARGET_GAP:=1.25
const MIN_MARGIN:=.03
const SEARCH_S:=2.2
const MAX_MEMORY_S:=12.
const MODES:=["open","ajar","closed"]
var graph:Dictionary={}
var seen_sequence:=0
var accepted_sequence:=0
var heard_position:=Vector3.ZERO
var age:=0.
var search_age:=0.
var phase:="empty"
var destination:=""
var last_plan:Dictionary={}
func v(raw:Array)->Vector3:
 return Vector3(float(raw[0]),0.,float(raw[1]))
func install(data:Dictionary)->bool:
 if not data.get("anchors") is Dictionary or not data.get("edges") is Array:return false
 if data.anchors.size()<2 or float(data.get("capsule_radius_m",0.))<.21:return false
 graph=data
 return true
func anchor_ok(name:String)->bool:
 if name=="bedside_shadow" or not graph.anchors.has(name):return false
 var row:Dictionary=graph.anchors[name]
 return bool(row.get("valid",false)) and bool(row.get("ground_ray",false)) and row.get("xz") is Array and row.xz.size()==2
func remember(evidence:Dictionary,listener_at:Vector3)->bool:
 if graph.is_empty():return false
 var seq:int=int(evidence.get("sequence",0))
 if seq<=seen_sequence:return false
 # Consume once even if invalid; stale replay cannot be promoted later.
 seen_sequence=seq
 if not bool(evidence.get("real_player_step",false)) or not bool(evidence.get("audio_played",false)) or not bool(evidence.get("actual_audible",false)):return false
 if not bool(evidence.get("actual_occlusion_clear",false)):return false
 if typeof(evidence.get("position"))!=TYPE_VECTOR3:return false
 var p:Vector3=evidence.position
 if not p.is_finite() or not listener_at.is_finite():return false
 if p.distance_to(listener_at)>MAX_RANGE:return false
 heard_position=p;accepted_sequence=seq;age=0.;search_age=0.;phase="investigate";destination="";last_plan={}
 return true
func link(row:Dictionary,origin:String,mode:String)->Dictionary:
 var child:="";var reverse:=false
 if str(row.get("from",""))==origin:child=str(row.get("to",""))
 elif bool(row.get("bidirectional",false)) and str(row.get("to",""))==origin:child=str(row.get("from",""));reverse=true
 if child.is_empty() or not anchor_ok(child):return {}
 if not row.get("modes") is Dictionary or not row.modes.has(mode):return {}
 var edge:Dictionary=row.modes[mode]
 if float(edge.get("lower_bound_margin_after_radius_m",0.))<MIN_MARGIN:return {}
 var points:Array=edge.get("waypoints_xz",[])
 if points.size()<2:return {}
 var path:=PackedVector3Array()
 for pt in points:
  if not pt is Array or pt.size()!=2:return {}
  var point:=v(pt)
  if not point.is_finite():return {}
  path.append(point)
 if reverse:path.reverse()
 if path[0].distance_to(v(graph.anchors[origin].xz))>.005 or path[-1].distance_to(v(graph.anchors[child].xz))>.005:return {}
 var length:=0.
 for i in range(path.size()-1):length+=path[i].distance_to(path[i+1])
 if not is_finite(length) or length<=0. or absf(length-float(edge.get("length_m",-1.)))>.005:return {}
 return {"to":child,"length_m":length,"waypoints":path,"mode":mode,"clearance_m":float(edge.lower_bound_margin_after_radius_m)}
func plan(origin:String,mode:String)->Dictionary:
 if phase!="investigate":return {}
 if not mode in MODES or not anchor_ok(origin):
  last_plan={};destination="";return {}
 var dist:Dictionary={origin:0.};var route:Dictionary={origin:[]};var pending:Array[String]=[origin]
 while not pending.is_empty():
  var idx:=0
  for i in range(pending.size()):
   if float(dist[pending[i]])<float(dist[pending[idx]]):idx=i
  var head:String=pending.pop_at(idx)
  for row in graph.edges:
   var edge:Dictionary=link(row,head,mode)
   if edge.is_empty():continue
   var child:String=edge.to;var cost:float=float(dist[head])+float(edge.length_m)
   if dist.has(child) and cost>=float(dist[child])-.0001:continue
   dist[child]=cost;var next_route:Array=route[head].duplicate();next_route.append(edge);route[child]=next_route
   if not pending.has(child):pending.append(child)
 # Nearest *reachable* physical anchor, but never investigate an unrelated
 # room when the remembered point is too far from the permitted component.
 var best:="";var gap:=INF;var best_cost:=INF
 for name in dist:
  var point:=v(graph.anchors[name].xz)
  var separation:=Vector2(point.x-heard_position.x,point.z-heard_position.z).length()
  if separation>MAX_TARGET_GAP:continue
  if separation<gap-.00001 or (absf(separation-gap)<.00001 and float(dist[name])<best_cost):
   best=name;gap=separation;best_cost=dist[name]
 if best.is_empty():last_plan={};destination="";return {}
 destination=best
 last_plan={"origin":origin,"destination":best,"edges":route[best],"physical_route_m":best_cost,"target_gap_m":gap,"door_mode":mode,"heard_position":heard_position,"stimulus_sequence":accepted_sequence,"no_current_player_position":true}
 return last_plan.duplicate(true)
func arrive(actual_anchor:String,actual_position:Vector3,actual_mode:String)->bool:
 if phase!="investigate" or destination.is_empty() or actual_anchor!=destination or not anchor_ok(actual_anchor):return false
 if not actual_mode in MODES or actual_mode!=last_plan.get("door_mode",""):return false
 if v(graph.anchors[actual_anchor].xz).distance_to(actual_position)>.035:return false
 phase="search";search_age=0.;return true
func tick(dt:float)->void:
 if phase not in ["investigate","search"]:return
 var elapsed:=clampf(dt,0.,.1)
 age+=elapsed
 if phase=="search":search_age+=elapsed
 if age>=MAX_MEMORY_S or search_age>=SEARCH_S:
  phase="abandoned";last_plan={};destination=""
func abandon()->void:
 if phase in ["investigate","search"]:phase="abandoned";last_plan={};destination=""
func proof()->Dictionary:
 return {"phase":phase,"last_seen_sequence":seen_sequence,"last_accepted_sequence":accepted_sequence,"last_heard_position":heard_position,"memory_age_seconds":age,"search_age_seconds":search_age,"destination":destination,"last_plan":last_plan.duplicate(true),"moves_native_source":false}
