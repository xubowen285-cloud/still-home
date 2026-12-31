extends RefCounted
## Listener-only, original R54 mask owner remains untouched. No source play calls.
const BUS="StillHomeR54ListenerMask_hush"
const PATH="res://remake20/audio/first_watch_pressure.wav"
const SHA="e83a97e4e703fab7272db2f43bee98b73a20fee7ca2de405a0dc5570e662f5c1"
var owner
var player:AudioStreamPlayer
var amp:AudioEffectAmplify
var added:=false
var blend:=0.
var report:Dictionary={}
func install(game:Node)->bool:
 if added or not game.get("r54_audio_ready"):return false
 owner=game.get("r54_audio")
 var d=game.get("director")
 if not owner or not d or not owner.mask_buses.has("hush"):return false
 var row:Dictionary=owner.mask_buses.hush
 player=d.hush as AudioStreamPlayer
 var i:=AudioServer.get_bus_index(BUS)
 if not player or row.get("player")!=player or str(player.bus)!=BUS or row.get("name")!=BUS or i<=0 or str(AudioServer.get_bus_send(i))!=str(row.get("old_bus")):return false
 if not player.stream or player.stream.resource_path!=PATH or FileAccess.get_sha256(PATH)!=SHA:return false
 amp=AudioEffectAmplify.new();amp.volume_db=0.
 AudioServer.add_bus_effect(i,amp);added=true
 return true
func owned()->bool:
 if not added or not is_instance_valid(player) or not owner or not owner.mask_buses.has("hush") or str(player.bus)!=BUS:return false
 var i:=AudioServer.get_bus_index(BUS)
 if i<=0:return false
 var row:Dictionary=owner.mask_buses.hush
 if row.get("player")!=player or row.get("name")!=BUS or str(AudioServer.get_bus_send(i))!=str(row.get("old_bus")):return false
 for j in AudioServer.get_bus_effect_count(i):
  if AudioServer.get_bus_effect(i,j)==amp:return true
 return false
func restore_now()->void:
 blend=0.
 if amp:amp.volume_db=0.
 report["actual_gate"]=false;report["extra_effect_db"]=0.;report["blend"]=0.
 var i:=AudioServer.get_bus_index(BUS)
 if i>0:report["original_mask_db"]=AudioServer.get_bus_volume_db(i);report["combined_mask_db"]=report["original_mask_db"]
func tick(game:Node,dt:float)->void:
 if not owned():restore_now();return
 if not game.is_inside_tree() or game.get_tree().paused or not game.get("active") or game.get("dawn_installed") or game.get("day_enabled") or str(game.get("stage"))!="r20_end":
  restore_now();return
 var rest=game.get("rest_attempt");var bed=game.get("bedside");var next=game.get("next_flow");var d=game.get("director")
 var threat=game.get("threat");var warning=game.get("r38_voice") as AudioStreamPlayer3D
 if not rest or not bed or not bed.active or not next or next.message_open or bool(rest.get("interrupted")) or (warning and warning.playing) or (threat and (threat.failed or str(threat.phase) in ["warning_pending","warned","caught"])):
  restore_now();return
 var s:Dictionary=rest.status()
 var t:Dictionary=game.get("sleep_trace")
 var phase:=str(s.get("phase",""))
 var near:=int(s.get("near_real_step",0))
 var retreat:=int(s.get("retreat_real_step",0))
 var nd:=float(s.get("near_audio_distance",-1.))
 var rd:=float(s.get("retreat_audio_distance",-1.))
 var dist:=float(t.get("actual_distance",-1.))
 var quiet:=bool(t.get("actual_hidden",false)) and not bool(t.get("actual_motion",true)) and float(s.get("quiet_actual",0.))>0.
 var allowed:bool=near>0 and nd>=0. and nd<=1.85 and d and d.actual_step_count>=near and bed and bed.active and next and next.message_acknowledged and not next.message_open and not d.observed_now and quiet and not (warning and warning.playing) and not (threat and (threat.failed or str(threat.phase) in ["warning_pending","warned"]))
 if phase=="hold":allowed=allowed and dist>=0. and dist<=2.20
 elif phase=="release":allowed=allowed and retreat>near and d.actual_step_count>=retreat and rd>=3. and rd-nd>=.8 and dist>=3.
 else:allowed=false
 blend=move_toward(blend,1. if allowed else 0.,maxf(0.,dt)*(4. if allowed else 2.5))
 var i:=AudioServer.get_bus_index(BUS)
 var base:=AudioServer.get_bus_volume_db(i)
 amp.volume_db=minf(0.,(-12.-base)*blend)
 report={"phase":phase,"actual_gate":bool(allowed),"near_sequence":near,"retreat_sequence":retreat,"distance_m":dist,"original_mask_db":base,"extra_effect_db":amp.volume_db,"combined_mask_db":base+amp.volume_db,"blend":blend,"no_source_or_rain_write":true}
func suspend()->void:
 restore_now()
func close()->void:
 restore_now()
 if added and AudioServer.get_bus_index(BUS)>0:
  var i:=AudioServer.get_bus_index(BUS)
  for j in range(AudioServer.get_bus_effect_count(i)-1,-1,-1):
   if AudioServer.get_bus_effect(i,j)==amp:AudioServer.remove_bus_effect(i,j);break
 added=false;owner=null;player=null;amp=null
func proof()->Dictionary:
 var r:=report.duplicate(true);r["installed"]=added;return r
