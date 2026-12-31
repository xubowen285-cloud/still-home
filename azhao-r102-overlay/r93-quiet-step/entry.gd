extends "../r90-ui-shell/entry.gd"
## Install only in an independent overlay rooted in the actual R90 v3 release.
## Existing original save slots and all original controls remain.
const R93_QUIET=preload("runtime/quiet_step.gd")
var r93_quiet=R93_QUIET.new()
var r93_hint_started:=false
var r93_hint_left:=0.
var r93_last_step:=0
func r93_actual_quiet_context()->bool:
 return active and not qa and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and stage=="r20_recheck_incense" and r39_ready and r55_acoustic!=null and r55_acoustic.listening_window() and r53_checkpoint_verified and not r53_early_failed and not threat.failed and not next_flow.message_open and not memory.active and not bedside.active and not dawn_installed and not day_enabled and is_instance_valid(body) and is_instance_valid(feet) and body.is_on_floor()
func _physics_process(dt:float)->void:
 var context:bool=r93_actual_quiet_context()
 var moving:bool=Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_D)
 var held:bool=Input.is_physical_key_pressed(KEY_SHIFT)
 var prior:bool=r93_quiet.owned
 # R21's original attention predicate in r20_recheck_incense is actual
 # kitchen_sound.playing. It still manages the real player source.
 var attention:bool=is_instance_valid(kitchen_sound) and kitchen_sound.playing
 var quiet:bool=r93_quiet.before(body,feet,dt,context,held,moving,attention)
 super._physics_process(dt)
 var duck:bool=director!=null and is_instance_valid(director.source) and director.source.playing and director.can_cue(self) and not dawn_installed
 r93_quiet.after(feet,dt,duck)
 if quiet!=prior and active:
  record("r93_actual_quiet_footstep_hold" if quiet else "r93_actual_quiet_footstep_released",{"actual_held":held,"actual_legal_context":context,"actual_physics_input":moving,"actual_body":str(body.global_position),"actual_quiet":r93_quiet.proof()})
 if quiet and active and not r39_last_stimulus.is_empty():
  var seq:int=int(r39_last_stimulus.get("sequence",0))
  if seq>r93_last_step and r39_last_stimulus.get("real_player_step",false):
   r93_last_step=seq
   record("r93_actual_real_quiet_footstep_receipt",{"actual_original_model":r39_last_stimulus.duplicate(true),"actual_original_accepted_sequence":director.investigation.accepted_sequence,"actual_source":str(director.at),"actual_quiet":r93_quiet.proof(),"no_new_danger_or_invisibility":true})
 elif not r39_last_stimulus.is_empty():r93_last_step=maxi(r93_last_step,int(r39_last_stimulus.get("sequence",0)))
 if not active:return
 # Brief actionable hint only where the old actual interaction prompt is
 # empty, never competing with an original recovery or action instruction.
 var now:bool=r93_actual_quiet_context()
 if now and not r93_hint_started and is_instance_valid(prompt) and prompt.text.is_empty():
  r93_hint_started=true;r93_hint_left=2.6
 if not now:r93_hint_left=0.
 elif r93_hint_left>0.:
  r93_hint_left=maxf(0.,r93_hint_left-dt)
  if is_instance_valid(prompt) and prompt.text.is_empty():prompt.text="Shift　轻步 · 仍可能被听见"
func _exit_tree()->void:
 if r93_quiet:r93_quiet.release(feet)
 super._exit_tree()
