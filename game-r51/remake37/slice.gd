extends "res://remake36/slice.gd"
## An optional familiar sound becomes unsettling once original family
## evidence and the father's warning establish its meaning. No additional
## jumpscare, screen effect, ghost model, forced check or identity assertion.
const MOTIF_FLOW=preload("res://remake37/bangle_echo_flow.gd")
const MOTIF_AUDIO=preload("res://remake37/bangle_echo_audio.gd")
var motif=MOTIF_FLOW.new()
var motif_audio=MOTIF_AUDIO.new()
var motif_ready:=false
var motif_trace:Dictionary={}
var motif_trace_delay:=0.
var original_sound_cooldown:=0.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r37_first_night.cfg")
func restore()->void:
 super.restore()
 var p:=portable_r28_path();var f:=ConfigFile.new()
 if p.is_empty() or f.load(p)!=OK:return
 motif.restore(next_flow.ring_inspected and bool(f.get_value("r37","familiar",false)),memory_discovered and next_flow.message_acknowledged and bool(f.get_value("r37","echo",false)),bool(f.get_value("r37","rechecked",false)))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var p:=portable_r28_path();var f:=ConfigFile.new()
 if f.load(p)!=OK:return false
 f.set_value("r37","familiar",motif.familiar)
 f.set_value("r37","echo",motif.emitted)
 f.set_value("r37","rechecked",motif.rechecked)
 return f.save(p)==OK
func _ready()->void:
 super._ready()
 if not active or not rest_ready:return
 if not motif_audio.install(self):stop("R37 actual original bangle sound or physical source unavailable");return
 motif_ready=true
 record("r37_original_ring_motif_sources_ready",{"actual":motif_audio.proof(),"same_old_story":true,"optional":true})
func actual_ring_interaction()->bool:
 if not motif_ready or dawn_installed or ring_lean.progress<.85 or inspect.current()!="ring":return false
 var q:Dictionary=inspect.metrics("ring")
 return bool(q.valid) and motif_audio.ring_unchanged()
func request_family_inspect()->bool:
 var real_ring:=actual_ring_interaction()
 var accepted:=super.request_family_inspect()
 if not accepted or not real_ring or original_sound_cooldown>0.:return accepted
 # Natural contact with the actually examined original ring, as in the
 # original author's object interaction. Never add an explanatory subtitle.
 if motif_audio.play_original():
  original_sound_cooldown=.85;sound_events+=1
  if motif.note_original(true,true):
   record("r37_actual_original_ring_contact_sound_established",{"audio":motif_audio.proof(),"actual_visible_ring":inspect.metrics("ring"),"reduced_mode":reduced_flicker,"no_claim_human_recognition":true});save()
  elif motif.note_recheck(true,motif_audio.ring_unchanged()):
   record("r37_player_can_recheck_unchanged_original_ring_after_bed_sound",{"audio":motif_audio.proof(),"actual_visible_ring":inspect.metrics("ring"),"no_identity_resolution":true});save()
 return accepted
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not motif_ready:return
 original_sound_cooldown=maxf(0.,original_sound_cooldown-dt)
 motif_audio.tick(dt)
 if not dawn_installed and motif.familiar and not motif.emitted:
  var actual_hold:bool=rest_attempt.phase=="hold" and not director.observed_now and rest_attempt.near_sequence>0 and director.actual_step_count>=rest_attempt.near_sequence
  var actual_bed:bool=bedside.active and not next_flow.message_open
  # Ray query only in the small actual opportunity, not every unrelated
  # walking frame. Real under-bed physical occlusion rather than camera UI.
  var hidden:bool=actual_hold and actual_bed and motif_audio.underbed_actual_occlusion()
  motif.step(dt,memory_discovered,next_flow.message_acknowledged,actual_bed,actual_hold,hidden,actual_hold and actual_bed and motif_audio.ring_unchanged())
  if motif.take_request():
   if motif_audio.play_echo():
    sound_events+=1;motif.note_echo(true)
    record("r37_actual_same_original_quiet_sound_from_hidden_bed",{"audio":motif_audio.proof(),"actual_rest":rest_attempt.status(),"original_memory_seen":memory_discovered,"no_forced_camera_or_explanatory_subtitle":true,"reduced_mode":reduced_flicker,"same_ring_not_moved":motif_audio.ring_unchanged()});save()
   else:
    # An occluded/changed situation may legitimately prevent the optional
    # event; don't fake the clue or break the original main progression.
    record("r37_optional_echo_refused_by_actual_physical_gate",{"still_original":motif_audio.ring_unchanged(),"actual_wood_occlusion":motif_audio.underbed_actual_occlusion()})
 motif_trace_delay-=dt
 if motif_trace_delay<=0.:
  motif_trace_delay=.25;motif_trace={"motif":motif.status(),"actual_sound_and_ring":motif_audio.proof(),"no_new_flash":true}
func _exit_tree()->void:
 if motif_ready:motif_audio.close()
 super._exit_tree()
