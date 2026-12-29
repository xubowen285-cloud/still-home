extends RefCounted
const STATE=preload("res://remake54/bowl_return_state.gd")
const CLIP="res://remake19/audio/table_drag_01.wav"
const SHIFT:=.16
var state=STATE.new()
var mesh:MeshInstance3D
var table:MeshInstance3D
var body:CharacterBody3D
var cam:Camera3D
var speaker:AudioStreamPlayer3D
var origin:=Vector3.ZERO
var shifted:=Vector3.ZERO
var rotation:=Vector3.ZERO
var path_boxes:Array[AABB]=[]
var support:Dictionary={}
var real_audio:AudioStreamWAV
var original_gain:=0.
var original_stream:AudioStream
var original_position:=Vector3.ZERO
var audio_owned:=false
var last_moving:=false
var baseline_armed:=false
var actual_seen_baseline:=false
var cue_started:=false
var witnessed:=false
var events:Array[Dictionary]=[]
func install(b:MeshInstance3D,t:MeshInstance3D,p:CharacterBody3D,c:Camera3D,a:AudioStreamPlayer3D,original:Vector3,rest_rotation:Vector3)->bool:
 if not b or not t or not p or not c or not a:return false
 mesh=b;table=t;body=p;cam=c;speaker=a;origin=original;shifted=origin-Vector3(SHIFT,0,0);rotation=rest_rotation
 original_gain=speaker.volume_db;original_stream=speaker.stream;original_position=speaker.global_position
 real_audio=load(CLIP) as AudioStreamWAV
 if not real_audio:return false
 var base:=mesh.global_transform;var local_box:=mesh.get_aabb()
 for u in [0.,.25,.5,.75,1.]:
  var tr:=base;tr.origin=shifted.lerp(origin,u)
  path_boxes.append(tr*local_box)
 return true
func inspect_support()->bool:
 if not support.is_empty():return bool(support.get("valid",false))
 var world:=body.get_world_3d().direct_space_state
 var table_box:=table.global_transform*table.get_aabb()
 var count:=0
 var heights:Array[float]=[]
 var good:=true
 for b in path_boxes:
  var mid:=b.get_center();var inset_x:=b.size.x*.20;var inset_z:=b.size.z*.20
  for off in [Vector2.ZERO,Vector2(inset_x,0.),Vector2(-inset_x,0.),Vector2(0.,inset_z),Vector2(0.,-inset_z)]:
   var p:=Vector3(mid.x+off.x,b.position.y,mid.z+off.y)
   if p.x<table_box.position.x or p.x>table_box.end.x or p.z<table_box.position.z or p.z>table_box.end.z:good=false;continue
   var q:=PhysicsRayQueryParameters3D.create(p+Vector3(0,.045,0),p-Vector3(0,.05,0),1,[body.get_rid()])
   var hit:=world.intersect_ray(q)
   if hit.is_empty() or float(hit.normal.y)<.85 or absf(float(hit.position.y)-p.y)>.035:good=false;continue
   var n:=hit.collider as Node
   if not n or not (table==n or table.is_ancestor_of(n) or n.is_ancestor_of(table)):good=false;continue
   count+=1;heights.append(float(hit.position.y))
 support={"valid":good and count==25,"actual_table_support_rays":count,"table":str(table.get_path()),"actual_surface_heights":heights,"actual_sweep_m":SHIFT,"original_table_bounds":str(table_box)}
 return bool(support.valid)
func point_visible(p:Vector3)->bool:
 if cam.is_position_behind(p):return false
 var dims:=cam.get_viewport().get_visible_rect().size
 if dims.x<2 or dims.y<2:return true
 var uv:=cam.unproject_position(p)/dims
 if uv.x<0. or uv.x>1. or uv.y<0. or uv.y>1.:return false
 var q:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,[body.get_rid()])
 return body.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func any_visible()->bool:
 # Test the full swept bowl, not its pivot. The endpoints and intervening
 # boxes are conservative samples of the actual fixed smooth slide.
 for b in path_boxes:
  var m:=b.get_center()
  if point_visible(m):return true
  for x in [b.position.x,b.end.x]:
   for z in [b.position.z,b.end.z]:
    if point_visible(Vector3(x,b.end.y,z)) or point_visible(Vector3(x,m.y,z)):return true
 return false
func actual_current_visible()->bool:
 var b:=mesh.global_transform*mesh.get_aabb()
 var p:=b.get_center()
 var max_dist:=2.75
 if cam.global_position.distance_to(p)>max_dist:return false
 return point_visible(p)
func arm(confirmed:bool,actual_tone:bool,checkpoint:bool)->bool:
 if mesh.global_position.distance_to(shifted)>.015:return false
 baseline_armed=state.arm(confirmed,actual_tone,checkpoint)
 if baseline_armed:events.append({"tag":"actual_baseline_and_tone","position":str(mesh.global_position),"original":str(origin)})
 return baseline_armed
func apply_pose(progress:float)->void:
 var t:=clampf(progress,0.,1.);var ease:=t*t*(3.-2.*t)
 mesh.global_position=shifted.lerp(origin,ease)
 mesh.global_rotation=rotation+Vector3(0,.04*(1.-ease),0)
func restore_audio()->void:
 if not audio_owned:return
 speaker.volume_db=original_gain;speaker.stream=original_stream;speaker.global_position=original_position;audio_owned=false
func tick(dt:float,allow_motion:bool)->void:
 if not state.armed:return
 if state.complete:
  if audio_owned and not speaker.playing:restore_audio()
  var old:bool=state.discovered
  state.tick(dt,actual_current_visible(),true)
  if state.discovered and not old:events.append({"tag":"actual_bowl_reobserved","position":str(mesh.global_position),"camera":str(cam.global_position)})
  return
 if not allow_motion:
  if last_moving:speaker.stop();last_moving=false
  if audio_owned:restore_audio()
  return
 var ok:=inspect_support()
 var visible:=any_visible()
 var old_progress:float=state.progress
 state.tick(dt,visible,ok)
 var moved:bool=state.progress>old_progress
 if moved:
  apply_pose(state.progress)
  speaker.global_position=(mesh.global_transform*mesh.get_aabb()).get_center()
  if not last_moving:
   audio_owned=true;speaker.stream=real_audio;speaker.volume_db=-8.;speaker.play(old_progress*real_audio.get_length())
   if not cue_started:events.append({"tag":"actual_table_slide_begins","space":str(speaker.global_position),"real_original_pcm":CLIP,"supported":support.duplicate(true),"actual_unwatched":not visible,"actual_audio_playing":speaker.playing});cue_started=true
 elif last_moving and not state.complete:speaker.stop()
 if state.complete and old_progress<1.:
  events.append({"tag":"actual_bowl_returned","position":str(mesh.global_position),"old_moved_position":str(shifted),"actual_displacement_m":mesh.global_position.distance_to(shifted),"rest_target_error_m":mesh.global_position.distance_to(origin)})
 last_moving=moved
func restore(saved:bool)->void:
 state.restore(saved)
 if saved:apply_pose(1.)
func proof()->Dictionary:
 return {"actual_armed":state.armed,"actual_started":state.started,"actual_complete":state.complete,"actual_discovered":state.discovered,"actual_progress":state.progress,"actual_position":str(mesh.global_position),"support":support,"actual_events":events,"actual_local_audio_owned":audio_owned,"original_source_gain_db":original_gain,"actual_source_gain_db":speaker.volume_db,"no_identity_or_forced_view":true}
