extends RefCounted
## R54 listener presentation only. The existing physically simulated position,
## ray/door/graph/footstep evidence and source player volume remain untouched.
## The player's ear mix is separate from R39/R44 modeled NPC hearing.
const SOURCE_SHA={
 "res://remake29/audio/door_open_01.wav":"6a72f89dd289da39dd20286bbd698443684c047d30245b19735865c40b81fa4f",
 "res://remake38/audio/breath_01.wav":"7947906450af1f5abb40515716e297738790783fbae638a71f3774672b149253",
 "res://remake22/audio/s23_slipper_01.wav":"7b3cf91ea4ed3993f599809bf89c0fca3faf052d64d5edfa2f897c087be2590b",
 "res://remake22/audio/s23_slipper_02.wav":"8a9bc8468c6beed9a98f5ddaff606400fee1ba891b79c1e456fadd2dda04b500",
 "res://remake22/audio/s23_slipper_03.wav":"9eff4132492ebf1018d0875c42251cc2dafdaf0b42209663b9034900f999b5ee",
 "res://remake22/audio/wood_tick_01.wav":"653168b578a1342e26642a09575b58be486487705d84f92919c35f36e7c77711",
 "res://remake6/audio/step.wav":"b9a55a8fc6ba33aadeb116a3f8daa762d362b28c7361ecf744221f7248416652"
}
const DOOR_PATH:="res://remake29/audio/door_open_01.wav"
const BREATH_PATH:="res://remake38/audio/breath_01.wav"
const FOOT_PREFIX:="res://remake22/audio/s23_slipper_0"
const WOOD_PATH:="res://remake22/audio/wood_tick_01.wav"
var host:Node3D
var cam:Camera3D
var foot_source:AudioStreamPlayer3D
var door_source:AudioStreamPlayer3D
var breath_source:AudioStreamPlayer3D
var mask_buses:Dictionary={}
var source_fx:Dictionary={}
var raw_verified:Dictionary={}
var ready:=false
var failure:=""
var attention_hold:=0.
var ordinary_hold:=0.
var state:Dictionary={}
func refuse(message:String)->bool:
 failure=message;close();return false
func route_mask(role:String,p:AudioStreamPlayer)->bool:
 if not is_instance_valid(p):return false
 var old:=str(p.bus)
 var name:="StillHomeR54ListenerMask_"+role
 if old.is_empty() or AudioServer.get_bus_index(old)<0 or AudioServer.get_bus_index(name)>=0:return false
 var i:=AudioServer.bus_count
 AudioServer.add_bus();AudioServer.set_bus_name(i,name);AudioServer.set_bus_send(i,old)
 AudioServer.set_bus_volume_db(i,0.)
 p.bus=StringName(name)
 mask_buses[role]={"player":p,"old_bus":old,"name":name}
 return true
func route_source(role:String,p:AudioStreamPlayer3D,expected_bus:String)->bool:
 if not is_instance_valid(p) or str(p.bus)!=expected_bus:return false
 var i:=AudioServer.get_bus_index(expected_bus)
 if i<=0 or AudioServer.get_bus_effect_count(i)<2:return false
 var low:=AudioServer.get_bus_effect(i,0) as AudioEffectLowPassFilter
 var reverb:=AudioServer.get_bus_effect(i,1) as AudioEffectReverb
 if not low or not reverb:return false
 var amp:=AudioEffectAmplify.new();amp.volume_db=0.
 # After real original low-pass/reverb; R16 continues updating bus volume.
 # No replacement or removal of the original physics-driven filters.
 AudioServer.add_bus_effect(i,amp)
 source_fx[role]={"player":p,"bus":expected_bus,"effect":amp,"lowpass":low,"reverb":reverb}
 return true
func install(game:Node3D)->bool:
 if ready or not is_instance_valid(game):return false
 host=game
 cam=game.get("cam") as Camera3D
 var director:Variant=game.get("director")
 var foley:Variant=game.get("door_foley")
 if not cam or director==null or foley==null:return refuse("actual R22/R44 source closure missing")
 foot_source=director.get("source") as AudioStreamPlayer3D
 door_source=foley.get("emitter") as AudioStreamPlayer3D
 breath_source=game.get("r38_voice") as AudioStreamPlayer3D
 if not foot_source or not door_source or not breath_source:return refuse("actual original spatial player identity missing")
 for path in SOURCE_SHA:
  if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=SOURCE_SHA[path]:return refuse("original authorized waveform SHA refused "+path)
  raw_verified[path]=true
 if not route_mask("feet",game.get("feet") as AudioStreamPlayer):return refuse("actual own feet listener bus unavailable")
 if not route_mask("rain",game.get("rain") as AudioStreamPlayer):return refuse("actual indoor rain listener bus unavailable")
 if not route_mask("tension",game.get("tension") as AudioStreamPlayer):return refuse("actual original room bed listener bus unavailable")
 if not route_mask("hush",director.get("hush") as AudioStreamPlayer):return refuse("actual original hidden-presence room bed unavailable")
 if not route_source("door",door_source,"StillHomeR44PlayerDoorFoley"):return refuse("actual R44 dedicated acoustic bus unavailable")
 if not route_source("presence",foot_source,"StillHomeR22HiddenPresence"):return refuse("actual R22 dedicated acoustic bus unavailable")
 # Breath already has calibrated local −2dB cap; no additional gain.
 if str(breath_source.bus)!="StillHomeR38ActualBreath":return refuse("actual R38 dedicated breath acoustic bus unavailable")
 ready=true
 tick(0.)
 return true
func path_playing(p:AudioStreamPlayer3D)->String:
 if not is_instance_valid(p) or not p.playing or not p.stream:return ""
 var path:=str(p.stream.resource_path)
 return path if raw_verified.has(path) else ""
func within(p:AudioStreamPlayer3D,distance:float)->bool:
 return is_instance_valid(p) and cam.global_position.distance_to(p.global_position)<=distance
func mask(role:String,target:float,dt:float)->void:
 var row:Dictionary=mask_buses[role]
 var i:=AudioServer.get_bus_index(row.name)
 if i<1:return
 var current:=AudioServer.get_bus_volume_db(i)
 var velocity:=50. if target<current else 14.
 AudioServer.set_bus_volume_db(i,move_toward(current,target,maxf(dt,0.)*velocity))
func set_amp(role:String,target:float)->void:
 var e:AudioEffectAmplify=source_fx[role].effect
 # No cue before an actual original clip has really begun playback.
 e.volume_db=target
func tick(dt:float)->void:
 if not ready or not is_instance_valid(host) or not is_instance_valid(cam):return
 var daylight:=bool(host.get("dawn_installed"))
 var foot_path:=path_playing(foot_source)
 var door_path:=path_playing(door_source)
 var breath_path:=path_playing(breath_source)
 var actual_presence:bool=not daylight and (foot_path.begins_with(FOOT_PREFIX) or foot_path==WOOD_PATH) and within(foot_source,4.2)
 var actual_breath:bool=not daylight and breath_path==BREATH_PATH and within(breath_source,3.2)
 var actual_door:bool=not daylight and door_path==DOOR_PATH and within(door_source,3.4)
 # An ordinary player-operated hinge is not a supernatural warning. Very
 # modest duck for the sound itself, no danger subtitle or invented event.
 attention_hold=.28 if actual_presence or actual_breath else maxf(0.,attention_hold-dt)
 ordinary_hold=.12 if actual_door else maxf(0.,ordinary_hold-dt)
 if daylight:attention_hold=0.;ordinary_hold=0.
 var attention:=attention_hold>0.
 var ordinary:=ordinary_hold>0.
 mask("feet",-7. if attention else -2. if ordinary else 0.,dt)
 mask("rain",-3. if attention else -1. if ordinary else 0.,dt)
 mask("tension",-4. if attention else 0.,dt)
 mask("hush",-4. if attention else 0.,dt)
 set_amp("door",8. if actual_door else 0.)
 set_amp("presence",2.5 if actual_presence else 0.)
 state={"actual_original_presence_playing_near":actual_presence,"actual_original_breath_playing_near":actual_breath,"actual_original_door_playing_near":actual_door,"actual_presence_path":foot_path,"actual_breath_path":breath_path,"actual_door_path":door_path,"actual_presence_world_source":str(foot_source.global_position),"actual_door_world_source":str(door_source.global_position),"actual_breath_world_source":str(breath_source.global_position),"listener_attention_tail_s":attention_hold,"ordinary_door_tail_s":ordinary_hold,"actual_door_original_source_volume_db":door_source.volume_db,"actual_presence_original_source_volume_db":foot_source.volume_db,"actual_breath_original_source_volume_db":breath_source.volume_db,"actual_own_foot_original_source_volume_db":mask_buses.feet.player.volume_db,"listener_door_boost_db":source_fx.door.effect.volume_db,"listener_presence_boost_db":source_fx.presence.effect.volume_db,"source_positions_and_npc_hearing_model_unchanged":true,"no_master_change_or_new_audio_playback":true}
 var masks:Dictionary={}
 for role in mask_buses:
  var i:=AudioServer.get_bus_index(mask_buses[role].name)
  masks[role]=AudioServer.get_bus_volume_db(i) if i>=1 else 0.
 state["listener_only_mask_db"]=masks
func feedback(kind:String,text:String,seconds:float=2.0)->bool:
 # No automated anomaly explanations. Caller may ask only for real save,
 # settings, or an actual interaction result using the existing R53 HUD.
 if not ready or not kind in ["save_success","save_failure","setting","interaction_denied"]:return false
 var hud:Variant=host.get("r53_ui")
 return hud!=null and hud.has_method("event") and bool(hud.call("event",kind,text,seconds))
func proof()->Dictionary:
 return {"ready":ready,"failure":failure,"raw_original_pcm_sha_verified":raw_verified.duplicate(true),"listener_only_routes":state.duplicate(true),"no_new_source_no_camera_sound_no_scripted_tracking":true}
func close()->void:
 # Remove only our effect instances; retain original R16 effects/settings.
 for role in source_fx:
  var row:Dictionary=source_fx[role]
  var i:=AudioServer.get_bus_index(row.bus)
  if i<1:continue
  for fx in range(AudioServer.get_bus_effect_count(i)-1,-1,-1):
   if AudioServer.get_bus_effect(i,fx)==row.effect:AudioServer.remove_bus_effect(i,fx);break
 source_fx.clear()
 for role in mask_buses:
  var row:Dictionary=mask_buses[role]
  var p:AudioStreamPlayer=row.player
  if is_instance_valid(p) and str(p.bus)==row.name:p.bus=StringName(row.old_bus)
  var i:=AudioServer.get_bus_index(row.name)
  if i>=1:AudioServer.remove_bus(i)
 mask_buses.clear()
 ready=false
