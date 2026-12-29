extends RefCounted
## Author's original changed-path car cuff sound; one actual fabric motion
## stream follows the father's hand, not a background scare or copied song.
const PATH:="res://remake51/audio/car_cuff_01.wav"
const SHA:="6e27d815695d000d86615268ead82dc2e195c3e7ea4baff9d1398d771b404880"
const LENGTH:=1.8314375
var player:AudioStreamPlayer3D
var started:=false
var actual:Dictionary={}
func install(cabin:Node3D)->bool:
 if player or not is_instance_valid(cabin) or FileAccess.get_sha256(PATH)!=SHA:return false
 var clip:=AudioStreamWAV.load_from_file(PATH)
 if not clip or absf(clip.get_length()-LENGTH)>.004:return false
 clip.take_over_path(PATH)
 player=AudioStreamPlayer3D.new();player.name="R51_OriginalActualFatherCuffSound";cabin.add_child(player)
 player.stream=clip;player.volume_db=-9.;player.unit_size=.65;player.max_distance=4.;player.max_db=-3.;player.max_polyphony=1
 return true
func begin(world_point:Vector3,actual_motion:Dictionary)->bool:
 if not is_instance_valid(player) or started or not world_point.is_finite() or actual_motion.get("actual_cuff_contact")!=true or float(actual_motion.get("actual_motion_m",0.))<.006:return false
 player.global_position=world_point;player.play()
 if not player.playing:return false
 started=true;actual={"actual_original_clip":PATH,"actual_original_sha256":SHA,"actual_length_s":player.stream.get_length(),"actual_started_frame":Engine.get_physics_frames(),"actual_source":world_point,"actual_native_playing":true,"one_stream_for_two_folds":true}
 return true
func follow(world_point:Vector3,actual_native_motion:bool)->void:
 if started and is_instance_valid(player) and player.playing and actual_native_motion and world_point.is_finite():
  player.global_position=world_point;actual["actual_source"]=world_point
func current()->Dictionary:
 var out:=actual.duplicate(true)
 out["actual_playing_now"]=is_instance_valid(player) and player.playing
 out["actual_playback_s"]=player.get_playback_position() if is_instance_valid(player) and player.playing else 0.
 return out
func reset()->void:
 if is_instance_valid(player):player.stop()
 started=false;actual={}
