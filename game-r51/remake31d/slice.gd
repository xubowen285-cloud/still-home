extends "res://remake31b/slice.gd"
## Local sound correction only; master/rain/other audio unchanged. Reduced
## flicker uses the actual portable preference and doesn't replace dialogue.
const RECOMPOSED_MEMORY=preload("res://remake32/memory_host.gd")
const PERSON_AT_WINDOW=preload("res://remake31d/window_glimpse.gd")
var window_seen:=false
var window_seen_for:=0.
var window_entered:=false
var window_frames:=0
var restored_window_event:=false
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r31d_first_night.cfg")
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake31c/font/FirstNightR31c.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func _ready()->void:
 # R32 native same-camera actual composition improved; reject its separate
 # VCR LED art, no spurious extra local receiver enters production.
 memory=RECOMPOSED_MEMORY.new();glimpse=PERSON_AT_WINDOW.new()
 super._ready()
 if not active:return
 if restored_window_event:flame_clock.head_events=1
 # Actual R31b event only +1.12dB in L and -0.60dB in R over local floor.
 # Correct the original short physical local source, never other buses.
 spoon_tick_sound.volume_db=-17.
 accessibility_status.text="H　减少闪烁" if not reduced_flicker else "H　低闪烁模式已开"
 accessibility_status_left=4.
func _unhandled_input(event:InputEvent)->void:
 if not qa and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_H:
  if set_reduced_flicker(not reduced_flicker):
   accessibility_status.text="低闪烁模式：开" if reduced_flicker else "低闪烁模式：关"
   accessibility_status_left=2.
  else:
   accessibility_status.text="保存失败，请确认游戏目录可写。";accessibility_status_left=4.
  return
 super._unhandled_input(event)
func restore()->void:
 super.restore()
 var f:=ConfigFile.new();var path:=portable_r28_path()
 if meal_restored_complete and not path.is_empty() and f.load(path)==OK:
  restored_window_event=bool(f.get_value("r31d","window_glimpse_consumed",false))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var f:=ConfigFile.new();var path:=portable_r28_path()
 if f.load(path)!=OK:return false
 f.set_value("r31d","window_glimpse_consumed",meal.key_taken and flame_clock.head_events>0)
 if f.save(path)!=OK:return false
 return true
func tick_altar_glimpse(dt:float)->void:
 # Keep the physically separate old altar oil wick ordinary only; both
 # failed closet head compositions are not installed in this candidate.
 if not flame_ready:return
 var q:Dictionary=altar_clock.step(dt,{"event_kind":"none","reduced_flicker":reduced_flicker})
 altar.set_factor(q.factor)
 if art_b_ready:art_b.tick();photo_correction.refresh()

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
 # Before a ghost, the *same normal physical window region* must have
 # been actually viewable. The head geometry is hidden; only diagnostic
 # native world rays and projected bounds qualify the ordinary aperture.
 var window_possible:bool=false
 if meal_active and near_source and (not window_seen or flame_clock.phase=="dim"):
  window_possible=glimpse.can_glimpse()
 if window_possible and flame_clock.phase=="steady":
  window_seen_for+=dt
  if window_seen_for>=.24 and not window_seen:
   window_seen=true;record("r31d_actual_ordinary_window_witnessed",{"actual_window":glimpse.proof(),"actual_dwell":window_seen_for})
 elif not window_seen:window_seen_for=0.
 var head_eligible:bool=meal_active and near_source and window_seen and meal.heard_private_call_fact and (flame_clock.object_events>0 or meal.phase in [MEAL_FLOW.OFFER,MEAL_FLOW.FINISH])
 var event_kind:="object" if meal_active and spoon_seen and meal.witness_familiar and not storage_finished else "none"
 if head_eligible and flame_clock.head_events==0 and flame_clock.phase=="steady":
  event_kind="head"
  if not window_entered:
   window_entered=true;flame_clock.wait_left=minf(flame_clock.wait_left,flame_clock.rng.randf_range(1.60,2.80))
 elif flame_clock.phase!="steady":
  # Never convert an already opened object event into a head event. One
  # physical lamp controls one soft window and at most one event.
  event_kind=flame_clock.dip_kind if meal_active else "none"
 var q:Dictionary=flame_clock.step(dt,{"near_lamp":near_source,"event_kind":event_kind,"observed_before":spoon_seen,"swept_unseen":swept_unseen,"motion_safe":safe,"observed_after":spoon_after_time>=.18,"head_clear":head_eligible and window_possible,"reduced_flicker":reduced_flicker})
 oil.set_flame_factor(float(q.factor))
 var was_head:bool=glimpse.shape.visible
 var target_head:bool=q.head_visible and window_possible
 if was_head!=target_head:
  if not glimpse.set_glimpse(target_head) and target_head:target_head=false
  if target_head:
   record("r31d_real_window_person_during_low_oil_window",{"physical":glimpse.proof(),"actual_oil":oil.proof(),"native_observer":str(cam.global_position),"actual_rays":glimpse.visible_samples(),"no_forced_camera":true})
  elif was_head:
   record("r31d_real_window_again_empty",{"actual_empty":not glimpse.shape.visible,"actual_frames":window_frames,"actual_oil":oil.proof()})
 if glimpse.shape.visible:window_frames+=1
 glimpse.tick()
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
  flame_trace_delay=.25;flame_trace={"clock":flame_clock.status(),"actual_spoon":spoon.proof(),"oil":oil.proof(),"observed_before":spoon_seen,"actual_observation":actual_observation,"swept_unseen":swept_unseen,"physical_motion_safe":safe,"window":glimpse.proof(),"window_seen":window_seen,"actual_window_active_frames":window_frames}
