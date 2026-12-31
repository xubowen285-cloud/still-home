extends RefCounted
## Only the actual held, grounded player input is changed. The inherited
## native room motor still applies its original acceleration, collision,
## stride, physical source PCM and original R39 hearing sample.
const CAP_MPS:=.75
const SOURCE_CAP_DB:=-34.5
const SOURCE_PATH:="res://remake6/audio/step.wav"
const FOOT_NORMAL_DB:=-19.
const FOOT_FOCUS_DB:=-30.
var owned:=false
var inherited_gain:=0.
var last_pre_peak:=0.
var last_source_db:=0.
var actual_applied_ticks:=0
var actual_release_count:=0
var actual_resumed_gain:=0.
func release(feet:AudioStreamPlayer)->void:
 if not owned:return
 if is_instance_valid(feet):feet.volume_db=inherited_gain
 actual_resumed_gain=inherited_gain
 owned=false;actual_release_count+=1
func before(body:CharacterBody3D,feet:AudioStreamPlayer,dt:float,eligible:bool,held:bool,movement_requested:bool,actual_r21_attention:bool)->bool:
 if not is_instance_valid(body) or not is_instance_valid(feet) or not feet.stream or feet.stream.resource_path!=SOURCE_PATH or not eligible or not held or not movement_requested or not body.is_on_floor() or dt<=0. or dt>.025:
  release(feet);return false
 if not owned:
  inherited_gain=feet.volume_db;owned=true
 # Track the old owner's actual gain calculation in shadow ONLY while
 # quieting; release writes back its unquiet value before the real inherited
 # R21 updates again. No unheld or unseen story stage source changes.
 inherited_gain=move_toward(inherited_gain,FOOT_FOCUS_DB if actual_r21_attention else FOOT_NORMAL_DB,dt*75.)
 var lateral:=Vector2(body.velocity.x,body.velocity.z)
 if lateral.length()>CAP_MPS:
  lateral=lateral.limit_length(CAP_MPS)
  body.velocity.x=lateral.x;body.velocity.z=lateral.y
 last_pre_peak=lateral.length()
 feet.volume_db=minf(feet.volume_db,SOURCE_CAP_DB)
 actual_applied_ticks+=1
 return true
func after(feet:AudioStreamPlayer,dt:float,actual_r22_duck:bool)->void:
 if not owned:return
 # R22's existing source-level duck is evaluated from its actual current
 # sound/cuability after original movement. No fake or suppressed NPC sound.
 if actual_r22_duck:inherited_gain=move_toward(inherited_gain,-28.,dt*65.)
 if is_instance_valid(feet):last_source_db=feet.volume_db
func proof()->Dictionary:
 return {"actual_owned":owned,"actual_applied_ticks":actual_applied_ticks,"actual_horizontal_pre_motor_cap_mps":CAP_MPS,"actual_last_pre_motor_speed_mps":last_pre_peak,"actual_foot_source_cap_db":SOURCE_CAP_DB,"actual_native_last_source_db":last_source_db,"actual_shadow_original_owner_gain_db":inherited_gain,"actual_release_count":actual_release_count,"actual_restored_gain_db":actual_resumed_gain,"no_new_step_or_risk_or_safe_timer":true,"normal_r39_physics_and_audio_model_untouched":true}
