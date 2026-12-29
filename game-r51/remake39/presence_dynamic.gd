extends "res://remake34/rest_presence.gd"
## Existing real source/audio/verified graph only. Adopt the one initialized
## controller (no duplicate audio bus, no second source). An actual heard
## footstep may redirect its NEXT edge, never teleport it to a player.
const MEMORY=preload("res://remake39/investigate_memory.gd")
const R39_HINGE:=Vector3(-1.50732133,1.31207692,1.31567321)
var investigation=MEMORY.new()
var entity
var active_stimulus:=0
var active_investigative_edge:=false
var return_edge:=false
var pressure_active:=false
var pressure_sequence:=0
var visual_suspended:=false
var visual_suspended_at:=Vector3.ZERO
var last_investigative_step:Dictionary={}
func adopt(old,new_attempt,new_entity)->bool:
 if not old or not is_instance_valid(old.source) or not is_instance_valid(old.hush):return false
 # Called before the first native physics tick, after original installation.
 if old.actual_move_count!=0 or not old.target.is_empty():return false
 graph=old.graph;anchors=old.anchors;edges=old.edges;at=old.at;current=old.current;dwell=old.dwell;source=old.source;hush=old.hush;space=old.space;probe_shape=old.probe_shape;attempt=new_attempt;entity=new_entity
 trace=old.trace.duplicate(true)
 return investigation.install(graph)
func has_entity()->bool:
 return entity!=null and entity.is_shown()
func is_observed(game:Node3D,point:Vector3,near_is_observed:=true,exclude_extra:RID=RID())->bool:
 if has_entity() and entity.would_be_observed(point):return true
 return super.is_observed(game,point,near_is_observed,exclude_extra)
func clear_position(game:Node3D,p:Vector3)->bool:
 if not super.clear_position(game,p):return false
 if not has_entity() or entity.can_move_to(p,0.):return true
 return suspend_visual_if_hidden("real_width_boundary")
func actual_width_path(points:Array[Vector3])->bool:
 if not has_entity():return true
 for i in range(points.size()-1):
  var a:=points[i];var b:=points[i+1];var count:=maxi(1,ceili(a.distance_to(b)/.18))
  var d:=b-a;var yaw:=atan2(d.x,d.z)
  for k in range(count+1):
   if not entity.can_fit_world_at(a.lerp(b,float(k)/count),yaw):return false
 return true
func all_hidden(game:Node3D,points:Array[Vector3])->bool:
 if not super.all_hidden(game,points):return false
 return actual_width_path(points) or suspend_visual_if_hidden("real_graph_width_boundary")
func suspend_visual_if_hidden(reason:String)->bool:
 if not has_entity():return true
 if not entity.can_hide_unseen(at) or not entity.suspend_hidden(at,reason):return false
 visual_suspended=true;visual_suspended_at=at;return true
func may_reveal_visual()->bool:
 if visual_suspended and at.distance_to(visual_suspended_at)>.40:visual_suspended=false
 return not visual_suspended
func actual_stimulus(evidence:Dictionary)->bool:
 if evidence.is_empty() or not evidence.has("listener_ear"):return false
 return investigation.remember(evidence,evidence.listener_ear)
func investigation_allowed(game:Node3D)->bool:
 # Original bedroom sequence remains separately authored; its real movement
 # and stillness rules take precedence. No investigation during daylight.
 var follow=game.get("next_flow")
 var early:bool=game.has_method("r53_actual_early_investigation") and bool(game.call("r53_actual_early_investigation"))
 return (early or (follow!=null and follow.message_acknowledged)) and not bool(game.get("dawn_installed")) and special_phase()=="idle"
func choose_edge(game:Node3D)->bool:
 if not investigation_allowed(game):return super.choose_edge(game)
 if investigation.phase=="search":return false
 if investigation.phase!="investigate":return super.choose_edge(game)
 if not target.is_empty() or is_observed(game,at):return false
 var mode:=stable_mode(game)
 if mode=="moving":return false
 var plan:Dictionary=investigation.plan(current,mode)
 if plan.is_empty():return false
 if str(plan.destination)==current:
  if investigation.arrive(current,at,mode):game.call("record","r39_actual_heard_position_search_begins",{"actual_plan":plan,"no_exact_current_player_target":true})
  return false
 var segments:Array=plan.edges
 if segments.is_empty():return false
 var edge:Dictionary=segments[0]
 var points:Array[Vector3]=[]
 for p in edge.waypoints:points.append(p)
 if points.size()<2 or points[0].distance_to(at)>.035:return false
 if not actual_width_path(points) and not suspend_visual_if_hidden("real_investigation_width_boundary"):return false
 # Only initial actual motion need be hidden. The next physical movement
 # tests each incremental position; later newly observed boundaries stop it.
 # This lets a source investigate a player's former footpoint without
 # falsely requiring that the player has already vacated every future point.
 var first:=at.move_toward(points[1],.035)
 if is_observed(game,first) or not clear_position(game,first):return false
 var row_modes:=0
 for row in edges:
  if (str(row.from)==current and str(row.to)==str(edge.to)) or (bool(row.get("bidirectional",false)) and str(row.from)==str(edge.to) and str(row.to)==current):
   row_modes=row.modes.size();break
 path=points;cursor=1;target=str(edge.to);mode_required="" if row_modes==3 else mode;holding=false;step_dist=0.;step_number=0
 active_stimulus=int(plan.stimulus_sequence);active_investigative_edge=true;return_edge=false
 game.call("record","r39_actual_last_heard_edge_begins",{"actual_stimulus_sequence":active_stimulus,"actual_heard_position":str(plan.heard_position),"from":current,"to":target,"actual_graph_path":points,"actual_initial_distance_m":at.distance_to(first),"physical_door_mode":mode,"entity_width_gate":has_entity(),"no_current_player_coordinate_target":true})
 return true
func rewind_if_real(game:Node3D)->bool:
 if return_edge or not active_investigative_edge or target.is_empty() or path.size()<2:return false
 var points:Array[Vector3]=[at]
 for i in range(mini(cursor-1,path.size()-1),-1,-1):
  if points[-1].distance_to(path[i])>.0001:points.append(path[i])
 if points.size()<2:return false
 if not all_hidden(game,points):return false
 var first:=at.move_toward(points[1],.035)
 if not clear_position(game,first):return false
 # We only return along positions already physically traversed; every
 # following point is retested with actual current door/capsule constraints.
 path=points;cursor=1;target=current;mode_required=stable_mode(game);holding=false;step_dist=0.;step_number=0;return_edge=true
 game.call("record","r39_actual_route_reverses_along_traversed_graph",{"actual_stimulus_sequence":active_stimulus,"actual_source":str(at),"real_previous_anchor":current,"actual_reverse_points":points,"physical_mode":mode_required,"no_teleport":true});return true
func advance(game:Node3D,dt:float)->void:
 if active_investigative_edge and not target.is_empty() and not return_edge:
  var mode:=stable_mode(game)
  if mode!="moving" and ((not mode_required.is_empty() and mode!=mode_required) or investigation.phase=="abandoned"):
   if not rewind_if_real(game):return
 var had_target:=not target.is_empty()
 super.advance(game,dt)
 if had_target and target.is_empty() and active_investigative_edge:
  if not return_edge and investigation.phase=="investigate" and stable_mode(game)!="moving":
   var plan:Dictionary=investigation.plan(current,stable_mode(game))
   if not plan.is_empty() and str(plan.destination)==current and investigation.arrive(current,at,stable_mode(game)):
    game.call("record","r39_actual_heard_position_search_begins",{"actual_plan":plan,"actual_arrival":str(at),"no_exact_current_player_target":true})
  active_investigative_edge=false;return_edge=false;active_stimulus=0
func footstep(game:Node3D)->void:
 var previous:=actual_step_count
 super.footstep(game)
 if active_investigative_edge and not return_edge and actual_step_count>previous:
  last_investigative_step={"actual_source_step":actual_step_count,"actual_stimulus_sequence":active_stimulus,"real_source":str(at),"source_step":audible_last.duplicate(true),"actual_graph_edge":target}
  game.call("record","r39_actual_investigative_footstep",last_investigative_step)
func resist_actual_door(game:Node3D,mode:String)->bool:
 if not mode in ["open","ajar"] or not investigation_allowed(game):return false
 if pressure_active:
  if float(game.get("r20_rattle_time"))>=0.:return true
  pressure_active=false
 if not bool(game.call("door_near")) or stable_mode(game)!="closed" or not target.is_empty() or current!="bath_threshold" or investigation.accepted_sequence<=0 or pressure_sequence==investigation.accepted_sequence:return false
 var player:=game.get("body") as CharacterBody3D
 if player.global_position.z<1.50 or player.global_position.x> -1.15 or is_observed(game,at) or not clear_position(game,at):return false
 var hinge_gap:=Vector2(at.x-R39_HINGE.x,at.z-R39_HINGE.z).length()
 if hinge_gap>1.0:return false
 var door_deg:=float(game.get("door_angle"))
 for i in 9:
  if float(game.call("sweep_gap",door_deg+4.*float(i)/8.))<.285:return false
 if float(game.get("r20_rattle_time"))<0.:
  var tick_audio:=load(ORIGINAL_AUDIO+"wood_tick_01.wav") as AudioStream
  if not tick_audio or not source:return false
  source.stream=tick_audio;source.global_position=at+Vector3(0.,.95,0.);source.play()
  if not source.playing:return false
  game.set("r20_rattle_time",0.);game.set("r20_door_rest",door_deg);since_door=0.;since_sound=0.
 pressure_active=true;pressure_sequence=investigation.accepted_sequence
 game.call("record","r39_actual_investigation_resists_real_door",{"actual_last_heard_sequence":pressure_sequence,"actual_exterior_anchor":current,"actual_source_position":str(at),"actual_hinge_gap_m":hinge_gap,"real_closed_angle":door_deg,"actual_physical_sweep_safe":true,"release_on_actual_leaf_settles":true,"no_forced_open":true});return true
func tick(game:Node3D,dt:float)->void:
 if investigation_allowed(game):investigation.tick(dt)
 elif investigation.phase in ["investigate","search"]:
  investigation.abandon()
  # Preserve an already physically traversed edge for the original authored
  # bedroom approach; release only the investigative ownership, no reset.
  active_investigative_edge=false;return_edge=false;active_stimulus=0
 if pressure_active and float(game.get("r20_rattle_time"))<0.:
  pressure_active=false;game.call("record","r39_actual_door_pressure_released",{"actual_last_heard_sequence":pressure_sequence,"physical_door_mode":stable_mode(game),"real_input_available":true})
 super.tick(game,dt)
 trace.merge({"r39_actual_investigation":investigation.proof(),"r39_last_investigative_step":last_investigative_step.duplicate(true),"r39_real_route_active":active_investigative_edge,"r39_real_reverse_edge":return_edge,"r39_pressure_active":pressure_active})
func reset_investigation()->void:
 investigation.abandon();active_stimulus=0;active_investigative_edge=false;return_edge=false;last_investigative_step={};pressure_active=false;visual_suspended=false
