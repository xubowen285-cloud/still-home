extends RefCounted
## Physical player-operated opening cue. This adds a real ordinary sound,
## not a creature cue or a key-press trigger. The actor's modeled hearing is
## a separate check on the fixed actual hinge and five world-space rays.
## Original authorized project Foley, no external music or sound assets.
const ACOUSTICS=preload("res://remake16/acoustic_native.gd")
const SOURCE_PATH:="res://remake29/audio/door_open_01.wav"
const CLIP_SHA:="6a72f89dd289da39dd20286bbd698443684c047d30245b19735865c40b81fa4f"
const CLIP_LENGTH:=1.0019375
const CLIP_PEAK:=-8.698633488652005
const CLIP_RMS:=-26.328417449280174
const HINGE:=Vector3(-1.50732133,1.31207692,1.31567321)
const ONSET_DEGREES:=3.
const MAX_DOOR_DEG_PER_SECOND:=92.
const MAX_EAR_DISTANCE:=2.30
const MIN_PEAK_DB:=-43.
const LOSS_DB:=9.
const ENDPOINT_SURFACE_TOLERANCE:=.035
const VOLUME_DB:=-16.
var game:Node3D
var body:CharacterBody3D
var door:AnimatableBody3D
var emitter:AudioStreamPlayer3D
var space=ACOUSTICS.new()
var clip_source_verified:=false
var pending:=false
var sequence:=0
var actual_from:=0.
var actual_goal:=0.
var last_angle:=0.
var accumulated:=0.
var report:Dictionary={}
func install(host:Node3D,player:CharacterBody3D,leaf:AnimatableBody3D,actual_clip:AudioStreamWAV=null,expected_path:=SOURCE_PATH)->bool:
 if emitter or not is_instance_valid(host) or not is_instance_valid(player) or not is_instance_valid(leaf):return false
 if leaf.name!="R20_ActualBathroomHingedDoor" or leaf.global_position.distance_to(HINGE)>.004:return false
 var clip:=actual_clip if actual_clip else load(expected_path) as AudioStreamWAV
 if not clip or clip.resource_path!=expected_path or absf(clip.get_length()-CLIP_LENGTH)>.004:return false
 clip_source_verified=FileAccess.file_exists(expected_path) and FileAccess.get_sha256(expected_path)==CLIP_SHA
 if FileAccess.file_exists(expected_path) and not clip_source_verified:return false
 game=host;body=player;door=leaf
 emitter=AudioStreamPlayer3D.new();emitter.name="R44_ActualPlayerOpeningHingeFoley";game.add_child(emitter)
 emitter.global_position=leaf.global_position;emitter.stream=clip;emitter.volume_db=VOLUME_DB;emitter.unit_size=.9;emitter.max_distance=8.;emitter.max_polyphony=1
 if not space.install("StillHomeR44PlayerDoorFoley",emitter):emitter.queue_free();emitter=null;return false
 report={"actual_fixed_hinge":door.global_position,"actual_original_source_path":clip.resource_path,"actual_raw_source_sha256":CLIP_SHA,"raw_source_hash_verified":clip_source_verified,"actual_clip_length_s":clip.get_length(),"player_opening_only":true,"no_forced_creature_event":true}
 return true
func cancel(reason:String)->void:
 pending=false;accumulated=0.;report["motion_refusal"]=reason
func note_request(accepted:bool,from_angle:float,goal_angle:float,old_goal:float,player_owned:bool,autonomous:bool)->bool:
 if not is_instance_valid(emitter) or not accepted or not player_owned or autonomous or not is_finite(from_angle) or not is_finite(goal_angle):return false
 # This ordinary sound is specifically the project's original opening clip.
 # Closing stays a real safety choice, never an automatically scary cue.
 if goal_angle-from_angle<ONSET_DEGREES or absf(goal_angle-old_goal)<.05:return false
 if not (absf(goal_angle-48.)<.04 or absf(goal_angle+11.)<.04):return false
 sequence+=1;actual_from=from_angle;actual_goal=goal_angle;last_angle=from_angle;accumulated=0.;pending=true;report.erase("motion_refusal");return true
func observe(before_angle:float,after_angle:float,goal_angle:float,player_owned:bool,autonomous_before:bool,autonomous_after:bool,dt:float,source_root:Vector3,grounded:bool)->Dictionary:
 if not pending:return {}
 if not player_owned or autonomous_before or autonomous_after or absf(goal_angle-actual_goal)>.04:
  cancel("actual player opening superseded or autonomous");return {}
 if absf(rad_to_deg(door.rotation.y)-after_angle)>.07 or absf(last_angle-before_angle)>.08 or door.global_position.distance_to(HINGE)>.004:
  cancel("actual hinge movement continuity refused");return {}
 var delta:=after_angle-before_angle;last_angle=after_angle
 if delta<-.015 or delta>MAX_DOOR_DEG_PER_SECOND*clampf(dt,0.,.05)+.08 or after_angle>actual_goal+.06:
  cancel("not continuous performed player opening");return {}
 accumulated+=maxf(delta,0.)
 if accumulated<ONSET_DEGREES-.002:return {}
 pending=false
 if emitter.playing:
  cancel("ordinary previous real hinge audio still playing");return {}
 emitter.global_position=door.global_position;emitter.play()
 if not emitter.playing:cancel("actual hinge player did not begin playback");return {}
 var p:=emitter.global_position;var ear:=source_root+Vector3(0.,1.35,0.)
 var distance:=p.distance_to(ear) if ear.is_finite() else INF
 var blocked:=5
 if ear.is_finite() and distance<MAX_EAR_DISTANCE:
  blocked=blocked_rays(ear,p)
 var attenuation:=20.*log(maxf(1.,distance))/log(10.)+LOSS_DB*float(blocked)/5. if is_finite(distance) else 100.
 var estimated:=CLIP_PEAK+emitter.volume_db-attenuation
 var clear:=blocked<=2
 var audible:=grounded and ear.is_finite() and distance<=MAX_EAR_DISTANCE and estimated>=MIN_PEAK_DB and clear
 var evidence={"sequence":sequence,"actual_player_door_motion":true,"actual_opening":true,"audio_played":true,"actual_motion_from_degrees":actual_from,"actual_motion_to_onset_degrees":after_angle,"actual_motion_goal_degrees":actual_goal,"actual_accumulated_degrees":accumulated,"actual_hinge_rotation_degrees":rad_to_deg(door.rotation.y),"actual_audible":audible,"actual_occlusion_clear":clear,"position":p,"listener_ear":ear,"actual_source_root":source_root,"actual_source_body_grounded":grounded,"actual_raw_source_path":emitter.stream.resource_path,"actual_raw_source_sha256":CLIP_SHA,"raw_source_hash_verified":clip_source_verified,"actual_clip_length_s":emitter.stream.get_length(),"actual_playback_position_s":emitter.get_playback_position(),"actual_ear_distance_m":distance,"actual_blocked_rays":blocked,"actual_total_rays":5,"model_src_peak_dbfs":CLIP_PEAK,"model_src_rms_dbfs":CLIP_RMS,"model_estimated_peak_dbfs":estimated,"model_threshold_dbfs":MIN_PEAK_DB,"model_is_not_human_hearing_measurement":true,"fixed_hinge_not_live_player":true}
 report["last_actual_played"]=evidence.duplicate(true);return evidence
func blocked_rays(ear:Vector3,p:Vector3)->int:
 if not is_instance_valid(body):return 5
 var side:=(p-ear).cross(Vector3.UP).normalized()
 if side.length_squared()<.05:side=Vector3.RIGHT
 var offsets:Array[Vector3]=[Vector3.ZERO,side*.045,-side*.045,Vector3.UP*.065,Vector3.DOWN*.065]
 var ex:Array[RID]=[body.get_rid()];var world:=body.get_world_3d().direct_space_state;var blocked:=0
 for off in offsets:
  var end:=p+off
  var ray:=PhysicsRayQueryParameters3D.create(ear,end,1,ex);ray.collide_with_bodies=true;ray.collide_with_areas=false
  var hit:=world.intersect_ray(ray)
  # The actual hinge/leaf surface emits sound; reaching the noisy endpoint
  # surface does not count as traversing a wall before it. The door itself is
  # NEVER globally excluded; earlier wall/door geometry still blocks.
  if not hit.is_empty() and (hit.position as Vector3).distance_to(end)>ENDPOINT_SURFACE_TOLERANCE:blocked+=1
 return blocked
func tick_player(listener:Vector3,dt:float)->void:
 if not emitter or not emitter.playing:return
 report["actual_player_spatial"]=space.tick(body.get_world_3d(),listener,emitter.global_position,body.get_rid(),1,dt)
func reset_motion()->void:
 pending=false;accumulated=0.
 if is_instance_valid(emitter):emitter.stop()
func close()->bool:
 reset_motion();space.close()
 if is_instance_valid(emitter):emitter.stream=null;emitter.queue_free()
 emitter=null;game=null;body=null;door=null;return true
func proof()->Dictionary:return report.duplicate(true)
