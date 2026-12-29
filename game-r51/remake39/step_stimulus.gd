extends RefCounted
## Actual native_room_base.gd stride/reset observer. No movement or playback
## performed here. Model estimates audibility, never a measured NPC/human ear.
const SOURCE_PATH:="res://remake6/audio/step.wav"
const CLIP_SHA256:="b9a55a8fc6ba33aadeb116a3f8daa762d362b28c7361ecf744221f7248416652"
const CLIP_LENGTH:=.322
const CLIP_PEAK_DB:=-7.449327600738005
const CLIP_RMS_DB:=-25.959071583965535
const MAX_RANGE:=3.8
const MIN_PEAK_DB:=-43.
const OCCLUSION_FULL_LOSS_DB:=9. # R16's existing approximate loss model
var clip:AudioStream
var clip_source_verified:=false
var player:CharacterBody3D
var feet:AudioStreamPlayer
var pre_position:=Vector3.ZERO
var pre_stride:=0.
var pre_playing:=false
var pre_playback:=0.
var tick_id:=-1
var captured:=false
var sequence:=0
var report:Dictionary={}
func install(body:CharacterBody3D,foot:AudioStreamPlayer,expected_source_path:=SOURCE_PATH)->bool:
 if not is_instance_valid(body) or not is_instance_valid(foot) or not foot.stream is AudioStreamWAV:return false
 if foot.stream.resource_path!=expected_source_path or absf(foot.stream.get_length()-CLIP_LENGTH)>.002:return false
 clip=foot.stream;player=body;feet=foot
 # In editor/fixture raw original can be verified. In production export raw
 # may not exist; trusted imported resource path/duration is still checked,
 # and the model uses the original source calibration (not decoded output).
 clip_source_verified=FileAccess.file_exists(expected_source_path) and FileAccess.get_sha256(expected_source_path)==CLIP_SHA256
 if FileAccess.file_exists(expected_source_path) and not clip_source_verified:return false
 return true
func before(stride:float)->bool:
 if not is_instance_valid(player) or not is_instance_valid(feet):return false
 var frame:=Engine.get_physics_frames()
 if frame==tick_id:return false
 tick_id=frame;captured=false;pre_position=player.global_position;pre_stride=stride
 pre_playing=feet.playing;pre_playback=feet.get_playback_position() if pre_playing else 0.
 return true
func after(stride:float,listener_floor:Vector3,mask:=1)->Dictionary:
 if captured or Engine.get_physics_frames()!=tick_id:return {}
 captured=true
 if feet.stream!=clip or not feet.playing or not player.is_on_floor():return {}
 var now:=player.global_position
 var moved:=Vector2(now.x-pre_position.x,now.z-pre_position.z).length()
 # Native base resets to exactly 0 once moved takes stride above .63.
 # Exclude checkpoint/teleport and zero-length or false reset.
 if moved<=.0001 or moved>.22 or absf(stride)>.00001 or pre_stride+moved<=.63:return {}
 var playback:=feet.get_playback_position()
 if pre_playing and pre_playback-playback<.010:
  report={"rejected":"prior playback already active; no observable restart"};return {}
 sequence+=1
 var footpoint:=now+Vector3(0.,.15,0.)
 var ear:=listener_floor+Vector3(0.,1.35,0.)
 if not ear.is_finite():return {}
 var d:=ear.distance_to(footpoint)
 var side:=(footpoint-ear).cross(Vector3.UP).normalized()
 if side.length_squared()<.1:side=Vector3.RIGHT
 var offsets:Array[Vector3]=[Vector3.ZERO,side*.18,side*-.18,Vector3.UP*.08,Vector3.DOWN*.08]
 var world:=player.get_world_3d().direct_space_state
 var ex:Array[RID]=[player.get_rid()]
 var blocked:=0
 for off in offsets:
  var ray:=PhysicsRayQueryParameters3D.create(ear,footpoint+off,mask,ex)
  ray.collide_with_bodies=true;ray.collide_with_areas=false
  if not world.intersect_ray(ray).is_empty():blocked+=1
 var fraction:=float(blocked)/5.
 var attenuation:=20.*log(maxf(1.,d))/log(10.)+OCCLUSION_FULL_LOSS_DB*fraction
 var estimate:=CLIP_PEAK_DB+feet.volume_db-attenuation
 var clear:=blocked<=2
 var audible:=d<=MAX_RANGE and estimate>=MIN_PEAK_DB and clear
 report={"sequence":sequence,"real_player_step":true,"audio_played":true,"actual_audible":audible,"actual_occlusion_clear":clear,"position":footpoint,"listener_ear":ear,"actual_previous_stride":pre_stride,"actual_reset_stride":stride,"actual_horizontal_move_m":moved,"actual_body_on_floor":player.is_on_floor(),"actual_playback_position_s":playback,"actual_clip_path":clip.resource_path,"actual_clip_length_s":clip.get_length(),"actual_original_source_sha256":CLIP_SHA256,"raw_source_hash_verified":clip_source_verified,"actual_source_volume_db":feet.volume_db,"actual_pitch_scale":feet.pitch_scale,"actual_ear_to_foot_distance_m":d,"actual_blocked_rays":blocked,"actual_total_rays":5,"model_original_pcm_peak_dbfs":CLIP_PEAK_DB,"model_original_pcm_rms_dbfs":CLIP_RMS_DB,"model_estimated_peak_dbfs":estimate,"model_attenuation_db":attenuation,"model_threshold_dbfs":MIN_PEAK_DB,"model_is_not_measured_audibility":true}
 return report.duplicate(true)
