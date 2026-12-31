extends RefCounted
## One callback to the original private telephone clip. Inherits the real
## stationary closed-door episode; does not own the actor or original voice.
const CLIP:="res://remake19/audio/hangup.wav"
const SHA:="36330b4d95843c35fe79afe514226012b1f696d51dba254c6a1cb2a8822475f9"
const SPACE=preload("res://remake16/acoustic_native.gd")
const BUS:="StillHomeR96ClosedDoorPhoneEcho"
const QUIET_SECONDS:=.36
var state:="waiting"
var source:AudioStreamPlayer3D
var space=SPACE.new()
var source_root:=Vector3.INF
var sequence:=0
var quiet_s:=0.
var clips:=0
var previous_source:=Vector3.INF
var previous_moves:=0
var previous_distance:=0.
var followed_distance:=0.
var followed_ticks:=0
var report:Dictionary={}
func proof()->Dictionary:return report.duplicate(true)
func phone_quiet(game:Node3D)->bool:
 return game.next_flow.message_acknowledged and not game.next_flow.message_open and is_instance_valid(game.phone_label) and game.phone_label.text.is_empty() and is_instance_valid(game.phone_light) and not game.phone_light.visible and is_instance_valid(game.phone_sound) and not game.phone_sound.playing
func physical_gate(game:Node3D,following:bool=false,dt:float=0.)->Dictionary:
 if not game.active or not game.r39_ready or not game.r38_ready or game.dawn_installed or game.bedside.active or game.threat.failed or game.threat.phase!="idle" or game.stage!="r20_end" or not game.memory_discovered:return {}
 if not is_instance_valid(game.r38_voice) or game.r38_voice.playing:return {}
 var d=game.director;var m=d.investigation
 if sequence<=0 or m.accepted_sequence!=sequence or m.phase not in ["investigate","search"] or m.age>=12. or (not following and d.at.distance_to(source_root)>=.004):return {}
 if str(m.last_plan.get("destination",""))!="bath_threshold" or int(m.last_plan.get("stimulus_sequence",0))!=sequence:return {}
 var p=game.r62_pressure
 if p.active or p.fired_sequence!=sequence or p.emission_root.distance_to(source_root)>=.004 or (not following and p.stationary_s<.25):return {}
 if d.stable_mode(game)!="closed" or int(d.last_investigative_step.get("actual_stimulus_sequence",0))!=sequence:return {}
 if following:
  # Exact original R22 advance speed .92 + at most .24m/s. A true
  # move increments the original count and total_distance once.
  var delta:float=d.at.distance_to(previous_source)
  var count_delta:int=d.actual_move_count-previous_moves
  var distance_delta:float=d.total_distance-previous_distance
  if dt<=0. or delta>1.16*dt+.0005 or not is_instance_valid(d.source) or d.source.global_position.distance_to(d.at+Vector3(0,.085,0))>=.003:return {}
  if delta>.00001 and (count_delta!=1 or absf(distance_delta-delta)>.0005):return {}
  if delta<=.00001 and (count_delta!=0 or absf(distance_delta)>.0005):return {}
 var fact:Dictionary=p.collect(game)
 for key in ["actual_closed","actual_same_hinge","actual_source_clear","actual_source_legitimate","actual_player_inside","actual_step_emitted_hidden","actual_door_blocks_ray","actual_rattle_idle","actual_live_memory"]:
  if not fact.get(key,false):return {}
 if not following and not fact.get("actual_sound_not_busy",false):return {}
 if int(fact.get("actual_leaf_blocking_rays",0))!=3 or float(fact.get("actual_player_sweep_m",0.))<=.285 or float(fact.get("actual_source_sweep_m",0.))<=.35:return {}
 var geo:Dictionary=p.actual_leaf_distance(game,d.at)
 if geo.is_empty() or geo.leaf_distance_m>.80 or geo.player_other_side_dot_m>=-.15:return {}
 var pos:Vector3=d.at+Vector3(0,1.35,0) if following else source_root+Vector3(0,1.35,0)
 if pos.distance_to(game.cam.global_position)>2.4:return {}
 var blockage:float=space.blockage(game.cam.get_world_3d(),game.cam.global_position,pos,game.body.get_rid(),1)
 if blockage<.6:return {}
 return {"actual_closed":true,"actual_leaf_blocking_rays":3,"actual_live_memory_age_s":m.age,"actual_same_accepted_sequence":sequence,"actual_stationary_source":source_root,"actual_real_door_distance_m":geo.leaf_distance_m,"actual_other_side_dot_m":geo.player_other_side_dot_m,"actual_player_sweep_m":fact.actual_player_sweep_m,"actual_source_sweep_m":fact.actual_source_sweep_m,"actual_blocked_fraction":blockage,"actual_original_graph_plan":m.last_plan.duplicate(true)}
func refuse(game:Node3D,why:String)->void:
 state="refused";report.merge({"state":state,"reason":why,"actual_play_count":clips},true)
 game.record("r96_actual_closed_door_phone_echo_refused",proof())
func start(game:Node3D,fact:Dictionary)->bool:
 if not FileAccess.file_exists(CLIP) or FileAccess.get_sha256(CLIP)!=SHA:return false
 var clip:=load(CLIP) as AudioStreamWAV
 if not clip or clip.resource_path!=CLIP or clip.get_length()<=0. or clip.get_length()>1.5:return false
 source=AudioStreamPlayer3D.new();source.name="R96_ActualSamePrivateHangupAtDoor";source.stream=clip
 source.volume_db=2.;source.max_db=-3.;source.unit_size=1.30;source.max_distance=5.;source.max_polyphony=1
 game.add_child(source);source.global_position=source_root+Vector3(0,1.35,0)
 if not space.install(BUS,source):source.queue_free();source=null;return false
 space.smoothed=float(fact.actual_blocked_fraction)
 var acoustics:Dictionary=space.tick(game.cam.get_world_3d(),game.cam.global_position,source.global_position,game.body.get_rid(),1,.01667)
 source.play()
 if not source.playing:close();return false
 clips=1;state="playing"
 previous_source=game.director.at;previous_moves=game.director.actual_move_count;previous_distance=game.director.total_distance
 report.merge(fact,true);report.merge({"state":state,"actual_same_phone_clip":true,"actual_clip_path":CLIP,"actual_clip_sha256":SHA,"actual_clip_seconds":clip.get_length(),"actual_phone_silent":phone_quiet(game),"actual_source_position":source.global_position,"actual_listener":game.cam.global_position,"actual_original_breath_ended":true,"actual_quiet_gap_s":quiet_s,"actual_native_playing":source.playing,"actual_play_count":clips,"actual_space":acoustics,"no_new_actor_or_steering":true,"no_original_voice_or_risk_write":true},true)
 game.record("r96_actual_private_hangup_repeated_from_closed_door",proof())
 return true
func tick(game:Node3D,dt:float)->void:
 if state in ["refused","finished"]:return
 if not game.active or not game.r39_ready:return
 if state=="playing":
  # Existing warning/voice always wins; our private player never stops it.
  if not is_instance_valid(source):state="finished";return
  if not source.playing:state="finished";report["actual_clip_ended"]=true;report["state"]=state;game.record("r96_actual_closed_door_phone_echo_ended",proof());close();return
  var live:=physical_gate(game,true,dt)
  if live.is_empty() or not phone_quiet(game):
   source.stop();state="finished";report["actual_stopped_on_real_context_change"]=true;report["state"]=state;game.record("r96_actual_closed_door_phone_echo_ended",proof());close();return
  # Observe the native source, never drive it or the player.
  var actual_at:Vector3=game.director.at
  var travel:float=actual_at.distance_to(previous_source)
  if travel>.00001:followed_ticks+=1;followed_distance+=travel
  previous_source=actual_at;previous_moves=game.director.actual_move_count;previous_distance=game.director.total_distance
  source.global_position=actual_at+Vector3(0,1.35,0)
  var actual_space:Dictionary=space.tick(game.cam.get_world_3d(),game.cam.global_position,source.global_position,game.body.get_rid(),1,dt)
  report.merge({"actual_continuous_original_source_follow_ticks":followed_ticks,"actual_continuous_original_source_follow_distance_m":followed_distance,"actual_live_source_position":source.global_position,"actual_live_original_door_distance_m":live.actual_real_door_distance_m,"actual_live_space":actual_space,"actual_native_position_s":source.get_playback_position()},true)
  return
 if state=="waiting":
  var breath:Dictionary=game.r62_pressure.proof()
  if not breath.get("actual_clip_ended",false):return
  if breath.get("actual_ended_on_source_or_door_change",false) or breath.get("actual_relinquished_to_original_warning",false):refuse(game,"original breath did not finish naturally");return
  sequence=int(breath.get("actual_closed_before_same_accepted_seq",0));source_root=breath.get("actual_source",Vector3.INF)
  if sequence<=0 or not source_root.is_finite() or not breath.get("actual_breath_playing",false) or int(breath.get("actual_leaf_blocking_rays",0))!=3:refuse(game,"no exact original breath source");return
  state="quiet";report={"state":state,"actual_original_breath_ended":true,"actual_same_accepted_sequence":sequence,"actual_stationary_source":source_root}
 var fact:=physical_gate(game)
 if fact.is_empty():refuse(game,"same physical closed door episode no longer valid");return
 if not phone_quiet(game):quiet_s=0.;return
 quiet_s+=maxf(0.,dt)
 if quiet_s<QUIET_SECONDS:return
 if not start(game,fact):refuse(game,"original clip or space unavailable")
func close()->void:
 if is_instance_valid(source):source.stop()
 space.close()
 if is_instance_valid(source):source.queue_free()
 source=null
