extends RefCounted
## One actual original memorial/kitchen event accent. No added audio, light,
## identity, camera, story transition or risk manipulation. Art consumes factor.
const CHOP_PATH="res://remake19/audio/chop_01.wav"
const CHOP_SHA="761821a01b8f7e77418d72c4f6b05230de0b3f8bd763355511701c5a35fc3869"
const KITCHEN:=Vector3(-.14018,.93014,-2.79998)
const DURATION:=1.08
const ORDINARY_MIN:=.55
const REDUCED_MIN:=.86
var host:Node3D
var body:CharacterBody3D
var speaker:AudioStreamPlayer3D
var ui
var ready:=false
var original_sha_verified:=false
var cursor:=0
var memorial_seen:=false
var incense_seen:=false
var consumed:=false
var active:=false
var age:=0.
var factor:=1.
var last_position:=Vector3.ZERO
var actual_travel:=0.
var tutorial_retired:=false
var cue_receipt:Dictionary={}
var refusal:=""
var low_mode_at_start:=false
var low_limit:=false
func install(game:Node3D)->bool:
 if ready or not is_instance_valid(game):return false
 host=game;body=game.get("body") as CharacterBody3D;speaker=game.get("kitchen_sound") as AudioStreamPlayer3D;ui=game.get("r53_ui")
 var rows:Variant=game.get("trace")
 if not body or not speaker or not rows is Array or ui==null:return false
 original_sha_verified=FileAccess.file_exists(CHOP_PATH) and FileAccess.get_sha256(CHOP_PATH)==CHOP_SHA
 if not original_sha_verified:return false
 # Do not replay past history on a checkpoint/load. Only subsequently
 # recorded, actually occurring original E and first chop can arm this cue.
 cursor=rows.size();last_position=body.global_position;ready=true;return true
func retire_tutorial()->void:
 if tutorial_retired:return
 tutorial_retired=true
 # Preserve real Esc/manual controls, all subtitles/phone and contextual E.
 # This retires only the inherited one-time introductory countdown.
 if ui!=null and bool(ui.get("ready")):ui.set("intro_left",0.)
func try_cue(e:Dictionary)->bool:
 if consumed:return false
 consumed=true
 if not memorial_seen or not incense_seen or not bool(host.get("verified_photo")):refusal="no actual memorial/incense interaction";return false
 if str(host.get("stage"))!="r19_invitation" or str(e.get("stage",""))!="r19_invitation":refusal="outside actual first invitation";return false
 if not bool(e.get("spatial",false)) or str(e.get("file",""))!="chop_01":refusal="not actual original spatial chop";return false
 var t:Variant=e.get("seconds",null)
 if not (t is float or t is int) or absf(float(host.get("elapsed"))-float(t))>.10:refusal="old event not current actual beat";return false
 var p:Variant=e.get("source",null)
 if not p is Array or p.size()!=3:refusal="actual source position unavailable";return false
 var locus:=Vector3(float(p[0]),float(p[1]),float(p[2]))
 if locus.distance_to(KITCHEN)>.003 or speaker.global_position.distance_to(KITCHEN)>.003:refusal="original physical kitchen source differs";return false
 if not speaker.playing or not speaker.stream is AudioStreamWAV or speaker.stream.resource_path!=CHOP_PATH or absf(speaker.stream.get_length()-.378354166666667)>.002 or speaker.get_playback_position()>.25:
  refusal="actual original fresh PCM not playing";return false
 low_mode_at_start=bool(host.get("reduced_flicker"));low_limit=low_mode_at_start
 active=true;age=0.
 cue_receipt={"actual_first_chop_event":e.duplicate(true),"actual_player_memorial_E":memorial_seen,"actual_original_incense":incense_seen,"actual_original_source_sha_verified":original_sha_verified,"actual_audio_playing":speaker.playing,"actual_original_pcm":speaker.stream.resource_path,"actual_source_world":str(speaker.global_position),"actual_source_gain_db":speaker.volume_db,"actual_original_playback_position_s":speaker.get_playback_position(),"actual_flame_factor_only":true,"actual_single_dip_seconds":DURATION,"no_extra_sound_light_camera_or_risk":true}
 host.call("record","r59_actual_first_original_chop_single_wick_dip",cue_receipt.duplicate(true))
 return true
func tick(dt:float)->void:
 if not ready or not is_instance_valid(host) or not is_instance_valid(body):factor=1.;active=false;return
 if not is_finite(dt) or dt<0.:return
 var current:=body.global_position
 var move:=Vector2(current.x-last_position.x,current.z-last_position.z).length()
 if body.is_on_floor() and move>0. and move<=.20:
  actual_travel+=move
  if actual_travel>=.25:retire_tutorial()
 last_position=current
 var rows:Array=host.get("trace")
 var stop_index:=rows.size()
 while cursor<stop_index:
  var e:Dictionary=rows[cursor];cursor+=1
  match str(e.get("event","")):
   "player_confirms_memorial":
    if str(e.get("stage",""))=="r19_invitation":memorial_seen=true;retire_tutorial()
   "r20_player_adds_original_incense":
    if memorial_seen and str(e.get("stage",""))=="r19_invitation":incense_seen=true
   "kitchen_chop_1":try_cue(e)
 if active:
  # H switched during the dip may make it gentler, never deepen a cue already
  # observed under low-flash. Smoothly recover toward reduced envelope instead
  # of snapping or producing a second dip.
  if bool(host.get("reduced_flicker")):low_limit=true
  age=minf(DURATION,age+dt)
  var t:=age/DURATION
  var depth:=1.-(REDUCED_MIN if low_limit else ORDINARY_MIN)
  var target:=1.-depth*pow(sin(PI*t),2.)
  factor=move_toward(factor,target,maxf(0.,dt)*1.65)
  if age>=DURATION and absf(factor-1.)<.001:
   factor=1.;active=false
   host.call("record","r59_actual_single_wick_dip_restored",{"actual_factor":factor,"actual_reduced":low_limit,"no_repeat":true})
 elif factor!=1.:factor=1.
func proof()->Dictionary:
 return {"ready":ready,"source_raw_sha_verified":original_sha_verified,"actual_memorial_seen":memorial_seen,"actual_incense_seen":incense_seen,"actual_intro_travel_m":actual_travel,"actual_intro_retired":tutorial_retired,"actual_once_consumed":consumed,"actual_active":active,"factor":factor,"age":age,"reduced_at_start":low_mode_at_start,"reduced_latched":low_limit,"actual_cue":cue_receipt.duplicate(true),"refusal":refusal,"no_gain_source_or_story_change":true}
