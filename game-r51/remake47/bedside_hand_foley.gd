extends RefCounted
## Only actual performed material movements are sonified. No fabricated
## touching of the unseen entity: palm clip requires proven close physical
## hand surfaces. Non-contact Q/E intent uses only the player's own clothing.
const ACOUSTICS=preload("res://remake16/acoustic_native.gd")
const CLIPS={
 "contact":{"path":"res://remake47/audio/palm_01.wav","name":"palm_01.wav","sha":"c7a0a1db42e785102d431b9106e11bc08f8cc8c51dfe2e7fadd2941d0a93d264","length":.340291666666667,"gain":-6.},
 "withdraw":{"path":"res://remake28/audio/sleeve_01.wav","name":"sleeve_01.wav","sha":"1db2b7e03672ef9d7fd6d50ac3711832c29fdd25e77828b2ca00df6c2faf0d5f","length":.729416666666667,"gain":-9.},
 "reach":{"path":"res://remake47/audio/cloth_01.wav","name":"cloth_01.wav","sha":"202353e5cc850cd3ec080ae254b85e50b37823a6be3525331b087a67ffc22653","length":.427416666666667,"gain":-9.}}
var host:Node3D
var body:CharacterBody3D
var player:AudioStreamPlayer3D
var acoustic=ACOUSTICS.new()
var original:Dictionary={}
var actual:Dictionary={}
var last_contact:=0
var last_motion:=0
func install(h:Node3D,b:CharacterBody3D,fixture:Dictionary={})->bool:
 if player or not is_instance_valid(h) or not is_instance_valid(b):return false
 for key in CLIPS:
  var spec:Dictionary=CLIPS[key];var path:String=spec.path;var wav:AudioStreamWAV
  if fixture.has(key):
   var row:Dictionary=fixture[key];path=str(row.get("path",""));wav=row.get("clip") as AudioStreamWAV
   if path.get_file()!=spec.name:return false
  else:
   if ResourceLoader.exists(path):wav=load(path) as AudioStreamWAV
   elif FileAccess.file_exists(path):
    wav=AudioStreamWAV.load_from_file(path)
    if wav:wav.take_over_path(path)
  # Source-mode QA requires actual raw byte proof. A future detached export
  # must retain these three raw originals; do not silently replace a clip.
  if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=spec.sha or not wav or wav.resource_path!=path or absf(wav.get_length()-float(spec.length))>.004:return false
  original[key]={"stream":wav,"raw_verified":true,"source":path}
 host=h;body=b;player=AudioStreamPlayer3D.new();player.name="R47_ActualPerformedHandFoley";host.add_child(player)
 player.unit_size=.8;player.max_distance=6.;player.max_db=-4.;player.max_polyphony=1
 if not acoustic.install("StillHomeR47ActualHandFoley",player):player.queue_free();player=null;return false
 return true
func play_at(kind:String,where:Vector3,seq:int)->Dictionary:
 if not is_instance_valid(player) or not where.is_finite() or player.playing or not original.has(kind):return {}
 player.global_position=where;player.stream=original[kind].stream;player.volume_db=CLIPS[kind].gain;player.play()
 if not player.playing:return {}
 return {"sound_sequence":seq,"sound_source":player.global_position,"original_clip":CLIPS[kind].name,"actual_original_source_path":original[kind].source,"actual_original_source_sha256":CLIPS[kind].sha,"actual_original_source_verified":original[kind].raw_verified,"actual_original_playing":true,"actual_sound_started_this_tick":true,"actual_clip_length_s":player.stream.get_length(),"player_gain_db":player.volume_db}
func play_contact(seq:int,player_palm:Vector3,visitor_palm:Vector3,actual_geometry_verified:bool)->Dictionary:
 if not actual_geometry_verified or seq<=last_contact or not player_palm.is_finite() or not visitor_palm.is_finite() or player_palm.distance_to(visitor_palm)>.035:return {}
 var event:=play_at("contact",(player_palm+visitor_palm)*.5,seq)
 if event.is_empty():return {}
 last_contact=seq;event["actual_hand_gap_m"]=player_palm.distance_to(visitor_palm);event["actual_contact_verified"]=true
 actual=event.duplicate(true);return event
func play_own_motion(seq:int,kind:String,start:Vector3,finish:Vector3,actual_motion_verified:bool)->Dictionary:
 if not actual_motion_verified or seq<=last_motion or not kind in ["withdraw","reach"] or not start.is_finite() or not finish.is_finite() or start.distance_to(finish)<.10:return {}
 var event:=play_at(kind,finish,seq)
 if event.is_empty():return {}
 last_motion=seq;event["actual_own_motion_m"]=start.distance_to(finish);event["physical_contact_claim"]=false
 actual=event.duplicate(true);return event
func tick(listener:Vector3,dt:float)->void:
 if is_instance_valid(player) and player.playing:actual["actual_player_space"]=acoustic.tick(body.get_world_3d(),listener,player.global_position,body.get_rid(),1,dt)
func close()->bool:
 acoustic.close()
 if is_instance_valid(player):player.stop();player.stream=null;player.queue_free()
 player=null;host=null;body=null;original.clear();return true
