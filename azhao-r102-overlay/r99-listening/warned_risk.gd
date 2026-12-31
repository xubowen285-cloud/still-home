extends "res://remake39/investigation_risk.gd"
## Keep original warned state and retry ABI. Only start original response
## age after native playback of the real recorded warning reaches onset.
const ORIGINAL:="res://remake38/audio/breath_01.wav"
const ONSET:=.25
var voice_ref:WeakRef
var warning_seq:=0
var onset_confirmed:=false
var actual_cursor:=0.
func bind_voice(voice:AudioStreamPlayer3D)->void:
 voice_ref=weakref(voice)
func voice()->AudioStreamPlayer3D:
 return voice_ref.get_ref() as AudioStreamPlayer3D if voice_ref else null
func valid_clip(p:AudioStreamPlayer3D)->bool:
 return is_instance_valid(p) and p.stream is AudioStreamWAV and p.stream.resource_path==ORIGINAL and absf(p.stream.get_length()-2.35)<.001
func note_warning(actual_source_played:bool)->bool:
 var p:=voice()
 if not actual_source_played or not valid_clip(p) or not p.playing or p.stream_paused or step_sequence<=0:return false
 if not super.note_warning(true):return false
 warning_seq=step_sequence;onset_confirmed=false;actual_cursor=0.
 return true
func step(dt:float,still:bool,moved:float,phone:bool,physical_clear:bool,distance:float,toward_source:bool)->void:
 if phase=="warned" and not onset_confirmed:
  var p:=voice()
  if not valid_clip(p) or not p.playing or warning_seq!=step_sequence:
   reset();outcome="warning_audio_unavailable";return
  actual_cursor=maxf(actual_cursor,p.get_playback_position())
  if physical_clear and distance<=WARNING_RADIUS and not p.stream_paused and actual_cursor>=ONSET:
   onset_confirmed=true
  # Also on the confirming tick, never credit time before the observation.
  response_age=-clampf(dt,0.,.05)
  super.step(dt,still,moved,phone,physical_clear,distance,toward_source)
  if phase=="warned":response_age=0.
  return
 super.step(dt,still,moved,phone,physical_clear,distance,toward_source)
func source_step(dt:float,actual_moved:float,physical_clear:bool,distance:float,toward_player:bool)->void:
 # Keep original movement accumulation and original physical gates. Age is
 # still zero until native playback is confirmed; no source-only capture.
 super.source_step(dt,actual_moved,physical_clear,distance,toward_player)
func contact_with_real_body(actual_collision:bool,physical_clear:bool,distance:float)->bool:
 return onset_confirmed and super.contact_with_real_body(actual_collision,physical_clear,distance)
func reset()->void:
 super.reset();warning_seq=0;onset_confirmed=false;actual_cursor=0.
func status()->Dictionary:
 var result:=super.status()
 result.merge({"actual_warning_clip_onset_confirmed":onset_confirmed,"actual_warning_playback_cursor":actual_cursor,"actual_warning_source_step":warning_seq,"actual_original_reaction_grace":REACTION_GRACE})
 return result
