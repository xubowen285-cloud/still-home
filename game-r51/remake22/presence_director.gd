extends RefCounted
## R22 hidden-footstep director: source travels on verified real adjacent floor paths.
## No visible creature, no random teleport. A later mysterious silhouette is a distinct
## material trace, not a conclusion about the identity of the footsteps.
const ACOUSTICS=preload("res://remake16/acoustic_native.gd")
const ORIGINAL_AUDIO="res://remake22/audio/"
const GRAPH_PATH="res://remake22/presence_graph.json"
const OFFSETS=[Vector3(0,.21,0),Vector3(0,.84,0),Vector3(0,1.47,0),Vector3(0,1.66,0),Vector3(.21,.21,0),Vector3(-.21,.21,0),Vector3(0,.21,.21),Vector3(0,.21,-.21),Vector3(.21,.84,0),Vector3(-.21,.84,0),Vector3(0,.84,.21),Vector3(0,.84,-.21),Vector3(.21,1.47,0),Vector3(-.21,1.47,0),Vector3(0,1.47,.21),Vector3(0,1.47,-.21)]
var graph:Dictionary={}
var anchors:Dictionary={}
var edges:Array=[]
var source:AudioStreamPlayer3D
var hush:AudioStreamPlayer
var space=ACOUSTICS.new()
var at:=Vector3.ZERO
var current:="kitchen_center"
var target:=""
var previous_anchor:=""
var path:Array[Vector3]=[]
var cursor:=0
var mode_required:=""
var hidden_time:=0.
var dwell:=1.18
var since_sound:=30.
var since_door:=30.
var step_dist:=0.
var step_number:=0
var total_distance:=0.
var cache_timer:=0.
var visible_names:Array[String]=[]
var hidden_names:Array[String]=[]
var observed_now:=false
var previous_observed:=false
var holding:=false
var actual_move_count:=0
var actual_step_count:=0
var skipped_steps:=0
var actual_holds:=0
var near_announced:=false
var audible_last:Dictionary={}
var trace:Dictionary={}
var probe_shape:=CapsuleShape3D.new()

func v(a:Array)->Vector3:
 return Vector3(float(a[0]),0.,float(a[1]))

func install(game:Node3D)->bool:
 if not FileAccess.file_exists(GRAPH_PATH):return false
 var raw=JSON.parse_string(FileAccess.get_file_as_string(GRAPH_PATH))
 if not raw is Dictionary or not raw.has("anchors") or not raw.has("edges"):return false
 graph=raw;anchors=graph["anchors"];edges=graph["edges"]
 if not anchors.has(current) or anchors.size()<8:return false
 at=v(anchors[current]["xz"])
 probe_shape.radius=.21;probe_shape.height=1.52
 source=AudioStreamPlayer3D.new();source.name="R22_ActualMovingFootstepSource"
 game.add_child(source);source.global_position=at+Vector3(0,.085,0)
 source.volume_db=-6.;source.max_db=-7.;source.unit_size=1.15;source.max_distance=13.;source.max_polyphony=1
 if not space.install("StillHomeR22HiddenPresence",source):return false
 hush=AudioStreamPlayer.new();hush.name="R22_LowPressureRoomBed";game.add_child(hush)
 hush.stream=load("res://remake20/audio/first_watch_pressure.wav") as AudioStream
 if hush.stream==null:return false
 hush.volume_db=-60.
 game.call("record","r22_presence_initial",{"anchor":current,"actual_source_position":[at.x,.085,at.z],"identity":"unconfirmed"})
 return true

func is_observed(game:Node3D,point:Vector3,near_is_observed:=true,exclude_extra:RID=RID())->bool:
 var camera:=game.get("cam") as Camera3D
 var player:=game.get("body") as CharacterBody3D
 if not camera or not player:return true
 var gap:=Vector2(point.x-player.global_position.x,point.z-player.global_position.z).length()
 if near_is_observed and gap<.85:return true
 var dims:=camera.get_viewport().get_visible_rect().size
 if dims.x<2 or dims.y<2:return true
 var exceptions:Array[RID]=[player.get_rid()]
 if exclude_extra.is_valid():exceptions.append(exclude_extra)
 var world:=camera.get_world_3d().direct_space_state
 for offset in OFFSETS:
  var sample:Vector3=point+offset
  if camera.is_position_behind(sample):continue
  var uv:=camera.unproject_position(sample)/dims
  # Conservative extra frustum margin avoids edge-entry pops.
  if uv.x<-.025 or uv.x>1.025 or uv.y<-.025 or uv.y>1.025:continue
  var query:=PhysicsRayQueryParameters3D.create(camera.global_position,sample,1,exceptions)
  if world.intersect_ray(query).is_empty():return true
 return false

func clear_position(game:Node3D,p:Vector3)->bool:
 var player:=game.get("body") as CharacterBody3D
 if Vector2(p.x-player.global_position.x,p.z-player.global_position.z).length()<.85:return false
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=probe_shape;query.transform=Transform3D(Basis.IDENTITY,p+Vector3(0,.795,0))
 query.collision_mask=1
 var excluded:Array[RID]=[player.get_rid()]
 query.exclude=excluded
 query.collide_with_areas=false;query.collide_with_bodies=true
 return player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func stable_mode(game:Node3D)->String:
 var mode:=str(game.get("door_open_mode"))
 var d:=float(game.get("door_angle"))
 if mode=="open" and absf(d-48.)<.12:return "open"
 if mode=="closed" and absf(d+24.)<.12:return "closed"
 if mode=="ajar" and absf(d+11.)<.12:return "ajar"
 return "moving"

func all_hidden(game:Node3D,points:Array[Vector3])->bool:
 if points.size()<2:return false
 # The source does not jump from endpoint to endpoint. Reject edges with actual
 # visible intermediate samples, then probe every actual movement step again.
 for i in range(points.size()-1):
  var a:=points[i];var b:=points[i+1];var n:=maxi(1,ceili(a.distance_to(b)/.23))
  for k in range(n+1):
   if is_observed(game,a.lerp(b,float(k)/n)):return false
 return true

func choose_edge(game:Node3D)->bool:
 if not target.is_empty() or is_observed(game,at):return false
 var mode:=stable_mode(game)
 if mode=="moving":return false
 var player:=game.get("body") as CharacterBody3D
 var best_score:=-10000.
 var best_target:=""
 var best_path:Array[Vector3]=[]
 var best_required:=""
 var stage:=str(game.get("stage"))
 for row in edges:
  var other:=""
  var reverse:=false
  if str(row["from"])==current:other=str(row["to"])
  elif bool(row.get("bidirectional",false)) and str(row["to"])==current:other=str(row["from"]);reverse=true
  if other.is_empty() or not anchors.has(other) or not row["modes"].has(mode):continue
  if other=="bedside_shadow":continue # physical ambiguous form occupies this exact anchor
  var raw:Array=row["modes"][mode]["waypoints_xz"]
  var pts:Array[Vector3]=[]
  for pos in raw:pts.append(v(pos))
  if reverse:pts.reverse()
  if pts[0].distance_to(at)>.06:continue
  if not all_hidden(game,pts):continue
  var dest:=pts[-1];var pd:=Vector2(dest.x-player.global_position.x,dest.z-player.global_position.z).length()
  if pd<.95:continue
  var oldd:=Vector2(at.x-player.global_position.x,at.z-player.global_position.z).length()
  var score:=(oldd-pd)*1.35
  if other==previous_anchor:score-=.85
  if stage=="r19_phone" and other=="bath_threshold":score+=.72
  if stage=="r20_recheck_incense" and (other.begins_with("bed") or other=="dining_aisle"):score+=1.1
  # Stable, action-dependent choice; not random events or fixed teleport timers.
  score+=minf(.18,float(actual_move_count%3)*.025)
  if score>best_score:
   best_score=score;best_target=other;best_path=pts
   best_required="" if row["modes"].size()==3 else mode
 if best_target.is_empty():return false
 path=best_path;cursor=1;target=best_target;mode_required=best_required;holding=false
 step_dist=0.;step_number=0
 var out:Array=[]
 for p in path:out.append([p.x,p.y,p.z])
 game.call("record","r22_presence_edge_start",{"from":current,"to":target,"physical_path":out,"mode":mode,"all_initial_samples_unobserved":true})
 return true

func can_cue(game:Node3D)->bool:
 var stage:=str(game.get("stage"))
 if stage=="r19_invitation" or stage=="r19_call":return false
 var scrape:=game.get("scrape_sound") as AudioStreamPlayer3D
 if scrape and scrape.playing:return false
 return true

func footstep(game:Node3D)->void:
 step_number+=1
 # Mostly human cadence: one step can be inexplicably silent although the
 # continuous source moves; the next audible step is at its true closer locus.
 if step_number%4==3:
  skipped_steps+=1
  game.call("record","r22_presence_silent_step",{"position":[at.x,.085,at.z],"world_distance_m":total_distance})
  return
 if since_sound<.29 or not can_cue(game):return
 var file:="s23_slipper_0"+str(1+((actual_step_count+step_number)%3))
 var stream:=load(ORIGINAL_AUDIO+file+".wav") as AudioStream
 if not stream:return
 source.stream=stream;source.global_position=at+Vector3(0,.085,0);source.play()
 since_sound=0.;actual_step_count+=1
 var camera:=game.get("cam") as Camera3D
 var distance:=source.global_position.distance_to(camera.global_position)
 audible_last={"file":file,"source":[source.global_position.x,source.global_position.y,source.global_position.z],"distance_m":distance,"actual_edge_from":current,"actual_edge_to":target,"visible_at_emit":is_observed(game,at),"duration":stream.get_length(),"spatial":true,"phase":str(game.get("stage"))}
 game.call("record","r22_unseen_humanlike_step",audible_last)

func advance(game:Node3D,dt:float)->void:
 if target.is_empty() or path.size()<2 or cursor>=path.size():return
 var mode:=stable_mode(game)
 if (not mode_required.is_empty() and mode!=mode_required) or is_observed(game,at):
  if not holding:
   holding=true;actual_holds+=1
   game.call("record","r22_presence_holds_when_observed_or_door_moves",{"position":[at.x,at.y,at.z],"edge_to":target,"current_observed":is_observed(game,at),"actual_door_mode":mode})
  return
 var player:=game.get("body") as CharacterBody3D
 var speed:=.92+clampf(Vector2(player.velocity.x,player.velocity.z).length()*.14,0.,.24)
 var next:=at.move_toward(path[cursor],speed*dt)
 if is_observed(game,next) or not clear_position(game,next):
  if not holding:
   holding=true;actual_holds+=1
   game.call("record","r22_presence_holds_at_real_boundary",{"position":[at.x,at.y,at.z],"candidate":[next.x,next.y,next.z],"edge_to":target})
  return
 holding=false
 var delta:=at.distance_to(next)
 if delta<=0.:return
 at=next;source.global_position=at+Vector3(0,.085,0)
 total_distance+=delta;step_dist+=delta;actual_move_count+=1
 if step_dist>=.48:
  step_dist-=.48
  if not is_observed(game,at):footstep(game)
 if at.distance_to(path[cursor])<.001:
  cursor+=1
  if cursor>=path.size():
   previous_anchor=current;current=target;target="";path.clear();cursor=0;mode_required=""
   dwell=1.45+clampf(Vector2(player.velocity.x,player.velocity.z).length()*.35,0.,.62)
   hidden_time=0.
   game.call("record","r22_presence_edge_end",{"anchor":current,"actual_position":[at.x,at.y,at.z],"world_distance_m":total_distance})

func refresh(game:Node3D)->void:
 visible_names.clear();hidden_names.clear()
 for name in anchors:
  if name=="bedside_shadow":continue
  if is_observed(game,v(anchors[name]["xz"])):visible_names.append(str(name))
  else:hidden_names.append(str(name))

func tick(game:Node3D,dt:float)->void:
 if not source:return
 since_sound+=dt;since_door+=dt;cache_timer-=dt
 if cache_timer<=0.:refresh(game);cache_timer=.14
 observed_now=is_observed(game,at)
 if observed_now:hidden_time=0.
 else:hidden_time+=dt
 if previous_observed and not observed_now:dwell=minf(dwell,.66)
 previous_observed=observed_now
 if target.is_empty() and not observed_now and hidden_time>dwell:
  if not choose_edge(game):hidden_time=maxf(0.,hidden_time-.18)
 else:advance(game,dt)
 var camera:=game.get("cam") as Camera3D
 var player:=game.get("body") as CharacterBody3D
 var stage:=str(game.get("stage"))
 var distance:=source.global_position.distance_to(camera.global_position)
 var acoustics:Dictionary=space.tick(camera.get_world_3d(),camera.global_position,source.global_position,player.get_rid(),1,dt)
 # Real door response outside original scripted call: source must actually be
 # at the exterior near threshold, hidden, and existing door movement is safe.
 if stage!="r19_call" and current=="bath_threshold" and target.is_empty() and stable_mode(game)=="closed" and not observed_now and distance<2.3 and since_door>14. and float(game.get("r20_rattle_time"))<0. and float(game.call("sweep_gap",-20.))>.285:
  game.set("r20_rattle_time",0.);game.set("r20_door_rest",float(game.get("door_angle")));since_door=0.
  var click:=load(ORIGINAL_AUDIO+"wood_tick_01.wav") as AudioStream
  if click:
   source.stream=click;source.global_position=at+Vector3(0,.95,0);source.play()
  game.call("record","r22_unseen_presence_tests_closed_door",{"actual_source_position":[at.x,.95,at.z],"real_door_deg":float(game.get("door_angle")),"actual_source_anchor":current})
 if source.playing and can_cue(game):
  var feet:=game.get("feet") as AudioStreamPlayer
  feet.volume_db=move_toward(feet.volume_db,-28.,dt*65.)
 var target_bed:=-60.
 if stage!="r19_call" and hidden_names.size()>0:
  target_bed=lerpf(-22.,-13.,clampf((3.8-distance)/2.8,0.,1.))
 if target_bed>-59. and not hush.playing:hush.play()
 hush.volume_db=move_toward(hush.volume_db,target_bed,dt*9.)
 if hush.volume_db< -59. and target_bed< -59. and hush.playing:hush.stop()
 trace={"current_anchor":current,"target_anchor":target,"actual_source_node_position":[source.global_position.x,source.global_position.y,source.global_position.z],"presence_floor_position":[at.x,at.y,at.z],"path_cursor":cursor,"door_mode":stable_mode(game),"observed_now":observed_now,"hidden_anchors":hidden_names.duplicate(),"visible_anchors":visible_names.duplicate(),"hidden_time":hidden_time,"dwell":dwell,"holding":holding,"actual_move_steps":actual_move_count,"actual_cues":actual_step_count,"silent_steps":skipped_steps,"actual_distance_m":total_distance,"actual_holds":actual_holds,"source_distance_m":distance,"actual_source_acoustic":acoustics,"hush_db":hush.volume_db,"last_actual_step":audible_last.duplicate()}

func close()->void:
 if is_instance_valid(source):source.stop()
 if is_instance_valid(hush):hush.stop()
 space.close()
