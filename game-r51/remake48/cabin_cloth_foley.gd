extends RefCounted
## Original cloth movement only, not a voice, music, phantom hand contact,
## bag or ingestion. A legitimate actual father joint path drives one spatial
## sound in each movement direction; the source follows that same wrist.
const PATH:="res://remake47/audio/cloth_01.wav"
const SHA:="202353e5cc850cd3ec080ae254b85e50b37823a6be3525331b087a67ffc22653"
const LENGTH:=.42741666666666667
var player:AudioStreamPlayer3D
var origin:=Vector3.INF
var current:=Vector3.INF
var motion:=0
var fired:=false
var receipt:Dictionary={}
func install(host:Node3D)->bool:
 if player or not is_instance_valid(host) or FileAccess.get_sha256(PATH)!=SHA:return false
 var wav:AudioStreamWAV
 if ResourceLoader.exists(PATH):wav=load(PATH) as AudioStreamWAV
 elif FileAccess.file_exists(PATH):
  wav=AudioStreamWAV.load_from_file(PATH)
  if wav:wav.take_over_path(PATH)
 if not wav or wav.resource_path!=PATH or absf(wav.get_length()-LENGTH)>.004:return false
 player=AudioStreamPlayer3D.new();player.name="R48_ActualFatherClothAtMovingWrist";host.add_child(player)
 player.stream=wav;player.unit_size=.8;player.max_distance=3.;player.volume_db=-5.;player.max_db=-4.;player.max_polyphony=1
 return true
func begin(p:Vector3)->bool:
 if not is_instance_valid(player) or not p.is_finite():return false
 if player.playing:player.stop()
 origin=p;current=p;motion+=1;fired=false;receipt={};return true
func tick(p:Vector3,actual_motion_and_support:bool)->bool:
 if not is_instance_valid(player) or not p.is_finite() or not origin.is_finite() or not actual_motion_and_support:return false
 current=p;player.global_position=p
 if fired or origin.distance_to(p)<.055:return false
 player.play();fired=player.playing
 if fired:receipt={"actual_clip_sha256":SHA,"actual_source":player.global_position,"actual_displacement_m":origin.distance_to(p),"actual_playing":player.playing,"actual_gain_db":player.volume_db,"actual_motion_sequence":motion,"original_cloth_only":true,"no_touch_or_ingestion":true}
 return fired
func cancel()->void:
 if is_instance_valid(player):player.stop()
 origin=Vector3.INF;current=Vector3.INF;fired=false
func proof()->Dictionary:return receipt.duplicate(true)
