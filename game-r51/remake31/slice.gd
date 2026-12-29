extends "res://remake30b/slice.gd"
## First genuine low-oil-practical horror beat. The original room, story,
## camera, collision and memory controls remain native and unchanged.
const OIL=preload("res://remake31/kerosene_practical.gd")
const SPOON=preload("res://remake31/spoon_memory.gd")
const FLAME=preload("res://remake31/flame_event_clock.gd")
const OBSERVER=preload("res://remake31/prop_observation.gd")
const HEAD=preload("res://remake31/closet_head_glimpse.gd")
const ALTAR=preload("res://remake31/altar_flame.gd")
const FAMILY=preload("res://remake31/storage_memory.gd")
# Rotation of the actual .194m spoon fits within .105m around each pivot on
# the exact signed .222m path. Expanded 4mm is conservative for all fractions.
const SPOON_SWEEP:=AABB(Vector3(2.071,.951,-1.449),Vector3(.248,.030,.438))
var oil=OIL.new()
var spoon=SPOON.new()
var flame_clock=FLAME.new()
var observer=OBSERVER.new()
var family=FAMILY.new()
var glimpse=HEAD.new()
var altar=ALTAR.new()
var altar_clock=FLAME.new()
var altar_eligible_entered:=false
var altar_last_phase:="steady"
var glimpsed_frames:=0
var saved_glimpse_consumed:=false
var flame_ready:=false
var reduced_flicker:=false
var spoon_seen:=false
var spoon_seen_time:=0.
var spoon_after_time:=0.
var observation_scan:=0.
var actual_observation:=false
var previous_flame_phase:="steady"
var previous_object_events:=0
var previous_discovery:=false
var saved_spoon_progress:=0.
var saved_spoon_discovered:=false
var spoon_tick_sound:=AudioStreamPlayer3D.new()
var flame_trace:Dictionary={}
var flame_trace_delay:=0.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r31_first_night.cfg")
func accessibility_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r31_accessibility.cfg")
func restore()->void:
 super.restore()
 var f:=ConfigFile.new();var path:=portable_r28_path()
 if meal_restored_complete and not path.is_empty() and f.load(path)==OK:
  saved_spoon_progress=clampf(float(f.get_value("r31","spoon_progress",0.)),0.,1.)
  saved_spoon_discovered=bool(f.get_value("r31","spoon_discovered",false)) and saved_spoon_progress>0.
  saved_glimpse_consumed=storage_tape_saved and bool(f.get_value("r31","closet_glimpse_consumed",false))
 var a:=ConfigFile.new();var access_path:=accessibility_path()
 if not access_path.is_empty() and a.load(access_path)==OK:reduced_flicker=bool(a.get_value("presentation","reduced_flicker",false))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var path:=portable_r28_path();var f:=ConfigFile.new()
 if f.load(path)!=OK:return false
 var stable_spoon:float=spoon.progress if flame_ready and meal.key_taken else 0.
 f.set_value("r31","spoon_progress",stable_spoon)
 f.set_value("r31","spoon_discovered",stable_spoon>0. and flame_clock.object_discovered)
 f.set_value("r31","closet_glimpse_consumed",storage_finished and altar_clock.head_events>0)
 if f.save(path)!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true
func set_reduced_flicker(value:bool)->bool:
 if not qa:
  var p:=accessibility_path()
  if p.is_empty():return false
  var f:=ConfigFile.new();f.set_value("presentation","reduced_flicker",value)
  if f.save(p)!=OK:return false
 reduced_flicker=value
 record("r31_accessible_reduced_flame",{"reduced":value,"still_has_actual_story_evidence":true});return true
func _ready()->void:
 super._ready()
 if not active:return
 if not oil.install(self) or not oil.activate(1.):stop("R31 real historic kerosene source could not install");return
 if not spoon.install(self) or not observer.prepare(spoon.spoon):stop("R31 exact original spoon and real observation unavailable");return
 if not family.install(self):stop("R31 actual family material evidence closure unavailable");return
 if not altar.install(self) or not glimpse.install(self):stop("R31 original altar or actual adult partial geometry unavailable");return
 flame_clock.reset(1029 if qa else int(Time.get_ticks_usec()))
 altar_clock.reset(2891 if qa else int(Time.get_ticks_usec()+971))
 if reduced_flicker:
  flame_clock.accessibility_mix=1.;altar_clock.accessibility_mix=1.
 if saved_glimpse_consumed:altar_clock.head_events=1
 if saved_spoon_progress>0.:
  spoon.set_progress(saved_spoon_progress);flame_clock.motion_progress=saved_spoon_progress;flame_clock.motion_consumed=true;flame_clock.object_events=1;flame_clock.object_discovered=saved_spoon_discovered
  previous_object_events=1;previous_discovery=saved_spoon_discovered
 add_child(spoon_tick_sound);spoon_tick_sound.name="R31_PhysicalSpoonWoodFoley";spoon_tick_sound.unit_size=1.;spoon_tick_sound.max_distance=4.;spoon_tick_sound.volume_db=-24.
 spoon_tick_sound.stream=load("res://remake22/audio/wood_tick_01.wav") as AudioStream
 flame_ready=true
 record("r31_real_lamp_spoon_and_family_objects_installed",{"oil":oil.proof(),"spoon":spoon.proof(),"family":family.proof(),"altar":altar.proof(),"actual_head":glimpse.proof(),"swept_observation_full_volume":str(SPOON_SWEEP),"reduced_flicker":reduced_flicker})
func _unhandled_input(event:InputEvent)->void:
 if not qa and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_H:
  if set_reduced_flicker(not reduced_flicker):
   say("Reduced flicker: ON" if reduced_flicker else "Reduced flicker: OFF",2.)
  else:say("保存失败，请确认游戏目录可写。",4.)
  return
 super._unhandled_input(event)
func tick_flame(dt:float)->void:
 if not flame_ready:return
 var near_source:=cam.global_position.distance_to(oil.source.global_position)<2.50 and body.position.x>.65 and body.position.z<.30
 var meal_active:bool=stage=="r20_end" and meal.phase in [MEAL_FLOW.INVITED,MEAL_FLOW.PASSING,MEAL_FLOW.GESTURE,MEAL_FLOW.RESPOND,MEAL_FLOW.OFFER,MEAL_FLOW.FINISH]
 # Only actual player exposure qualifies. A few true visible mesh probes must
 # remain readable for a brief dwell; a glance at the table's AABB is not enough.
 observation_scan-=dt
 if near_source and meal_active and observation_scan<=0.:
  observation_scan=.08;actual_observation=observer.is_observed(cam,body)
 elif not near_source or not meal_active:actual_observation=false
 if actual_observation and flame_clock.object_events==0:
  spoon_seen_time+=dt
  if spoon_seen_time>=.24 and not spoon_seen:
   spoon_seen=true;record("r31_actual_original_spoon_witnessed",{"actual":spoon.proof(),"dwell":spoon_seen_time})
 elif not spoon_seen:spoon_seen_time=0.
 if actual_observation and flame_clock.object_events>0 and flame_clock.phase=="steady":
  spoon_after_time+=dt
 else:spoon_after_time=0.
 var swept_unseen:=false
 if meal_active and near_source and spoon_seen and flame_clock.phase=="dim":
  swept_unseen=observer.swept_hidden(cam,SPOON_SWEEP)
 var body_at:=Vector3(body.global_position.x,.965742,body.global_position.z)
 var safe:=not SPOON_SWEEP.grow(.30).has_point(body_at)
 var event_kind:="object" if meal_active and spoon_seen and meal.witness_familiar and not storage_finished else "none"
 var q:Dictionary=flame_clock.step(dt,{"near_lamp":near_source,"event_kind":event_kind,"observed_before":spoon_seen,"swept_unseen":swept_unseen,"motion_safe":safe,"observed_after":spoon_after_time>=.18,"head_clear":false,"reduced_flicker":reduced_flicker})
 oil.set_flame_factor(float(q.factor))
 if q.phase!=previous_flame_phase:
  previous_flame_phase=q.phase
  if q.phase!="steady":record("r31_actual_flame_window",{"phase":q.phase,"factor":q.factor,"actual_wick_light":oil.source.light_energy,"event_kind":event_kind})
 if float(q.motion_delta)>0.:
  if not spoon.set_progress(q.motion_progress):stop("R31 real supported spoon motion failed");return
  if previous_object_events<flame_clock.object_events:
   previous_object_events=flame_clock.object_events
   if spoon_tick_sound.stream:
    spoon_tick_sound.global_position=spoon.target();spoon_tick_sound.play();sound_events+=1
   record("r31_actual_spoon_displaced_while_whole_path_hidden",{"physical":spoon.proof(),"native_camera":str(cam.global_position),"actual_swept_unseen":swept_unseen,"supported_motion":safe,"flame_factor":q.factor,"original_wood_foley":is_instance_valid(spoon_tick_sound.stream)})
 if flame_clock.object_discovered and not previous_discovery:
  previous_discovery=true
  record("r31_player_reobserves_changed_physical_spoon",{"physical":spoon.proof(),"actual_dwell":spoon_after_time,"true_recovered_light":oil.source.light_energy})
  if meal.key_taken:save()
 flame_trace_delay-=dt
 if flame_trace_delay<=0.:
  flame_trace_delay=.25;flame_trace={"clock":flame_clock.status(),"actual_spoon":spoon.proof(),"oil":oil.proof(),"observed_before":spoon_seen,"actual_observation":actual_observation,"swept_unseen":swept_unseen,"physical_motion_safe":safe}
func tick_altar_glimpse(dt:float)->void:
 if not flame_ready:return
 var near_source:bool=cam.global_position.distance_to(altar.source.global_position)<2.0
 var eligible:bool=stage=="r20_end" and meal.key_taken and storage.is_open() and near_source
 if eligible and not altar_eligible_entered:
  altar_eligible_entered=true
  # This lamp has already flickered gently throughout the chapter; the
  # change of physical closet state opens a single opportunity soon, not at
  # a predictable exact time or every flame pulse.
  altar_clock.wait_left=altar_clock.rng.randf_range(.95,1.75)
 var head_possible:bool=eligible and altar_clock.phase=="dim" and glimpse.can_glimpse()
 var q:Dictionary=altar_clock.step(dt,{"near_lamp":near_source,"event_kind":"head" if eligible else "none","head_clear":head_possible,"reduced_flicker":reduced_flicker})
 altar.set_factor(q.factor)
 # Both previous physically source-coupled reflections receive actual
 # changed source energy in the same physics step, not one frame delayed.
 if art_b_ready:art_b.tick();photo_correction.refresh()
 var was_visible:bool=glimpse.shape.visible
 var target_visible:bool=q.head_visible and head_possible
 if target_visible!=was_visible:
  if not glimpse.set_glimpse(target_visible) and target_visible:
   target_visible=false
  if target_visible:
   record("r31_actual_partial_head_in_real_closet_during_oil_dimming",{"head":glimpse.proof(),"oil":altar.proof(),"native_observer":str(cam.global_position),"actual_partial_rays":glimpse.visible_samples(),"no_forced_camera":true})
  elif was_visible:
   record("r31_actual_head_no_longer_present",{"actual_shape_visible":glimpse.shape.visible,"actual_frames":glimpsed_frames,"oil":altar.proof(),"same_physical_closet":true})
 if glimpse.shape.visible:glimpsed_frames+=1
 if q.phase!=altar_last_phase:
  altar_last_phase=q.phase
  if q.phase!="steady":record("r31_actual_altar_flame_window",{"phase":q.phase,"actual_altar":altar.proof(),"true_open_closet":storage.is_open()})
  elif altar_clock.head_events>0 and storage_finished:save()
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if active:tick_flame(dt);tick_altar_glimpse(dt)
func _exit_tree()->void:
 if is_instance_valid(spoon_tick_sound):spoon_tick_sound.stop()
 super._exit_tree()
