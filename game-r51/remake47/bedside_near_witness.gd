extends RefCounted
## Observe the actual original hidden moving footstep across one physics tick.
## No input, source locomotion, playback, door or risk mutation occurs here.
## The geometry/acoustic model is a conservative source gate, not human hearing.
const ACOUSTICS=preload("res://remake16/acoustic_native.gd")
const GRAPH_PATH:="res://remake22/presence_graph.json"
const GRAPH_SHA:="9917aba0a27baefad592b5c15405390c1c4c42cbc7bd7d64c69786af0af54aba"
const SOURCE_PREFIX:="res://remake22/audio/"
const CLIPS:={
 "s23_slipper_01":{"sha":"7b3cf91ea4ed3993f599809bf89c0fca3faf052d64d5edfa2f897c087be2590b","length":.322},
 "s23_slipper_02":{"sha":"8a9bc8468c6beed9a98f5ddaff606400fee1ba891b79c1e456fadd2dda04b500","length":.298},
 "s23_slipper_03":{"sha":"9eff4132492ebf1018d0875c42251cc2dafdaf0b42209663b9034900f999b5ee","length":.356}}
const CLIP_PEAK_DB:=-7.427482575223348
const MAX_NEAR:=1.85
const MAX_LISTENER:=2.4
const MAX_BLOCKAGE:=.4
const MIN_PEAK:=-43.
const MAX_STEP:=.06
const LOCK_DRIFT:=.025
const MAX_ROUTE_ERROR:=.055
const FOOT_OFFSET:=Vector3(0.,.085,0.)
var acoustics=ACOUSTICS.new()
var cap:=CapsuleShape3D.new()
var original_graph:Dictionary={}
var cached_hashes:Dictionary={}
var frame:=-1
var pre_at:=Vector3.ZERO
var pre_steps:=0
var pre_moves:=0
var pre_instance:=0
var pre_stream:AudioStream
var pre_playing:=false
var pre_playback:=0.
var captured:=false
var report:Dictionary={}
var locked:Dictionary={}
func _init()->void:
 cap.radius=.35;cap.height=1.55
func deny(why:String)->Dictionary:
 report={"rejected":why,"physics_frame":Engine.get_physics_frames()}
 return {}
func before(game:Node3D)->bool:
 if not is_instance_valid(game):return false
 var d=game.get("director")
 if not d or not is_instance_valid(d.source):return false
 var now:=Engine.get_physics_frames()
 if now==frame:return false
 frame=now;captured=false
 pre_at=d.at;pre_steps=d.actual_step_count;pre_moves=d.actual_move_count
 pre_instance=d.source.get_instance_id();pre_stream=d.source.stream;pre_playing=d.source.playing
 pre_playback=d.source.get_playback_position() if pre_playing else 0.
 return true
func context(game:Node3D)->bool:
 if not is_instance_valid(game) or not bool(game.get("active")) or not bool(game.get("memory_discovered")):return false
 var flow=game.get("next_flow");var bedside=game.get("bedside")
 var body:=game.get("body") as CharacterBody3D
 var cam:=game.get("cam") as Camera3D
 if not flow or not bedside or not body or not cam or not body.is_on_floor():return false
 if not bool(flow.message_acknowledged) or bool(flow.message_open) or not bool(bedside.active):return false
 var a:Vector3=bedside.actual_anchor;var p:=body.global_position
 return a.is_finite() and p.is_finite() and Vector2(a.x-p.x,a.z-p.z).length()<=.045
func actual_mode(game:Node3D)->String:
 var mode:=str(game.get("door_open_mode"));var angle:=float(game.get("door_angle"))
 if mode=="open" and absf(angle-48.)<.12:return mode
 if mode=="closed" and absf(angle+24.)<.12:return mode
 if mode=="ajar" and absf(angle+11.)<.12:return mode
 return ""
func graph_ready(d)->bool:
 if original_graph.is_empty():
  if not FileAccess.file_exists(GRAPH_PATH) or FileAccess.get_sha256(GRAPH_PATH)!=GRAPH_SHA:return false
  var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(GRAPH_PATH))
  if not parsed is Dictionary or not parsed.get("edges") is Array:return false
  original_graph=parsed
 return d.edges==original_graph.edges
func graph_route(d,from:String,to:String,mode:String)->Array[Vector3]:
 var out:Array[Vector3]=[]
 if from.is_empty() or to.is_empty() or from==to or mode.is_empty() or not graph_ready(d):return out
 for row in original_graph.edges:
  var reverse:bool=bool(row.get("bidirectional",false)) and str(row.from)==to and str(row.to)==from
  if not reverse and (str(row.from)!=from or str(row.to)!=to):continue
  if not row.modes.has(mode):continue
  for xy in row.modes[mode].waypoints_xz:out.append(Vector3(float(xy[0]),0.,float(xy[1])))
  if reverse:out.reverse()
  return out
 return out
func route_error(p:Vector3,points:Array[Vector3])->float:
 var best:=INF
 for i in range(points.size()-1):
  best=minf(best,p.distance_to(Geometry3D.get_closest_point_to_segment(p,points[i],points[i+1])))
 return best
func real_clear_ground(body:CharacterBody3D,p:Vector3)->bool:
 var world:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid()]
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=cap;query.transform=Transform3D(Basis.IDENTITY,p+Vector3(0.,.805,0.))
 query.collision_mask=1;query.exclude=ex;query.collide_with_areas=false;query.collide_with_bodies=true
 if not world.intersect_shape(query,1).is_empty():return false
 for off in [Vector3.ZERO,Vector3(.23,0.,0.),Vector3(-.23,0.,0.),Vector3(0.,0.,.23),Vector3(0.,0.,-.23)]:
  var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+off+Vector3.UP*.10,p+off-Vector3.UP*.10,1,ex))
  if hit.is_empty() or absf(hit.position.y-p.y)>.025 or hit.normal.y<.8:return false
 return true
func actually_hidden(cam:Camera3D,body:CharacterBody3D,p:Vector3)->bool:
 var world:=body.get_world_3d().direct_space_state;var ex:Array[RID]=[body.get_rid()]
 var size:=cam.get_viewport().get_visible_rect().size
 if size.x<2 or size.y<2:return false
 for h in [.21,.84,1.47]:
  for off in [Vector3.ZERO,Vector3(.21,0,0),Vector3(-.21,0,0),Vector3(0,0,.21),Vector3(0,0,-.21)]:
   var point:Vector3=p+off+Vector3.UP*h
   if cam.is_position_behind(point):continue
   var uv:=cam.unproject_position(point)/size
   if uv.x<-.025 or uv.x>1.025 or uv.y<-.025 or uv.y>1.025:continue
   if world.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,point,1,ex)).is_empty():return false
 return true
func after(game:Node3D)->Dictionary:
 if captured or Engine.get_physics_frames()!=frame:return deny("not same fresh physics frame")
 captured=true
 if not context(game):return deny("actual story/bedside/phone/floor context")
 var d=game.get("director");var rest=game.get("rest_attempt")
 if not d or not rest or not is_instance_valid(d.source):return deny("actual director/rest/source absent")
 if d.source.get_instance_id()!=pre_instance:return deny("source instance changed")
 var seq:int=d.actual_step_count;var at:Vector3=d.at
 if seq!=pre_steps+1 or rest.near_sequence!=seq or str(rest.phase)!="hold" or d.actual_move_count!=pre_moves+1:return deny("not actual near step and native move in this tick")
 var moved:=pre_at.distance_to(at)
 if not pre_at.is_finite() or not at.is_finite() or moved<=.00001 or moved>MAX_STEP:return deny("actual step displacement outside boundary")
 var cue:Dictionary=d.audible_last
 if not cue.get("visible_at_emit") is bool or cue.visible_at_emit or not cue.get("spatial") is bool or not cue.spatial or bool(d.observed_now):return deny("original source not actually hidden/spatial")
 var source:=d.source as AudioStreamPlayer3D
 var clip:=source.stream as AudioStreamWAV
 var name:=str(cue.get("file",""))
 if not CLIPS.has(name) or not clip or not source.playing:return deny("actual original WAV not playing")
 var path:=SOURCE_PREFIX+name+".wav";var expected:Dictionary=CLIPS[name]
 if clip.resource_path!=path or absf(clip.get_length()-float(expected.length))>.002:return deny("actual WAV source path/length mismatch")
 if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=expected.sha:return deny("actual raw source hash mismatch or absent")
 var playback:=source.get_playback_position()
 if not is_finite(playback) or playback<0. or playback>.06:return deny("not fresh native audio onset")
 if pre_playing and pre_stream==clip and pre_playback-playback<.010:return deny("already-playing clip with no real restart")
 var raw:Variant=cue.get("source")
 if not raw is Array or raw.size()!=3:return deny("actual cue point absent")
 for x in raw:
  if not (x is float or x is int) or not is_finite(float(x)):return deny("nonfinite actual cue point")
 var point:=Vector3(float(raw[0]),float(raw[1]),float(raw[2]));var actual:=source.global_position
 if not actual.is_finite() or actual.distance_to(point)>.05 or point.distance_to(at+FOOT_OFFSET)>.05:return deny("actual sound/cue/floor source positions disagree")
 var body:=game.get("body") as CharacterBody3D;var cam:=game.get("cam") as Camera3D
 var p:=body.global_position
 var near:=Vector2(p.x-at.x,p.z-at.z).length()
 if near>MAX_NEAR:return deny("actual source not near player")
 var mode:=actual_mode(game)
 if mode.is_empty() or d.stable_mode(game)!=mode:return deny("actual original door not settled")
 var from:=str(cue.get("actual_edge_from",""));var to:=str(cue.get("actual_edge_to",""))
 var points:=graph_route(d,from,to,mode)
 if points.size()<2:return deny("actual old graph/edge/mode invalid")
 var max_error:=0.
 # <=6cm source move. Sample actual swept capsule/ground at <=1.5cm spacing.
 var count:=maxi(1,ceili(moved/.015))
 for i in range(count+1):
  var pt:=pre_at.lerp(at,float(i)/count)
  max_error=maxf(max_error,route_error(pt,points))
  if max_error>MAX_ROUTE_ERROR or not real_clear_ground(body,pt):return deny("actual graph/physical swept capsule/ground failed")
 if not actually_hidden(cam,body,at):return deny("actual current camera can see source volume")
 var distance:=cam.global_position.distance_to(actual)
 var blockage:float=acoustics.blockage(cam.get_world_3d(),cam.global_position,actual,body.get_rid(),1)
 var attenuation:=20.*log(maxf(1.,distance))/log(10.)+9.*blockage
 var estimate:=CLIP_PEAK_DB+source.volume_db-attenuation
 if not is_finite(estimate) or distance>MAX_LISTENER or blockage>MAX_BLOCKAGE+.0000001 or estimate<MIN_PEAK:return deny("actual five-ray listener model did not qualify")
 locked={"sequence":seq,"floor_source":at,"cue_source":point,"actual_source_id":pre_instance,"mode":mode,"points":points,"body_anchor":game.get("bedside").actual_anchor}
 report={"father_warning_acknowledged":true,"memory_discovered":true,"bedside_active":true,"phone_closed":true,"actual_step_hidden":true,"actual_same_source":true,"actual_original_playing":true,"actual_original_source_verified":true,"actual_sound_started_this_tick":true,"actual_source_at_valid_neighbor":true,"actual_ground_supported":true,"actual_physical_route":true,"actual_audible":true,"actual_occlusion_clear":true,"physical_contact":false,"near_sequence":seq,"actual_step_sequence":seq,"sound_sequence":seq,"actual_near_distance_m":near,"near_source":point,"sound_source":actual,"actual_original_source_sha256":expected.sha,"actual_original_source_path":path,"actual_clip_length_s":clip.get_length(),"actual_playback_position_s":playback,"actual_native_displacement_m":moved,"actual_graph_sha256":GRAPH_SHA,"actual_edge_from":from,"actual_edge_to":to,"actual_door_mode":mode,"actual_graph_max_error_m":max_error,"actual_swept_sample_count":count+1,"actual_capsule_radius_m":.35,"actual_capsule_height_m":1.55,"actual_blocked_rays":roundi(blockage*5.),"actual_total_rays":5,"actual_listener_distance_m":distance,"actual_source_volume_db":source.volume_db,"model_original_pcm_peak_dbfs":CLIP_PEAK_DB,"model_estimated_peak_dbfs":estimate,"model_threshold_dbfs":MIN_PEAK,"model_attenuation_db":attenuation,"model_is_not_measured_audibility":true}
 return report.duplicate(true)
func still_valid(game:Node3D)->bool:
 if locked.is_empty() or not context(game):return false
 var d=game.get("director");var rest=game.get("rest_attempt")
 if not d or not rest or not is_instance_valid(d.source):return false
 if d.source.get_instance_id()!=int(locked.actual_source_id) or d.actual_step_count!=int(locked.sequence) or rest.near_sequence!=int(locked.sequence) or str(rest.phase)!="hold":return false
 var at:Vector3=d.at
 if not at.is_finite() or at.distance_to(locked.floor_source)>LOCK_DRIFT or not d.source.global_position.is_finite() or d.source.global_position.distance_to(at+FOOT_OFFSET)>.05:return false
 if actual_mode(game)!=locked.mode:return false
 var body:=game.get("body") as CharacterBody3D
 var cam:=game.get("cam") as Camera3D
 var p:=body.global_position;var anchor:Vector3=locked.body_anchor
 if Vector2(p.x-anchor.x,p.z-anchor.z).length()>.045 or route_error(at,locked.points)>MAX_ROUTE_ERROR or Vector2(p.x-at.x,p.z-at.z).length()>MAX_NEAR:return false
 # Playback may end. The actual same grounded source and acoustic/physical
 # relationship must remain, not a timer or a replacement claim.
 return real_clear_ground(body,at) and actually_hidden(cam,body,at) and acoustics.blockage(cam.get_world_3d(),cam.global_position,d.source.global_position,body.get_rid(),1)<=MAX_BLOCKAGE+.0000001
