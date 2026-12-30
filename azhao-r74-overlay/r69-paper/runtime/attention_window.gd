extends RefCounted
## An optional early household-attention handoff. Existing R53+R39 still own
## all story, dim ramp, visible pose checks, collision, persistence and danger.
const HANDOFF_DWELL:=.25
const READABLE_RANGE:=4.40
var baseline:=false
var baseline_forward:=Vector3.ZERO
var baseline_eye:=Vector3.ZERO
var attention_s:=0.
var armed:=false
var last_frame:=-1
var last_report:Dictionary={}
func proof()->Dictionary:return last_report.duplicate(true)
func sample_game(game:Node3D)->bool:
 if not game.paper_ready or not game.active or game.dawn_installed or game.threat.failed:return false
 # This upgrades the existing exposed-phone episode only. Other old late
 # authored interactions remain governed by their original code and save.
 if game.stage not in ["r19_phone","r19_call","r20_recheck_incense"]:return false
 # Once armed, original per-frame hidden/safe gates alone govern progress; do not interrupt its own successful motion.
 if armed:return true
 if game.paper_flow.clock.motion_consumed or game.paper.progress>0.:return false
 var n:=Engine.get_physics_frames()
 if n==last_frame:return armed
 last_frame=n
 var cam:=game.cam as Camera3D;var body:=game.body as CharacterBody3D
 if not is_instance_valid(cam) or not is_instance_valid(body):return false
 var forward:Vector3=-cam.global_basis.z
 var distance:float=cam.global_position.distance_to(game.paper_anchor)
 var known:bool=game.verified_photo or game.stage in ["r19_phone","r20_recheck_incense"]
 var read_count:int=game.paper.readable_samples() if not baseline else 0
 if not baseline and known and game.paper_flow.seen and read_count>=2 and body.is_on_floor() and distance<READABLE_RANGE:
  baseline=true;baseline_forward=forward;baseline_eye=cam.global_position
  game.record("r69_actual_normal_paper_attention_baseline",{"actual_eye":str(baseline_eye),"actual_forward":str(baseline_forward),"actual_readable_samples":read_count,"actual_root":str(game.paper_anchor)})
 if armed:return true
 if not baseline:return false
 var old_context:bool=game.stage=="r20_recheck_incense" and game.r53_vigil.heard and game.r53_vigil.checkpoint_valid and not game.r53_vigil.settled
 var lamp:bool=game.bedside_oil.active and is_instance_valid(game.bedside_oil.source)
 var root_safe:bool=game.shadow_form.global_position.distance_to(game.paper_anchor)<.004 and game.shadow_form.collision_layer==1
 if not old_context or not lamp or not root_safe or not body.is_on_floor() or distance>=READABLE_RANGE:
  attention_s=0.;return false
 # Only query the whole swept envelope after the actual prior normal view.
 var hidden:bool=not game.paper.would_be_observed()
 var looking:bool=game.r52_vigil_view()
 var shift_dot:float=baseline_forward.dot(forward)
 var eligible:bool=old_context and lamp and root_safe and hidden and looking and shift_dot<.60 and body.is_on_floor() and distance<READABLE_RANGE
 attention_s=attention_s+1./float(Engine.physics_ticks_per_second) if eligible else 0.
 last_report={"actual_normal_baseline":baseline,"actual_baseline_eye":baseline_eye,"actual_baseline_forward":baseline_forward,"actual_turn_dot":shift_dot,"actual_household_target":str(game.KITCHEN),"actual_kitchen_visible":looking,"actual_whole_sweep_unobserved":hidden,"actual_supported_lamp":lamp,"actual_anchor_safe":root_safe,"actual_same_original_echo":old_context,"actual_player_on_floor":body.is_on_floor(),"actual_distance_m":distance,"actual_attention_dwell_s":attention_s,"armed":false,"no_player_camera_or_source_write":true}
 if attention_s>=HANDOFF_DWELL and not armed:
  armed=true;last_report["armed"]=true
  game.record("r69_actual_voluntary_household_attention_handoff",proof())
 return armed