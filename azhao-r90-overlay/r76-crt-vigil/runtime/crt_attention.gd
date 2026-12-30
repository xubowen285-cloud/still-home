extends RefCounted
## Optional one-time authored CRT foreshadow after actual paper and real
## sound-memory investigation, with physical observation and source ownership.
const SHA:="e7f7232f9a4589f63be24c067bd0ac68451e1bec5f0ffe30fd683c6aa7391eed"
const ACOUSTICS=preload("../../r70-atmos/runtime/paper_acoustics.gd")
var visual
var source:AudioStreamPlayer3D
var acoustics=ACOUSTICS.new()
var host:Node3D
var ready:=false
var consumed:=false
var baseline:=false
var cursor:=0
var arm:Dictionary={}
var edge:Dictionary={}
var report:Dictionary={}
var observation_frame:=-1
var last_trace_frame:=-1
var clip_path:=""
func eligible(f:Dictionary)->bool:
 if consumed or f.get("consumed",true) or f.get("stage","")!="r20_recheck_incense":return false
 for k in ["active","baseline","paper_changed","real_sound_arm","screen_not_loaded","memory_inactive","screen_owner_clear","inactive_near_warning","threat_far","actual_same_room_audible","screen_hidden"]:
  if not f.get(k,false):return false
 return true
func consume()->void:consumed=true
func point(v:Variant)->Vector3:
 if v is Vector3:return v
 if v is Array and v.size()==3:return Vector3(float(v[0]),float(v[1]),float(v[2]))
 if v is String:
  var vals:Array=String(v).trim_prefix("(").trim_suffix(")").split(",")
  if vals.size()==3:return Vector3(float(vals[0]),float(vals[1]),float(vals[2]))
 return Vector3.INF
func inspect_trace()->void:
 if not host:return
 var rows:Array=host.trace
 if cursor>rows.size():
  cursor=0;arm={};edge={}
 for i in range(cursor,rows.size()):
  var row:Dictionary=rows[i]
  match str(row.get("event","")):
   "r55_actual_heard_step_arms_investigation":
    var m:Dictionary=row.get("actual_listener_snapshot",{})
    var seq:=int(row.get("accepted_sequence",0))
    if seq>int(row.get("actual_old_sequence",seq)) and seq==int(m.get("sequence",0)) and m.get("real_player_step",false) and m.get("audio_played",false) and m.get("actual_audible",false) and m.get("actual_occlusion_clear",false) and m.get("raw_source_hash_verified",false) and row.get("actual_checkpoint",{}).get("verified",false) and row.get("no_live_player_target",false):
     arm=row.duplicate(true);edge={}
   "r39_actual_last_heard_edge_begins":
    var seq:=int(row.get("actual_stimulus_sequence",0))
    var path:Array=row.get("actual_graph_path",[])
    var expected:Vector3=point(arm.get("actual_last_heard_point",""))
    var seen:Vector3=point(row.get("actual_heard_position",""))
    if not arm.is_empty() and seq==int(arm.get("accepted_sequence",0)) and path.size()>=2 and expected.is_finite() and seen.is_finite() and expected.distance_to(seen)<.001 and row.get("no_current_player_coordinate_target",false) and str(row.get("from",""))!=str(row.get("to","")):
     edge=row.duplicate(true)
 cursor=rows.size()
func owner_is_dark()->bool:
 var c=host.crt
 if not c or not host.crt_ready or not is_instance_valid(c.screen) or not is_instance_valid(c.glow) or not c.previous_screen:return false
 if c.loaded or c.inserted or host.memory.active:return false
 return c.screen.get_active_material(0)==c.previous_screen and absf(c.glow.light_energy)<.0001
func screen_observable_points()->int:
 var c=host.crt;var cam:Camera3D=host.cam;var body:CharacterBody3D=host.body
 if not is_instance_valid(c.screen) or not is_instance_valid(cam) or not is_instance_valid(body):return 0
 if cam.global_position.z>c.target("screen").z:return 0
 var mesh:MeshInstance3D=c.screen;var a:=mesh.get_aabb();var n:=0
 var ex:Array[RID]=[body.get_rid()]
 if is_instance_valid(c.support_body):ex.append(c.support_body.get_rid())
 var points:Array[Vector3]=[a.get_center()]
 for x in [.18,.82]:
  for y in [.18,.82]:
   points.append(a.position+Vector3(a.size.x*x,a.size.y*y,a.size.z*.5))
 for p in points:
  var to:=mesh.to_global(p)
  if not cam.is_position_in_frustum(to) or cam.global_position.distance_to(to)>4.5:continue
  var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,to,1,ex);ray.collide_with_areas=false
  var h:=cam.get_world_3d().direct_space_state.intersect_ray(ray)
  if h.is_empty() or Vector3(h.position).distance_to(to)<.04:n+=1
 return n
func install(game:Node3D,visual_driver)->bool:
 if ready or not is_instance_valid(game) or not game.crt_ready or not owner_unbound_safe(game):return false
 host=game;visual=visual_driver
 if not visual or not visual.install(game.crt,game.memory):return false
 clip_path=get_script().resource_path.get_base_dir().path_join("crt_short_hiss.wav")
 if FileAccess.get_sha256(clip_path)!=SHA:return false
 var clip:=AudioStreamWAV.load_from_file(clip_path)
 if not clip or absf(clip.get_length()-.94)>.001:return false
 source=AudioStreamPlayer3D.new();source.name="R76_ActualCRTSingleSignalHiss";source.stream=clip
 source.volume_db=-9.;source.max_db=-5.;source.unit_size=1.3;source.max_distance=6.;source.max_polyphony=1
 game.add_child(source);source.global_position=game.crt.glow.global_position
 if is_instance_valid(game.crt.support_body):acoustics.prop_rid=game.crt.support_body.get_rid()
 if not acoustics.install("StillHomeR76PhysicalSignalHiss",source):
  source.queue_free();source=null;visual.cancel();return false
 # Restored paper alteration is not a fresh early episode. Never replay.
 consumed=game.paper.progress>.0001 or game.paper_flow.clock.motion_consumed
 cursor=game.trace.size();ready=true
 report={"actual_bound":true,"actual_restored_already_consumed":consumed,"actual_clip_sha":SHA,"actual_source":source.global_position,"original_CRT_owner":game.crt.screen.get_instance_id(),"no_new_character_or_camera":true}
 return true
func owner_unbound_safe(g:Node3D)->bool:
 return g.crt and is_instance_valid(g.crt.screen) and is_instance_valid(g.crt.glow) and not g.crt.loaded and not g.crt.inserted and not g.memory.active
func tick(dt:float)->void:
 if not ready or not is_instance_valid(host):return
 var game=host;var c=game.crt
 if visual.active:
  if not game.active or game.dawn_installed or c.loaded or c.inserted or game.memory.active or game.threat.failed:
   visual.cancel();if is_instance_valid(source):source.stop()
  else:
   visual.tick(dt)
   if visual.active and not report.get("actual_player_saw_pulse",false) and c.glow.light_energy>.015:
    var witness:=screen_observable_points()
    if witness>0:
     report["actual_player_saw_pulse"]=true;report["actual_visible_points_during_pulse"]=witness;report["actual_seen_glow_energy"]=c.glow.light_energy
     game.record("r76_actual_player_chose_to_verify_live_crt_signal",proof())
   if not visual.active and not report.get("actual_CRT_restored",false) and not c.loaded and not c.inserted and not game.memory.active:
    report["actual_CRT_restored"]=owner_is_dark()
    game.record("r76_actual_crt_returns_to_prior_dark_owner",proof())
 if is_instance_valid(source) and source.playing:
  if game.r38_voice.playing:
   source.volume_db=move_toward(source.volume_db,-26.,maxf(dt,0.)*70.)
  acoustics.tick(game.cam.get_world_3d(),game.cam.global_position,source.global_position,game.body.get_rid(),1,dt)
 if consumed or not game.active or game.dawn_installed or game.threat.failed:return
 if not game.paper_ready or not game.body.is_on_floor() or not owner_is_dark():return
 var fr:=Engine.get_physics_frames()
 if fr==last_trace_frame:return
 last_trace_frame=fr
 # Establish actual normally dark CRT within the player's freely chosen vision,
 # only before the paper even starts changing.
 if not baseline and game.paper.progress<.0001 and game.stage in ["r19_phone","r19_call","r20_recheck_incense"]:
  if fr%6!=0:return
  if c.can_see("screen",4.5):
   var count:=screen_observable_points()
   if count>0:
    baseline=true;observation_frame=fr
    game.record("r76_actual_normally_dark_crt_observed",{"actual_screen_points":count,"actual_eye":game.cam.global_position,"original_screen_owner":true,"not_loaded":true})
 if not baseline:return
 inspect_trace()
 if edge.is_empty() or game.paper.progress<.9999 or game.stage!="r20_recheck_incense":return
 var actual_distance:float=Vector2(game.director.at.x-game.body.global_position.x,game.director.at.z-game.body.global_position.z).length()
 report["last_real_gate_distance_m"]=actual_distance;report["last_real_threat_phase"]=game.threat.phase;report["last_real_breath_playing"]=game.r38_voice.playing
 if actual_distance<2.65 or game.threat.phase not in ["idle","armed"] or game.r38_voice.playing:
  report["last_actual_gate_refused"]="near original danger or active breath";return
 # Genuine locally reachable opportunity: sound path from actual CRT, not
 # player-attached source. Only examine this gate after original real edge starts.
 var at:Vector3=source.global_position;var listener:Vector3=game.cam.global_position
 if listener.distance_to(at)>4.5:
  report["last_actual_gate_refused"]="real CRT distance";return
 var blocked:float=acoustics.blockage(game.cam.get_world_3d(),listener,at,game.body.get_rid(),1)
 var screen_points:=screen_observable_points()
 var facts={"active":game.active,"stage":game.stage,"baseline":baseline,"paper_changed":game.paper.progress>=.9999,"real_sound_arm":not edge.is_empty(),"screen_not_loaded":not c.loaded and not c.inserted,"memory_inactive":not game.memory.active,"screen_owner_clear":owner_is_dark(),"inactive_near_warning":game.threat.phase in ["idle","armed"] and not game.r38_voice.playing,"threat_far":actual_distance>=2.65,"actual_same_room_audible":blocked<=.4,"screen_hidden":screen_points==0,"consumed":consumed}
 report["last_actual_gate_facts"]=facts;report["last_actual_gate_blocked"]=blocked;report["last_actual_gate_refused"]=""
 if not eligible(facts):
  report["last_actual_gate_refused"]="actual physical/attention facts refused";return
 # Start once; original plot still freely progresses even if player never looks.
 consume()
 if not visual.begin(game.reduced_flicker):
  report["actual_refused"]="visual owner or physical screen";return
 acoustics.smoothed=blocked
 var acoust:Dictionary=acoustics.tick(game.cam.get_world_3d(),listener,at,game.body.get_rid(),1,dt)
 source.play()
 if not source.playing:
  visual.cancel();report["actual_refused"]="original physical hiss did not start";return
 report.merge({"actual_pulse_started":true,"actual_real_audio_playing":true,"actual_real_edge":edge,"actual_baseline_frame":observation_frame,"actual_screen_points":screen_points,"actual_listener":listener,"actual_distance_m":listener.distance_to(at),"actual_threat_distance_m":actual_distance,"actual_source_blocked_fraction":blocked,"actual_acoustics":acoust,"actual_low_flicker_same_clue":game.reduced_flicker,"actual_visual":visual.proof(),"actual_no_live_tracking_or_forced_view":true,"file":clip_path,"spatial":true,"source":[at.x,at.y,at.z]},true)
 game.record("r76_actual_unexpected_crt_signal_after_real_footpoint",proof())
func close()->void:
 if visual:visual.cancel()
 if is_instance_valid(source):source.stop()
 if ready:acoustics.close()
 ready=false;source=null;host=null;visual=null
func proof()->Dictionary:return report.duplicate(true)
