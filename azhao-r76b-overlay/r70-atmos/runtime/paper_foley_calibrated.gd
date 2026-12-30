extends RefCounted
## Single dry Foley from the existing family paper prop, not an entity or a cue
## that controls gameplay. Original R39 tick_form alone changes the real pose.
const ACOUSTICS=preload("paper_acoustics.gd")
const RAW_SHA="51363d15a071fd6671f822edb43448aa95af5972b260f9927b428b36a245905b"
const SOURCE_OFFSET:=Vector3(0,1.08,0)
var source:AudioStreamPlayer3D
var acoustics=ACOUSTICS.new()
var anchor:=Vector3.INF
var raw_path:=""
var played:=false
var ready:=false
var previous_progress:=0.
var before_hidden:=false
var eligible_before:=false
var last_frame:=-1
var played_count:=0
var report:Dictionary={}
func install(game:Node3D)->bool:
 if ready or not game.paper_ready or not is_instance_valid(game.shadow_form):return false
 anchor=game.paper_anchor
 acoustics.prop_rid=game.shadow_form.get_rid()
 if game.shadow_form.global_position.distance_to(anchor)>=.004:return false
 raw_path=get_script().resource_path.get_base_dir().path_join("paper_dry_fold_01.wav")
 if not FileAccess.file_exists(raw_path) or FileAccess.get_sha256(raw_path)!=RAW_SHA:return false
 var clip:=AudioStreamWAV.load_from_file(raw_path)
 if not clip or absf(clip.get_length()-.54)>.001:return false
 source=AudioStreamPlayer3D.new();source.name="R70_ActualPaperDryFold";source.stream=clip
 source.volume_db=-4.;source.max_db=-3.;source.unit_size=1.5;source.max_distance=6.5;source.max_polyphony=1
 game.add_child(source);source.global_position=anchor+SOURCE_OFFSET
 if not acoustics.install("StillHomeR70PaperDryFoley",source):source.queue_free();source=null;return false
 # Old restored or already consumed pose belongs to a prior event, not a new
 # sound. Keep clip silent across visible inspection, re-entry and reload.
 played=game.paper.progress>0. or game.paper_flow.clock.motion_consumed
 ready=true
 report={"actual_installed":true,"actual_raw_sha256":RAW_SHA,"actual_clip_seconds":clip.get_length(),"actual_world_source":source.global_position,"actual_raw_source":raw_path,"actual_original_paper_anchor":anchor,"actual_new_spatial_bus":source.bus,"actual_no_music_no_external_samples":true,"actual_restore_already_consumed":played,"actual_play_count":0,"actual_not_enemy_or_camera_source":true,"actual_only_own_prop_collider_excluded":true}
 return true
func before_tick(game:Node3D)->void:
 eligible_before=false;before_hidden=false
 if not ready or played or not game.active or not game.paper_ready or game.dawn_installed:return
 var n:=Engine.get_physics_frames()
 if n==last_frame:return
 last_frame=n
 previous_progress=float(game.paper.progress)
 # Old flame enters dim before any paper movement. No expensive world
 # visibility query while steady/fade or once our only sound was emitted.
 if game.paper_flow.clock.phase!="dim" or previous_progress>=1.:return
 if game.shadow_form.global_position.distance_to(anchor)>=.004:return
 before_hidden=not game.paper.would_be_observed()
 eligible_before=before_hidden and game.paper.root_supported()
func after_tick(game:Node3D,dt:float)->void:
 if not ready or not is_instance_valid(source):return
 var actual_pos:Vector3=anchor+SOURCE_OFFSET
 var w:World3D=game.cam.get_world_3d();var listener:Vector3=game.cam.global_position;var ex:RID=game.body.get_rid()
 if source.playing:
  acoustics.tick(w,listener,actual_pos,ex,1,dt)
 if played or not eligible_before or not before_hidden or game.dawn_installed or not game.active or not game.paper_ready:return
 var delta:float=float(game.paper.progress)-previous_progress
 if delta<=.0001 or absf(float(game.paper_flow.clock.motion_progress)-float(game.paper.progress))>.0001 or game.paper.would_be_observed():return
 if game.shadow_form.global_position.distance_to(anchor)>=.004 or not game.paper.root_supported():return
 if source.global_position.distance_to(actual_pos)>=.003 or source.playing:return
 acoustics.smoothed=acoustics.blockage(w,listener,actual_pos,ex,1)
 var q:Dictionary=acoustics.tick(w,listener,actual_pos,ex,1,dt)
 source.play()
 if not source.playing:return
 played=true;played_count+=1
 report.merge({"actual_play_count":played_count,"actual_pose_previous":previous_progress,"actual_pose_now":game.paper.progress,"actual_pose_delta":delta,"actual_progress_and_clock_match":true,"actual_whole_hidden_before_after":true,"actual_native_playing":source.playing,"actual_source_position":actual_pos,"actual_listener_position":listener,"actual_distance_m":listener.distance_to(actual_pos),"actual_source_gain_db":source.volume_db,"actual_attenuation_profile":q,"actual_r70_same_low_flicker_cue":game.reduced_flicker,"spatial":true,"source":[actual_pos.x,actual_pos.y,actual_pos.z],"file":raw_path},true)
 game.record("r70_actual_paper_crease_only_on_real_hidden_motion",proof())
func close()->void:
 if not ready:return
 if is_instance_valid(source):source.stop()
 acoustics.close()
 ready=false;source=null
func proof()->Dictionary:return report.duplicate(true)