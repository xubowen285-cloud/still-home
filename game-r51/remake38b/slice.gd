extends "res://remake38/slice.gd"
## Local repair of observed R38 return-ring audio rejection: keep physical E
## action immediate and the optional native sound delayed independently.
const R38B_QUEUE=preload("res://remake38b/contact_audio_queue.gd")
const R38B_RISK=preload("res://remake38b/threat_flow.gd")
var contact_queue=R38B_QUEUE.new()
var r38b_queue_trace:Dictionary={}
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r38b_first_night.cfg")
func _ready()->void:
 threat=R38B_RISK.new()
 super._ready()
func request_family_inspect()->bool:
 if not r38_ready or inspect.current()!="ring":return super.request_family_inspect()
 if ring_lean.progress<.85:
  say("在柜前蹲下细看。",2.0);return true
 var actual:Dictionary=inspect.metrics("ring")
 if not bool(actual.valid) or not motif_audio.ring_unchanged():return false
 # Exactly the original R34 physical E progression, before any audio wait.
 if next_flow.inspect_ring(true):
  say("奶奶从来不肯摘。",2.5)
  record("r34_actual_close_original_ring_observed",{"physical":actual,"lean":ring_lean.proof(),"no_claim_player_counted_the_bands":true});save()
 if original_sound_cooldown<=0. and contact_queue.accept(true,actual):
  record("r38b_actual_ring_contact_immediately_accepted",{"actual_original_ring":actual,"actual_lean":ring_lean.proof(),"no_sustained_camera_requirement":true})
 return true
func r38b_audio_active(p:AudioStreamPlayer)->bool:
 if not is_instance_valid(p) or not p.playing or not p.stream:return false
 return p.get_playback_position()<p.stream.get_length()-.012
func r38b_nearby_presence_audio()->bool:
 if not is_instance_valid(director.source) or not director.source.playing or not director.source.stream:return false
 return director.source.global_position.distance_to(cam.global_position)<3.3 and director.source.get_playback_position()<director.source.stream.get_length()-.012
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not r38_ready or not active:return
 if threat.outcome=="warning_audio_unavailable":
  rest_attempt.release_interruption()
  record("r38b_actual_warning_audio_unavailable_no_capture",{"limited_attempts":2,"no_phantom_warning_or_catch":true});threat.outcome=""
 if threat.failed or dawn_installed:
  contact_queue.cancel();return
 var near_ring:=cam.global_position.distance_to(motif_audio.ring.global_position)<1.80
 var quiet:=not r38b_audio_active(feet) and not r38b_nearby_presence_audio()
 var was:bool=contact_queue.pending
 contact_queue.step(dt,quiet,near_ring,motif_audio.ring_unchanged())
 var event:Dictionary=contact_queue.take()
 if not event.is_empty():
  if motif_audio.play_original():
   original_sound_cooldown=.85;sound_events+=1
   if motif.note_original(true,true):
    record("r37_actual_original_ring_contact_sound_established",{"audio":motif_audio.proof(),"actual_visible_ring":event,"reduced_mode":reduced_flicker,"no_claim_human_recognition":true,"actual_touch_accepted_before_audio_gap":true});save()
   elif motif.note_recheck(true,motif_audio.ring_unchanged()):
    record("r37_player_can_recheck_unchanged_original_ring_after_bed_sound",{"audio":motif_audio.proof(),"actual_visible_ring":event,"no_identity_resolution":true,"actual_touch_accepted_before_audio_gap":true});save()
  else:record("r38b_actual_prop_sound_refused",{"real_contact_still_recorded":true,"reason":"player did not actually play original sound"})
 elif was and not contact_queue.pending and not contact_queue.refusal.is_empty():
  record("r38b_actual_prop_sound_gap_cancelled",{"actual_prop_contact_unchanged":true,"reason":contact_queue.refusal})
 r38b_queue_trace={"pending":contact_queue.pending,"actual_quiet_gap_s":contact_queue.quiet_for,"actual_wait_s":contact_queue.age,"actual_feet_playing":feet.playing,"actual_nearby_presence_audio":r38b_nearby_presence_audio(),"actual_player_still_near_ring":near_ring,"actual_prop_cancellation":contact_queue.refusal}
