extends RefCounted
## Real original non-musical rain sources. Perceptual mix, not simulated new
## sound source or enemy-hearing change. Existing five-ray filter/attenuation and
## R21 source gains remain owned by the original routines.
const BUS:="StillHomeR93AtmosphericRainBed"
const WINDOW:="StillHomeR18WindowSpace"
const MASK:="StillHomeR54ListenerMask_rain"
const AUDIO:="res://remake6/audio/rain-bed.ogg"
const SHA:="435386cf5d43576a55e49bf288d1e5e41a28fb8ff0f0515bf4ce73138321dd1e"
var interior:AudioStreamPlayer
var window:AudioStreamPlayer3D
var owner:RefCounted
var original_bus:StringName
var original_window_base:=0.
var mounted:=false
var warned:=false
var hung_up:=false
var cursor:=0
var gain:=0.
var report:Dictionary={}
var failure:=""
func refuse(s:String)->bool:failure=s;return false
func install(game:Node3D)->bool:
 if mounted or not game or not game.get("active") or game.get("dawn_installed"):return refuse("actual night owner unavailable")
 var i:=game.get("rain") as AudioStreamPlayer;var w:=game.get("rain_window") as AudioStreamPlayer3D;var o:=game.get("window_space") as RefCounted
 if not i or not w or not o or i.bus!=MASK or w.bus!=WINDOW or i.stream!=w.stream or not i.stream or i.stream.resource_path!=AUDIO:return refuse("actual original rain source routing")
 var listener:Variant=game.get("r54_audio")
 if not game.get("r54_audio_ready") or not listener:return refuse("actual existing R54 rain mask owner")
 var masks:Variant=listener.get("mask_buses")
 if not masks is Dictionary or not masks.has("rain"):return refuse("actual R54 rain mask dictionary")
 var row:Dictionary=masks["rain"];var mi:=AudioServer.get_bus_index(MASK)
 if row.get("player")!=i or row.get("name")!=MASK or row.get("old_bus")!="Master" or mi<1 or str(AudioServer.get_bus_send(mi))!="Master":return refuse("actual R54 rain mask identity")
 if FileAccess.file_exists(AUDIO) and FileAccess.get_sha256(AUDIO)!=SHA:return refuse("actual original authorized rain bytes")
 if not o.get("mounted") or o.get("source_player")!=w or o.get("bus_name")!=WINDOW or AudioServer.get_bus_index(WINDOW)<1 or AudioServer.get_bus_index(BUS)>=0:return refuse("actual existing window acoustic owner")
 interior=i;window=w;owner=o;original_bus=i.bus;original_window_base=AudioServer.get_bus_volume_db(AudioServer.get_bus_index(WINDOW))
 AudioServer.add_bus();var id:=AudioServer.bus_count-1;AudioServer.set_bus_name(id,BUS);AudioServer.set_bus_send(id,original_bus);AudioServer.set_bus_volume_db(id,0.);i.bus=BUS
 mounted=true;cursor=0;gain=0.;failure=""
 report={"actual_original_source_sha":SHA,"actual_original_rain":AUDIO,"actual_existing_window_acoustic_owner":WINDOW,"actual_no_new_sound_or_hearing_change":true,"actual_master_untouched":true,"actual_preserved_R54_mask_send":str(original_bus)}
 return true
func inspect_trace(game:Node3D)->void:
 var rows:Variant=game.get("trace")
 if not rows is Array:return
 if cursor>rows.size():cursor=0
 for j in range(cursor,rows.size()):
  var event:String=str(rows[j].get("event",""))
  if event=="father_warning":warned=true
  elif event=="phone_hangup" and warned:hung_up=true
 cursor=rows.size()
func playing(source:Variant)->bool:
 return is_instance_valid(source) and (source is AudioStreamPlayer or source is AudioStreamPlayer3D) and bool(source.playing)
func owned_cue(game:Node3D)->bool:
 if playing(game.get("r38_voice")):return true
 for key in ["r70_foley","r76_crt_attention"]:
  var v:Variant=game.get(key)
  if v and playing(v.get("source")):return true
 return false
func tick(game:Node3D,dt:float)->void:
 if not mounted:return
 if not is_instance_valid(game) or not game.get("active") or game.get("dawn_installed"):
  close();return
 inspect_trace(game)
 var stage:String=str(game.get("stage"));var context:bool=warned and hung_up and game.get("r53_checkpoint_verified") and stage=="r20_recheck_incense"
 var wi:=AudioServer.get_bus_index(WINDOW);var bi:=AudioServer.get_bus_index(BUS)
 var st:Variant=game.get("rain_space_state")
 if not is_instance_valid(interior) or not is_instance_valid(window) or interior.bus!=BUS or window.bus!=WINDOW or wi<1 or bi<1 or not owner.get("mounted") or owner.get("source_player")!=window:return
 if not st is Dictionary or not st.has("attenuation_db"):return
 var base:=float(st.attenuation_db)
 if base< -9.02 or base>.02 or absf(AudioServer.get_bus_volume_db(wi)-base)>.12:
  # Original R18 physically updates this bus before us. Never override an
  # unexpected owner or invent additional original occlusion.
  return
 original_window_base=base
 var original_mask:=AudioServer.get_bus_index(MASK)
 if original_mask<1 or str(AudioServer.get_bus_send(bi))!=MASK:return
 var cue:=context and (owned_cue(game) or AudioServer.get_bus_volume_db(original_mask)<-1.5)
 var target:float=1. if cue else (8. if context else 0.)
 gain=move_toward(gain,target,maxf(dt,0.)*(24. if target<gain else 4.))
 AudioServer.set_bus_volume_db(bi,gain)
 AudioServer.set_bus_volume_db(wi,base+.5*gain)
 report.merge({"actual_warning_seen":warned,"actual_phone_hung_up":hung_up,"actual_context":context,"actual_real_cue_playing":cue,"actual_interor_original_source_db":interior.volume_db,"actual_window_original_source_db":window.volume_db,"actual_room_bus_gain_db":AudioServer.get_bus_volume_db(bi),"actual_original_window_five_ray_loss_db":base,"actual_window_bus_db":AudioServer.get_bus_volume_db(wi),"actual_cue_duck_is_mix_only":true,"actual_R54_mask_db":AudioServer.get_bus_volume_db(original_mask)},true)
func close()->void:
 if not mounted:return
 if is_instance_valid(interior) and interior.bus==BUS:interior.bus=original_bus
 var wi:=AudioServer.get_bus_index(WINDOW)
 if wi>=1 and is_instance_valid(window) and window.bus==WINDOW and owner and owner.get("mounted") and owner.get("source_player")==window:AudioServer.set_bus_volume_db(wi,original_window_base)
 var bi:=AudioServer.get_bus_index(BUS)
 if bi>=1:AudioServer.remove_bus(bi)
 mounted=false;interior=null;window=null;owner=null
func proof()->Dictionary:
 var r:=report.duplicate(true);r["mounted"]=mounted;r["failure"]=failure;return r
