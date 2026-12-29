extends "res://remake20/slice.gd"
## R21: perceptual source hierarchy from measured R20 stereo Master.
## Same original 3D positions/waveforms/timings/door/collision/story.
## No overall Master gain or stinger; listener attention reduces masking locally.
const R21_SAVE:="r21_first_watch.cfg"
const KITCHEN_GAIN_DB:=5.
const DOOR_GAIN_DB:=-5.
const SOURCE_MAX_DB:=-6.
const FOOT_NORMAL_DB:=-19.
const FOOT_FOCUS_DB:=-30.
const INTERIOR_RAIN_NORMAL_DB:=-17.
const INTERIOR_RAIN_FOCUS_DB:=-24.
const INTERIOR_RAIN_QUIET_DB:=-29.
var last_r21_stage:=""
var quiet_hold:=0.
var r21_mix_state:Dictionary={}
var r21_visual

func r21_portable_path()->String:
 # Explicit path under existing portable game's root, never default OS userdata.
 var game_root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if game_root.is_empty() or not DirAccess.dir_exists_absolute(game_root):return ""
 return game_root.path_join("userdata").path_join(R21_SAVE)

func _ready()->void:
 super._ready()
 if not active:return
 save_path=r21_portable_path()
 if save_path.is_empty():stop("R21 requires the portable game root");return
 var visual_script:=load("res://remake21/visual_polish.gd") as Script
 if not visual_script:stop("R21 independent actual visual module missing");return
 r21_visual=visual_script.new()
 var scope:=OS.get_environment("SH_R21_VISUAL_CASE")
 if scope=="smoke_only":
  r21_visual.oil_enabled=false;r21_visual.door_enabled=false
 elif scope=="baseline":
  r21_visual.smoke_enabled=false;r21_visual.oil_enabled=false;r21_visual.door_enabled=false
 if not r21_visual.apply(self):stop("R21 actual visual candidate gate failed");return
 last_r21_stage=stage
 record("r21_source_mix_installed",{"kitchen_db":kitchen_sound.volume_db,"door_db":door_sound.volume_db,"kitchen_max_db":kitchen_sound.max_db,"door_max_db":door_sound.max_db,"feet_normal_db":FOOT_NORMAL_DB,"feet_motif_db":FOOT_FOCUS_DB,"master_unchanged":true})
 print("R21 independent portable save ",save_path)

func restore()->void:
 var path:=r21_portable_path()
 if path.is_empty():return
 var f:=ConfigFile.new()
 if f.load(path)==OK:
  var s:=str(f.get_value("progress","stage","r19_memorial"))
  if s in ["r19_memorial","r19_phone","r20_recheck_incense","r20_end"]:
   restored=true;stage=s

func make_audio()->void:
 super.make_audio()
 if not active:return
 # R20 actual first kitchen averaged -51.4/-48.1 dBFS; door near threshold
 # only -55...-62 dBFS, and the third kitchen transient masked by own footsteps.
 # Gain the source, retain actual spatial rays + distance + occlusion filter.
 kitchen_sound.volume_db=KITCHEN_GAIN_DB;kitchen_sound.max_db=SOURCE_MAX_DB
 door_sound.volume_db=DOOR_GAIN_DB;door_sound.max_db=SOURCE_MAX_DB
 feet.volume_db=FOOT_NORMAL_DB
 rain.volume_db=INTERIOR_RAIN_NORMAL_DB
 if is_instance_valid(rain_window):rain_window.volume_db=-15.

func _physics_process(dt:float)->void:
 if not active or not is_instance_valid(kitchen_sound) or not is_instance_valid(door_sound):
  super._physics_process(dt);return
 var kitchen_motif:=stage=="r19_invitation" and beat_index<4
 var door_motif:=stage=="r19_call" and (r20_knock_delay>=0. or door_sound.playing)
 var attention:=kitchen_motif or door_motif or kitchen_sound.playing
 if stage!=last_r21_stage:
  if stage=="r20_confirm_kitchen" or stage=="r20_recheck_incense":quiet_hold=1.35
  last_r21_stage=stage
 quiet_hold=maxf(0.,quiet_hold-dt)
 # Source-level ducking is a perceptual game mix, not a fake acoustic shadow:
 # own footsteps are still physically triggered, just quieter for the motif.
 var step_target:=FOOT_FOCUS_DB if attention else FOOT_NORMAL_DB
 var rain_target:=INTERIOR_RAIN_QUIET_DB if quiet_hold>0. else INTERIOR_RAIN_FOCUS_DB if attention else INTERIOR_RAIN_NORMAL_DB
 feet.volume_db=move_toward(feet.volume_db,step_target,dt*75.)
 rain.volume_db=move_toward(rain.volume_db,rain_target,dt*18.)
 super._physics_process(dt)
 # Original, nonmelodic low-pressure texture is below the cue, not foreground score.
 if stage=="r19_call" and tension_goal>-30.:tension_goal=-10.
 r21_mix_state={"kitchen_motif":kitchen_motif,"door_motif":door_motif,"attention":attention,"quiet_hold_s":quiet_hold,"feet_db":feet.volume_db,"rain_db":rain.volume_db,"window_rain_db":rain_window.volume_db if is_instance_valid(rain_window) else -99.,"kitchen_db":kitchen_sound.volume_db,"door_db":door_sound.volume_db,"tension_db":tension.volume_db,"tension_goal_db":tension_goal}
